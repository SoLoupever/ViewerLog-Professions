local addonName, ns = ...

-- Localisation ViewerLog_Professions. Table et ns.L propres à la dépendance.

ns.locales = ns.locales or {}

ns.locales["frFR"] = {
    DBG_PROF_REMOVED        = "Métier(s) retiré(s) : %s",
    DBG_PROF_SAVED_BASIC    = "%s sauvegardé (basique) : %d/%d",
    DBG_PROF_SCANNED        = "%s scanné : %s",
    DBG_FULL_SCAN_DONE      = "Scan complet terminé.",
    DBG_SCAN_IN_PROGRESS    = "Scan déjà en cours...",
    DBG_NO_PROFESSION_FOUND = "Aucun métier trouvé.",
    DBG_SCAN_START          = "Début du scan (%d métier(s))...",
    DBG_FIRST_SCAN          = "Premier scan des métiers...",
    DBG_PROGRESS_RESCAN     = "Progression détectée — rescan de %d métier(s)...",
    DBG_PASSIVE_SCAN        = "Scan passif : %s",
    WOOD_UNKNOWN            = "Bois n°%d",
}

ns.L = _G.ViewerLogAPI.NewTranslator("VLP", ns.locales)
