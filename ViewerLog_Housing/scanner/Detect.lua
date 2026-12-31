local addonName, pluginNs = ...
local vlAPI = _G.ViewerLogAPI

-- Détection des recettes housing connues.
-- Pour chaque métier d'un perso, détermine les recettes connues et les stocke
-- dans professions[].knownRecipes (clé = itemID). Deux sources, dans l'ordre :
--   1. Repli statique (data/professions/*.lua + IsSpellKnown) : fenêtre fermée.
--   2. Découverte auto (HousingCatalog.lua) : fenêtre ouverte, exhaustive.
-- Ce module est l'unique propriétaire de knownRecipes.

-- ── Résolution du métier ouvert ──
local function ForEachProf(callback)
    local p1, p2, ar, fi, co = GetProfessions()
    if p1 then callback(p1) end
    if p2 then callback(p2) end
    if ar then callback(ar) end
    if fi then callback(fi) end
    if co then callback(co) end
end

-- Nom et skillLine du métier DU JOUEUR dont la fenêtre est ouverte et prête.
-- nil pour un métier lié, de guilde, de PNJ ou absent de GetProfessions().
local function GetOpenOwnProf()
    local ts = C_TradeSkillUI
    if not (ts.IsTradeSkillReady and ts.IsTradeSkillReady()) then return nil end
    if (ts.IsTradeSkillLinked and ts.IsTradeSkillLinked())
    or (ts.IsTradeSkillGuild and ts.IsTradeSkillGuild())
    or (ts.IsTradeSkillGuildMember and ts.IsTradeSkillGuildMember())
    or (ts.IsNPCCrafting and ts.IsNPCCrafting()) then
        return nil
    end

    local openName, openLine
    local info = ts.GetBaseProfessionInfo and ts.GetBaseProfessionInfo()
    if info then openName, openLine = info.professionName, info.professionID end
    if not openName or openName == "" then
        openLine = ts.GetTradeSkillLine and ts.GetTradeSkillLine()
        openName = openLine and ts.GetTradeSkillDisplayName
            and ts.GetTradeSkillDisplayName(openLine)
    end

    local ownName, ownLine
    ForEachProf(function(idx)
        if ownName then return end
        local name, _, _, _, _, _, skillLine = GetProfessionInfo(idx)
        if name and (name == openName or skillLine == openLine) then
            ownName, ownLine = name, skillLine
        end
    end)
    return ownName, ownLine
end

function pluginNs.IsOpenProfession(profName, skillLine)
    local openName, openLine = GetOpenOwnProf()
    if not openName then return false end
    return openName == profName or (skillLine ~= nil and openLine == skillLine)
end

-- IsPlayerSpell est dépréciée (11.2.0) : repli pour les anciens clients.
local function IsKnownSpell(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID)
    end
    return IsPlayerSpell and IsPlayerSpell(spellID)
end

-- Ne rétrograde jamais : une recette apprise le reste (l'entrée métier
-- entière est purgée en cas d'abandon).
local function SetKnown(knownMap, itemID, known)
    knownMap[itemID] = knownMap[itemID] or known or false
end

-- ── Détection pour UNE profession ({name=, knownRecipes=}) ────────
function pluginNs.DetectKnownRecipes(profData)
    if not profData or not profData.name then return end
    profData.knownRecipes = profData.knownRecipes or {}
    local knownMap = profData.knownRecipes

    local isOpen = pluginNs.IsOpenProfession(profData.name, profData.skillLine)

    -- ── 1. Repli statique ──────────────────────────────────────────
    if pluginNs.RECIPE_DEFINITIONS then
        local profDef = pluginNs.RECIPE_DEFINITIONS[pluginNs.GetDefKey(profData.name, profData.skillLine)]
        if profDef then
            -- La fenêtre ne renseigne que sur SON métier.
            local learnedSpellIDs = {}
            if isOpen then
                local allIDs = C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetAllRecipeIDs()
                if allIDs then
                    for _, spellID in ipairs(allIDs) do
                        local rInfo = C_TradeSkillUI.GetRecipeInfo(spellID)
                        if rInfo and rInfo.learned then learnedSpellIDs[spellID] = true end
                    end
                end
            end

            for _, recipes in pairs(profDef) do
                for _, recipe in ipairs(recipes) do
                    if recipe.spellID and recipe.spellID > 0 then
                        SetKnown(knownMap, recipe.itemID,
                            learnedSpellIDs[recipe.spellID] or IsKnownSpell(recipe.spellID))
                    end
                end
            end
        end
    end

    -- ── 2. Découverte automatique ───────────────────────────────────
    -- Retourne nil si la fenêtre ouverte n'est pas ce métier.
    if isOpen and pluginNs.DiscoverHousingRecipes then
        local discovered = pluginNs.DiscoverHousingRecipes(profData.name, profData.skillLine)
        if discovered then
            for _, entry in pairs(discovered) do
                if entry.itemID then
                    SetKnown(knownMap, entry.itemID, entry.learned)
                end
            end
        end
    end
end

-- ── Point d'accès unique aux données du perso courant ──
local function GetCurrentCharData()
    if vlAPI and vlAPI.GetCurrentCharData then
        return vlAPI.GetCurrentCharData()
    end
    return nil
end

-- ── Détection sur TOUS les métiers du perso courant ───────────────
-- Utilisé au login et par /vlhousing scan : IsSpellKnown suffit pour
-- le repli statique même fenêtre fermée.
function pluginNs.DetectAllForCurrentChar()
    local charData = GetCurrentCharData()
    if not charData or not charData.professions then return end
    for _, p in ipairs(charData.professions) do
        pluginNs.DetectKnownRecipes(p)
    end
end

-- ── TRADE_SKILL_SHOW : détection du métier ouvert ─────────────────
-- Délai 1 s : laisse les scanners de métiers écrire d'abord (ils préservent
-- knownRecipes) avant de récupérer l'entrée fraîche et de la mettre à jour.
local tradeFrame = CreateFrame("Frame")
tradeFrame:RegisterEvent("TRADE_SKILL_SHOW")
tradeFrame:SetScript("OnEvent", function()
    if not vlAPI then return end
    C_Timer.After(1.0, function()
        if not (C_TradeSkillUI.IsTradeSkillReady and C_TradeSkillUI.IsTradeSkillReady()) then return end
        local profName, skillLine = GetOpenOwnProf()
        if not profName then return end

        local charData = GetCurrentCharData()
        if not charData then return end
        charData.professions = charData.professions or {}

        -- Entrée fraîche au moment de l'écriture (peut avoir été remplacée).
        local entry
        for _, p in ipairs(charData.professions) do
            if p.name == profName then entry = p; break end
        end
        if not entry then
            entry = { name = profName, skillLine = skillLine, knownRecipes = {} }
            charData.professions[#charData.professions + 1] = entry
        end

        pluginNs.DetectKnownRecipes(entry)
        pluginNs.Debug("|cff00aaff[VL-Housing]|r " .. pluginNs.L("DBG_PASSIVE_SCAN"), profName)
        -- Pas de refresh direct : la vue Métiers se rafraîchit sur ce même
        -- TRADE_SKILL_SHOW et GetHousingRecipes redétecte le perso au rendu.
    end)
end)

-- ── PLAYER_LOGIN : détection après le scan des métiers ────────────
-- ViewerLog_Professions peuple .professions à +8 s → on détecte à +11 s.
local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    C_Timer.After(11, pluginNs.DetectAllForCurrentChar)
end)
