local addonName, pluginNs = ...

-- Table persistante du module (catalog, fileIDs, options), via ViewerLogAPI.
-- Point d'accès unique : aucun autre fichier ne touche ViewerLogDB.

local vlAPI = _G.ViewerLogAPI

-- À incrémenter quand le contenu des caches change de forme.
local CACHE_VERSION = 2
local cacheChecked = false

-- Vide les caches recalculables (catalog, fileIDs) après un changement de
-- version ou de build du client. Les options sont conservées.
local function InvalidateCaches(store)
    local build = GetBuildInfo and select(2, GetBuildInfo())
    if store.cacheVersion ~= CACHE_VERSION or store.build ~= build then
        store.catalog = nil
        store.fileIDs = nil
        store.cacheVersion = CACHE_VERSION
        store.build = build
    end
end

function pluginNs.GetStore()
    local store = vlAPI and vlAPI.GetModuleData and vlAPI.GetModuleData("housing")
    if store and not cacheChecked then
        cacheChecked = true
        InvalidateCaches(store)
    end
    return store
end
