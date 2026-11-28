local addonName, ns = ...

-- Vue "multi-sacs" : une section par sac (sac à dos, sacs, composants, clés).

local BAGS = ns.Bags.list

local function Label(bag)
    if bag == 0 then return "BAGS_BACKPACK" end
    if bag == ns.Bags.reagent then return "VIEW_BAG_REAGENT" end
    if bag == ns.Bags.keyring then return "VIEW_BAG_KEYRING" end
    return "VIEW_BAG_" .. bag
end

local TOPS, KEY = {}, {}
for i, bag in ipairs(BAGS) do
    KEY[bag] = "view_bag" .. (i - 1)
    TOPS[i] = {
        id = KEY[bag], labelKey = Label(bag),
        header = true, noAssign = true, count = ns.View.CountText,
    }
end

local out = {}

ns.View.Register({
    id = "multibag", labelKey = "VIEW_MULTIBAG", order = 3,
    noFree = true, stack = false, bulk = false,
    tops   = function() return TOPS end,
    groups = function(snap)
        local bags = ns.View.GetSlots(snap)
        for _, bag in ipairs(BAGS) do out[KEY[bag]] = bags[bag] end
        return out
    end,
})
