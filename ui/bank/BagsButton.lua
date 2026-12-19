local addonName, ns = ...

-- Bouton qui affiche la barre des sacs de banque (BANK_BAGS_TOGGLE).
-- ns.UI.BankBagsButton.New(parent) -> { Update(def), Anchor(pad, rightInset) }.
-- Visible seulement si le type affiché a des emplacements de sacs (def.bagSlots).

ns.UI.BankBagsButton = {}

function ns.UI.BankBagsButton.New(parent)
    local B = {}
    local b = ns.UI.IconButton(parent, 26, "bourse")
    b:Hide()

    local def

    b:SetScript("OnClick", function()
        if def then ns.Fire("BANK_BAGS_TOGGLE", def) end
    end)
    b:HookScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("BANK_BAGS_BTN"), 1, 1, 1)
        GameTooltip:AddLine(ns.L("BANK_BAGS_TIP"), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)

    function B.Update(newDef)
        def = newDef
        b:SetShown(def ~= nil and def.bagSlots ~= nil)
    end

    function B.Anchor(pad, rightInset)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(pad + (rightInset or 0)), pad)
    end

    return B
end
