local addonName, ns = ...

-- Remplace l'affichage de la banque Blizzard.
-- Banque à onglets : cadre Blizzard neutralisé (scripts retirés, parent caché),
-- notre cadre suit BANKFRAME_OPENED / CLOSED ; l'interaction reste ouverte
-- jusqu'à CloseBankFrame.
-- Banque Classic : le BankFrame reste "affiché" (son OnHide ferme l'interaction),
-- invisible et minuscule ; le bouton « cadre Blizzard » le rend visible (achat
-- d'emplacements, sacs de banque) ; « retour » revient à notre vue.

local bf = _G.BankFrame
if not bf then return end

if ns.Env.modernBank then
    local hidden = CreateFrame("Frame")
    hidden:Hide()

    bf:SetScript("OnShow", nil)
    bf:SetScript("OnHide", nil)
    bf:SetScript("OnEvent", nil)
    bf:Hide()
    bf:SetParent(hidden)

    local driver = CreateFrame("Frame")
    driver:RegisterEvent("PLAYER_LOGIN")
    driver:RegisterEvent("BANKFRAME_OPENED")
    driver:RegisterEvent("BANKFRAME_CLOSED")
    driver:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_LOGIN" then
            self:UnregisterEvent(event)
            ns.UI.Bank.Preload()
        elseif event == "BANKFRAME_OPENED" then
            ns.UI.Bank.Show()
            if ns.UI.Frame.ShowDirect then ns.UI.Frame.ShowDirect() else OpenAllBags() end
        else
            ns.UI.Bank.Hide()
            if ns.UI.Frame.ShowDirect then ns.UI.Frame.Hide() else CloseAllBags() end
        end
    end)
    return
end

local native = false   -- cadre Blizzard demandé

local function Conceal()
    bf:SetAlpha(0)
    bf:SetScale(0.001)
end

local function Reveal()
    bf:SetAlpha(1)
    bf:SetScale(1)
end

bf:HookScript("OnShow", function()
    if native then return end
    Conceal()
    ns.UI.Bank.Show()
end)

bf:HookScript("OnHide", function()
    native = false
    Reveal()
    ns.UI.Bank.Hide()
end)

ns.UI.GuildReturn.Attach(bf, function()
    native = false
    Conceal()
    ns.UI.Bank.Show()
end)

ns.On("BANK_BLIZZARD_REQUESTED", function()
    native = true
    Reveal()
    ns.UI.Bank.Hide(true)
end)

-- Cadre construit hors de l'ouverture du banquier.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    ns.UI.Bank.Preload()
end)
