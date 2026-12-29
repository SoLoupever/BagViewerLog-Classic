local addonName, ns = ...

-- Type de banque : personnage. Deux modèles selon le client (comme le scanner
-- de ViewerLog-Classic_Items) : BANK_CONTAINER + sacs de banque, ou onglets
-- Enum.BagIndex.CharacterBankTab_N. Seuls les conteneurs avec emplacements comptent.

local candidates = {}
local function Add(bag)
    if bag then candidates[#candidates + 1] = { ID = bag } end
end

Add(BANK_CONTAINER)
for bag = (NUM_BAG_SLOTS or 0) + 1, (NUM_BAG_SLOTS or 0) + (NUM_BANKBAGSLOTS or 0) do
    Add(bag)
end
local bagIndex = Enum and Enum.BagIndex
if bagIndex then
    for i = 1, 9 do Add(bagIndex["CharacterBankTab_" .. i]) end
end

local tabs = {}

-- Nom affiché : banque principale, sinon nom du sac / de l'onglet.
local function TabName(tab, index)
    if tab.ID == BANK_CONTAINER then return ns.L("BANK_MAIN") end
    local name = C_Container.GetBagName and C_Container.GetBagName(tab.ID)
    if name and name ~= "" then return name end
    return ns.L("BANK_TAB_FMT"):format(index)
end

-- Prochain achat : nil si rien à acheter, sinon
-- { cost, canAfford, enabled, button | popup, data }.
-- Forever : onglets (C_Bank), clic sécurisé sur le bouton Blizzard (button) :
-- une popup ouverte par l'addon ferait refuser PurchaseBankTab (taint).
-- Classic : sacs de banque (GetNumBankSlots), popup Blizzard (popup).
local purchase = {}

local function GetPurchase()
    if C_Bank and C_Bank.FetchNextPurchasableBankTabData and Enum.BankType then
        local bankType = Enum.BankType.Character
        if C_Bank.FetchBankLockedReason(bankType) ~= nil or C_Bank.HasMaxBankTabs(bankType) then
            return nil
        end
        local tab = C_Bank.FetchNextPurchasableBankTabData(bankType)
        local bf = _G.BankFrame
        local button = bf and bf.BankPanel and bf.BankPanel.PurchaseButton
        if not tab or not button then return nil end
        purchase.cost, purchase.canAfford = tab.tabCost, tab.canAfford
        -- Le bouton Blizzard agit sur son type actif.
        purchase.enabled = C_Bank.CanPurchaseBankTab(bankType) and bf:GetActiveBankType() == bankType
        purchase.button, purchase.popup, purchase.data = button, nil, nil
        return purchase
    end
    if GetNumBankSlots and GetBankSlotCost then
        local owned, full = GetNumBankSlots()
        if full then return nil end
        local cost = GetBankSlotCost(owned)
        purchase.cost, purchase.canAfford = cost, GetMoney() >= cost
        purchase.enabled = true
        purchase.button, purchase.popup, purchase.data = nil, "CONFIRM_BUY_BANK_SLOT", nil
        return purchase
    end
end

ns.Bank.RegisterType({
    id = "character", labelKey = "BANK_CHARACTER", order = 1,
    getPurchase = GetPurchase,
    bagSlots = ns.Bank.CharacterBagSlots,
    getTabs = function()
        wipe(tabs)
        for i = 1, #candidates do
            local tab = candidates[i]
            if (C_Container.GetContainerNumSlots(tab.ID) or 0) > 0 then
                tabs[#tabs + 1] = tab
                tab.name = TabName(tab, #tabs)
            end
        end
        return tabs
    end,
    getData = function(tabID)
        local bank = ns.vl.GetBank and ns.vl.GetBank(ns.GetPlayer())
        return bank and bank[tabID]
    end,
})
