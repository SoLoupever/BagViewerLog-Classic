local addonName, ns = ...

-- Filtres de sacs natifs Blizzard (C_Container.SetBagSlotFlag). Disponible
-- seulement avec l'UI de sacs moderne ; ailleurs ns.BagFlags.available = false.

ns.BagFlags = { available = false }

local Flags = Enum and Enum.BagSlotFlags
local CC = C_Container
if not (ns.Env.modernBags and Flags and CC and CC.GetBagSlotFlag and CC.SetBagSlotFlag
        and CC.ContainerIDToInventoryID and IsInventoryItemProfessionBag) then
    function ns.BagFlags.GetFilters() return {} end
    function ns.BagFlags.CanFilter() return false end
    function ns.BagFlags.GetActive() return nil end
    function ns.BagFlags.HasIgnoreOptions() return false end
    return
end

local BACKPACK, FIRST_BAG, LAST_BAG = 0, 1, NUM_BAG_SLOTS

-- Même ordre et mêmes atlas que le menu Blizzard ; flag absent du client : ignoré.
local DEFS = {
    { "ClassEquipment",      "BAGFLAG_EQUIPMENT",   "bags-icon-equipment" },
    { "ClassConsumables",    "BAGFLAG_CONSUMABLES", "bags-icon-consumables" },
    { "ClassProfessionGoods", "BAGFLAG_TRADEGOODS", "bags-icon-profession-goods" },
    { "ClassJunk",           "BAGFLAG_JUNK",        "bags-icon-junk" },
    { "ClassQuestItems",     "BAGFLAG_QUEST",       "bags-icon-questitem" },
    { "ClassReagents",       "BAGFLAG_REAGENTS",    "bags-icon-reagents" },
}

local FILTERS = {}
for i = 1, #DEFS do
    local flag = Flags[DEFS[i][1]]
    if flag then FILTERS[#FILTERS + 1] = { flag = flag, key = DEFS[i][2], icon = DEFS[i][3] } end
end

ns.BagFlags.available = #FILTERS > 0

function ns.BagFlags.GetFilters()
    return FILTERS
end

-- Sacs équipés non professionnels (règle du menu Blizzard).
function ns.BagFlags.CanFilter(bag)
    if bag < FIRST_BAG or bag > LAST_BAG then return false end
    local invID = CC.ContainerIDToInventoryID(bag)
    return not (invID and IsInventoryItemProfessionBag("player", invID))
end

function ns.BagFlags.Get(bag, flag)
    return CC.GetBagSlotFlag(bag, flag)
end

function ns.BagFlags.Set(bag, flag, on)
    CC.SetBagSlotFlag(bag, flag, on and true or false)
end

-- Premier filtre actif : { flag, key, icon } | nil.
function ns.BagFlags.GetActive(bag)
    if not ns.BagFlags.CanFilter(bag) then return nil end
    for i = 1, #FILTERS do
        if CC.GetBagSlotFlag(bag, FILTERS[i].flag) then return FILTERS[i] end
    end
end

-- Le sac à dos a ses propres fonctions ; absentes du client : réglage masqué.
function ns.BagFlags.HasIgnoreOptions()
    return Flags.DisableAutoSort ~= nil and Flags.ExcludeJunkSell ~= nil
end

function ns.BagFlags.GetIgnoreSort(bag)
    if bag == BACKPACK then
        return CC.GetBackpackAutosortDisabled and CC.GetBackpackAutosortDisabled() or false
    end
    return CC.GetBagSlotFlag(bag, Flags.DisableAutoSort)
end

function ns.BagFlags.SetIgnoreSort(bag, on)
    if bag == BACKPACK then
        if CC.SetBackpackAutosortDisabled then CC.SetBackpackAutosortDisabled(on and true or false) end
    else
        CC.SetBagSlotFlag(bag, Flags.DisableAutoSort, on and true or false)
    end
end

function ns.BagFlags.GetIgnoreJunk(bag)
    if bag == BACKPACK then
        return CC.GetBackpackSellJunkDisabled and CC.GetBackpackSellJunkDisabled() or false
    end
    return CC.GetBagSlotFlag(bag, Flags.ExcludeJunkSell)
end

function ns.BagFlags.SetIgnoreJunk(bag, on)
    if bag == BACKPACK then
        if CC.SetBackpackSellJunkDisabled then CC.SetBackpackSellJunkDisabled(on and true or false) end
    else
        CC.SetBagSlotFlag(bag, Flags.ExcludeJunkSell, on and true or false)
    end
end
