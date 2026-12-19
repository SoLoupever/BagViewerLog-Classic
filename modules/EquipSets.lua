local addonName, ns = ...

-- Ensembles d'équipement (C_EquipmentSet) : une sous-catégorie d'"equipment"
-- par ensemble, affichée sous le nom donné par le joueur. Absente des clients
-- sans gestionnaire d'ensembles (Era, TBC) ou sans l'API.

local E = C_EquipmentSet
if not (E and type(E.GetEquipmentSetIDs) == "function" and type(E.GetItemIDs) == "function") then
    return
end

local pid = WOW_PROJECT_ID
if not (ns.Env.modernBags or pid == WOW_PROJECT_WRATH_CLASSIC
        or pid == WOW_PROJECT_CATACLYSM_CLASSIC or pid == WOW_PROJECT_MISTS_CLASSIC) then
    return
end

local BASE_ORDER = 21   -- entre equipment (20) et weapon (22)

local registered = {}   -- ids de catégories actuellement enregistrés
local itemSet = {}      -- itemID -> setID (le premier ensemble l'emporte)

local function Sync()
    for i = 1, #registered do ns.UnregisterCategory(registered[i]) end
    wipe(registered)
    wipe(itemSet)

    for i, setID in ipairs(E.GetEquipmentSetIDs()) do
        local name = E.GetEquipmentSetInfo(setID)
        if name then
            local ids = E.GetItemIDs(setID)
            if ids then
                -- Valeurs 0 / 1 : emplacement vide ou ignoré.
                for _, id in pairs(ids) do
                    if id > 1 and not itemSet[id] then itemSet[id] = setID end
                end
            end

            local catID = "equipset" .. setID
            registered[#registered + 1] = catID
            ns.RegisterCategory({
                id = catID, label = name, order = BASE_ORDER + i / 100, priority = 55,
                parent = "equipment", noBulk = true,
                match = function(item) return itemSet[item.id] == setID end,
            })
        end
    end
    ns.Fire("CATEGORIES_CHANGED")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("EQUIPMENT_SETS_CHANGED")
frame:SetScript("OnEvent", Sync)
