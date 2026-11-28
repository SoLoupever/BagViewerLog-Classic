local addonName, ns = ...

-- Sacs lus par l'inventaire : sac à dos, sacs équipés, composants, porte-clés.
-- equipped : sacs qui ont un emplacement d'équipement (barre des sacs).

local list, equipped = {}, {}

for bag = 0, NUM_BAG_SLOTS do equipped[#equipped + 1] = bag end

local reagent = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
if reagent and (NUM_REAGENTBAG_SLOTS or 0) > 0 then
    equipped[#equipped + 1] = reagent
else
    reagent = nil
end

for i = 1, #equipped do list[i] = equipped[i] end
if KEYRING_CONTAINER then list[#list + 1] = KEYRING_CONTAINER end

ns.Bags = {
    list     = list,
    equipped = equipped,
    reagent  = reagent,
    keyring  = KEYRING_CONTAINER,
}
