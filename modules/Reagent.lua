local addonName, ns = ...

-- Objets classés en catégorie "reagent" (assignations du joueur comprises).

local CATEGORY = "reagent"
local set = setmetatable({}, { __mode = "k" })

ns.Reagent = {}

function ns.Reagent.Is(entry)
    return set[entry] == true
end

ns.On("INVENTORY_GROUPED", function(groups)
    wipe(set)
    local list = groups[CATEGORY]
    if not list then return end
    for i = 1, #list do set[list[i]] = true end
end)
