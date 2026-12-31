local addonName, ns = ...

-- Wood tracker unifié. Données : ViewerLogAPI (scans ViewerLog_Items).
-- Aucun scan propre ici → pas de double scan. Exposé via _G.ViewerLogAPI pour
-- les consommateurs (AltViewerLog_Professions, etc.).

-- Liste canonique des bois par extension (ordre = ancien → récent).
ns.WOOD_BY_EXPANSION = {
    { expansion = "Classic",                color = { 0.85, 0.75, 0.55 }, items = {{ id = 245586 }}},
    { expansion = "Burning Crusade",        color = { 1.00, 0.55, 0.10 }, items = {{ id = 242691 }}},
    { expansion = "Wrath of the Lich King", color = { 0.60, 0.80, 1.00 }, items = {{ id = 251762 }}},
    { expansion = "Cataclysme",             color = { 1.00, 0.30, 0.10 }, items = {{ id = 251764 }}},
    { expansion = "Pandarie",               color = { 0.20, 0.80, 0.30 }, items = {{ id = 251763 }}},
    { expansion = "Draenor",                color = { 1.00, 0.65, 0.20 }, items = {{ id = 251766 }}},
    { expansion = "Legion",                 color = { 0.90, 0.50, 1.00 }, items = {{ id = 251767 }}},
    { expansion = "Battle for Azeroth",     color = { 0.20, 0.60, 1.00 }, items = {{ id = 251768 }}},
    { expansion = "Shadowlands",            color = { 0.70, 0.50, 1.00 }, items = {{ id = 251772 }}},
    { expansion = "Dragonflight",           color = { 0.20, 0.90, 0.50 }, items = {{ id = 251773 }}},
    { expansion = "Khaz Algar",             color = { 0.40, 0.85, 1.00 }, items = {{ id = 248012 }}},
    { expansion = "Midnight",               color = { 0.55, 0.35, 1.00 }, items = {{ id = 256963 }}},
}

-- Lookup plat id (set O(1) pour les scans) et accès à l'entrée par id.
ns.WOOD_ITEM_IDS = {}
local woodById = {}
for _, expBlock in ipairs(ns.WOOD_BY_EXPANSION) do
    for _, item in ipairs(expBlock.items) do
        ns.WOOD_ITEM_IDS[item.id] = true
        woodById[item.id] = item
    end
end

local function GetClientName(id)
    if C_Item and C_Item.GetItemNameByID then return C_Item.GetItemNameByID(id) end
    return GetItemInfo and GetItemInfo(id)
end

-- Nom localisé par le client ; repli « Bois n°id » tant que l'objet n'est
-- pas en cache.
function ns.GetWoodItemName(id)
    return GetClientName(id) or string.format(ns.L("WOOD_UNKNOWN"), id)
end

-- Champ item.name (lu via GetWoodExpansions) : rempli dès que le client a
-- chargé l'objet.
local loader = CreateFrame("Frame")
loader:RegisterEvent("ITEM_DATA_LOAD_RESULT")
loader:SetScript("OnEvent", function(_, _, id)
    local item = woodById[id]
    if item then item.name = ns.GetWoodItemName(id) end
end)
for id, item in pairs(woodById) do
    item.name = ns.GetWoodItemName(id)
    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
end

-- Somme banque de bataillon + sacs du perso courant, via ViewerLogAPI.
-- Retourne total + detail (id → quantité).
function ns.GetWoodCounts()
    local total, detail = 0, {}
    local woodSet = ns.WOOD_ITEM_IDS
    local api = _G.ViewerLogAPI
    if not api then return total, detail end

    local function accumulate(container)
        for _, bagData in pairs(container) do
            if type(bagData) == "table" then
                for _, slot in pairs(bagData) do
                    if slot and slot.id and woodSet[slot.id] then
                        local q = slot.count or 1
                        total = total + q
                        detail[slot.id] = (detail[slot.id] or 0) + q
                    end
                end
            end
        end
    end

    -- Banque de bataillon : absente si ViewerLog_Items n'est pas installé.
    local warband = api.GetWarbandBank and api.GetWarbandBank()
    if type(warband) == "table" then accumulate(warband) end

    local charData = api.GetCurrentCharData and api.GetCurrentCharData()
    if charData and type(charData.bags) == "table" then accumulate(charData.bags) end

    return total, detail
end

-- Exposition sur l'API partagée (créée par le cœur ViewerLog ; RequiredDeps
-- garantit que _G.ViewerLogAPI existe déjà ici).
if _G.ViewerLogAPI then
    _G.ViewerLogAPI.GetWoodCounts     = ns.GetWoodCounts
    _G.ViewerLogAPI.GetWoodExpansions = function() return ns.WOOD_BY_EXPANSION end
    _G.ViewerLogAPI.GetWoodItemName   = ns.GetWoodItemName
end
