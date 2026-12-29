local addonName, ns = ...

-- Monnaies (zone footer, à gauche), lues dans ViewerLogAPI.GetCurrencies (module
-- ViewerLog-Classic_Monnaie). Si le client sait suivre des monnaies ("Afficher dans le sac à
-- dos"), seules celles-là sont montrées ; sinon toutes celles détenues. Celles qui ne
-- tiennent pas avant l'or sont masquées.

local ICON, GAP, TRACK_MAX = 14, 12, 20

-- IDs suivis dans la fenêtre Monnaies, ou nil si le client n'a pas ce suivi.
local function Tracked()
    local get = C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo
    if not get then return nil end
    local ids = {}
    for i = 1, TRACK_MAX do
        local info = get(i)
        if not info then break end
        ids[#ids + 1] = info.currencyTypesID
    end
    return ids
end

local function Collect()
    local vl = ns.vl
    if not (vl and vl.GetCurrencies) then return {} end
    local name, realm = ns.GetPlayer()
    local known = vl.GetCurrencies(name, realm) or {}
    local list = {}
    local tracked = Tracked()
    if tracked then
        for _, id in ipairs(tracked) do
            local c = known[id]
            -- Quantité du jeu si disponible : le scan ViewerLog est différé.
            local live = C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(id)
            if c or live then
                list[#list + 1] = {
                    id = id,
                    name = live and live.name or c.name,
                    icon = live and live.iconFileID or c.icon,
                    quantity = live and live.quantity or c.quantity,
                }
            end
        end
    else
        for id, c in pairs(known) do
            if (c.quantity or 0) > 0 then
                list[#list + 1] = { id = id, name = c.name, icon = c.icon, quantity = c.quantity }
            end
        end
        table.sort(list, function(a, b) return a.id < b.id end)
    end
    return list
end

ns.UI.RegisterWidget({
    id = "currencies", area = "footer", side = "left", order = 1, flex = true,
    build = function(parent)
        local box = CreateFrame("Frame", nil, parent)
        box:SetHeight(20)
        local buttons = {}

        local function Button(i)
            local b = buttons[i]
            if b then return b end
            b = CreateFrame("Button", nil, box)
            b:SetHeight(20)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetSize(ICON, ICON)
            b.icon:SetPoint("LEFT")
            b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.text = ns.UI.Font(b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
            b:SetScript("OnEnter", function(s)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:SetText(s.name or "", 1, 0.82, 0)
                GameTooltip:AddLine(tostring(s.quantity or 0), 1, 1, 1)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
            b:SetScript("OnClick", function(s)
                local link = C_CurrencyInfo.GetCurrencyLink
                if link and IsModifiedClick("CHATLINK") then
                    HandleModifiedItemClick(link(s.currencyID, s.quantity))
                end
            end)
            buttons[i] = b
            return b
        end

        -- Masque ce qui dépasse de la largeur libre.
        local function Fit()
            local room, x = box:GetWidth(), 0
            for i = 1, #buttons do
                local b = buttons[i]
                local fits = b.used and x + b:GetWidth() <= room
                b:SetShown(fits and true or false)
                if b.used then x = x + b:GetWidth() + GAP end
            end
        end

        local function Update()
            local list, x = Collect(), 0
            for i = 1, #list do
                local c, b = list[i], Button(i)
                b.used, b.currencyID, b.name, b.quantity = true, c.id, c.name, c.quantity
                b.icon:SetTexture(c.icon)
                b.text:SetText(BreakUpLargeNumbers(c.quantity or 0))
                b:SetWidth(ICON + 4 + b.text:GetStringWidth())
                b:ClearAllPoints()
                b:SetPoint("LEFT", box, "LEFT", x, 0)
                x = x + b:GetWidth() + GAP
            end
            for i = #list + 1, #buttons do buttons[i].used = false end
            Fit()
        end

        -- ViewerLog scanne 1,5 s après un changement (5 s à la connexion) : on relit après.
        local queued = false
        local function Queue(delay)
            if queued or not box:IsVisible() then return end
            queued = true
            C_Timer.After(delay, function()
                queued = false
                if box:IsVisible() then Update() end
            end)
        end

        pcall(box.RegisterEvent, box, "CURRENCY_DISPLAY_UPDATE")
        box:SetScript("OnEvent", function() Queue(2) end)
        box:SetScript("OnShow", Update)
        box:SetScript("OnSizeChanged", Fit)
        -- Case cochée ou décochée dans la fenêtre Monnaies, si le client la propose.
        for _, fn in ipairs({ "SetCurrencyBackpack", "SetCurrencyBackpackByID" }) do
            if C_CurrencyInfo and C_CurrencyInfo[fn] then
                hooksecurefunc(C_CurrencyInfo, fn, function() Queue(0) end)
            end
        end
        ns.On("APPEARANCE_CHANGED", function() Queue(0) end)

        Update()
        return box
    end,
})
