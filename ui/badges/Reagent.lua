local addonName, ns = ...

-- Pastille composant, coin haut-gauche.

local ATLAS = "bags-icon-reagents"

-- Atlas absent de ce client : pas de pastille.
if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ATLAS)) then return end

ns.UI.RegisterBadge({
    id = "reagent", atlas = ATLAS, size = 12,
    point = "TOPLEFT", offsetX = 2, offsetY = -2,
    get = function(entry) return ns.Reagent.Is(entry) or nil end,
})
