local addonName, ns = ...

-- Bouton d'achat du prochain emplacement de banque.
-- ns.UI.BankBuyButton.New(parent, anchor) -> { Update(def) }.
-- Placé sous anchor ; def = type de banque affiché (def.getPurchase).
-- info.button : clic sécurisé sur le bouton Blizzard ; sinon info.popup est
-- ouverte à la main (achat non protégé).

ns.UI.BankBuyButton = {}

function ns.UI.BankBuyButton.New(parent, anchor)
    local B = {}
    local b = ns.UI.Button(parent, 26, 26, "+", "SecureActionButtonTemplate")
    b:SetAttribute("type", "click")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -8)
    b:Hide()

    local def, info

    local function Update()
        info = def and def.getPurchase and def.getPurchase() or nil
        b:SetShown(info ~= nil)
        if info then
            if not InCombatLockdown() then b:SetAttribute("clickbutton", info.button) end
            b:SetEnabled(info.enabled)
            b:SetAlpha(info.enabled and 1 or 0.4)
        end
    end

    b:SetScript("PostClick", function(_, _, down)
        if not down and info and not info.button then
            StaticPopup_Show(info.popup, nil, nil, info.data)
        end
    end)
    b:HookScript("OnEnter", function(s)
        if not info then return end
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("BANK_BUY_TIP"), 1, 1, 1)
        GameTooltip:AddLine(ns.L("BANK_BUY_COST"):format(
            C_CurrencyInfo.GetCoinTextureString(info.cost)), 1, 0.82, 0)
        if not info.canAfford then
            GameTooltip:AddLine(ns.L("BANK_BUY_NO_FUNDS"), 1, 0.3, 0.3)
        end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)

    function B.Update(newDef)
        def = newDef
        Update()
    end

    -- Événements propres à chaque client : ignorés s'ils n'existent pas.
    -- Fermé, ils ne coûtent rien.
    local ev = CreateFrame("Frame", nil, parent)
    for _, name in ipairs({ "PLAYER_MONEY", "PLAYERBANKBAGSLOTS_CHANGED", "BANK_TABS_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, name)
    end
    ev:SetScript("OnEvent", function()
        if ev:IsVisible() then Update() end
    end)

    return B
end
