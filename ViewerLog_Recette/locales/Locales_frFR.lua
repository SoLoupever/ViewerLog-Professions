local addonName, ns = ...

-- Localisation ViewerLog_Recette. Table et ns.L propres à la dépendance.

ns.locales = ns.locales or {}

ns.locales["frFR"] = {
    RECIPES_LABEL   = "Recettes %d / %d",
    RECIPES_NO_DATA = "Aucune donnée — ouvrez ce métier une fois",
    RECIPES_TOOLTIP = "%d / %d recettes connues",
    RECIPES_FOLD    = "Replier",
    RECIPES_UNFOLD  = "Déplier",
    RECIPES_OTHER   = "Autres",
}

ns.L = _G.ViewerLogAPI.NewTranslator("VLREC", ns.locales)
