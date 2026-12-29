local addonName, ns = ...

-- Barre des sacs de banque : prendre, poser ou remplacer un sac.
-- Collée à droite du cadre de banque. Événements écoutés seulement visible.
-- Données et actions : adaptateur def.bagSlots (modules/bank/BagSlots.lua).

local C = ns.UI.Colors

local SIZE, GAP, PAD = 40, 6, 8
local EMPTY = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"

local bar, def
local slots = {}

-- Bordure : qualité du sac posé, sinon couleur du thème.
local function PaintBorder(s)
    local r, g, b = C.innerBorder[1], C.innerBorder[2], C.innerBorder[3]
    local link = s.state.link
    local q = link and C_Item.GetItemQualityByID(link)
    if q then r, g, b = C_Item.GetItemQualityColor(q) end
    s:SetBackdropBorderColor(r, g, b, 1)
end

local function UpdateSlot(s)
    local st = s.state
    def.bagSlots.Refresh(s.index, st)

    -- Clic relayé au bouton Blizzard (appel non pollué) ; hors combat seulement.
    if def.bagSlots.Proxy and not InCombatLockdown() then
        s.proxy = def.bagSlots.Proxy(s.index)
        s:SetAttribute("clickbutton", s.proxy)
    end

    s.icon:SetTexture(st.icon or EMPTY)
    s.icon:SetAlpha(st.icon and 1 or 0.4)
    s.icon:SetDesaturated(st.busy)
    if st.owned then s.icon:SetVertexColor(1, 1, 1) else s.icon:SetVertexColor(1, 0.2, 0.2) end
    s.count:SetText(st.link and st.size or "")

    PaintBorder(s)
end

local function Refresh()
    if not def then return end
    def.bagSlots.Begin()
    for i = 1, #slots do UpdateSlot(slots[i]) end
end

local function ShowTip(s)
    GameTooltip:SetOwner(s, "ANCHOR_TOP")
    if not s.state.owned then
        GameTooltip:AddLine(ns.L("BANK_BAGS_LOCKED"), 1, 0.3, 0.3)
    elseif not def.bagSlots.Tip(s.index) then
        GameTooltip:AddLine(ns.L("BAGS_EMPTY_SLOT"), 1, 1, 1)
    end
    GameTooltip:Show()
end

-- Sac au curseur -> posé (l'ancien passe au curseur) ; main vide -> sac pris.
local function Act(s)
    if s.state.owned then def.bagSlots.Click(s.index) end
end

-- Sans bouton Blizzard à relayer, repli sur l'appel direct.
local function PostClick(s, _, down)
    if not down and not s.proxy then Act(s) end
end

local function Build(count)
    bar = ns.UI.Flat(UIParent, "bg", "border")
    bar.bvlNoHeader = true
    ns.UI.Surface(bar)
    bar:SetFrameStrata("DIALOG")
    bar:SetSize(PAD * 2 + count * SIZE + (count - 1) * GAP, PAD * 2 + SIZE)
    bar:Hide()

    for i = 1, count do
        local s = ns.UI.Flat(bar, "inner", "innerBorder", "Button", "SecureActionButtonTemplate")
        s:SetSize(SIZE, SIZE)
        s:SetPoint("LEFT", bar, "LEFT", PAD + (i - 1) * (SIZE + GAP), 0)
        s.index, s.state = i, {}
        s.bvlPaint = PaintBorder

        s.icon = s:CreateTexture(nil, "ARTWORK")
        s.icon:SetPoint("TOPLEFT", 3, -3)
        s.icon:SetPoint("BOTTOMRIGHT", -3, 3)
        s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        s.count = s:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        s.count:SetPoint("BOTTOMRIGHT", -3, 3)

        s:SetAttribute("type", "click")
        s:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
        s:RegisterForDrag("LeftButton")
        s:SetScript("PostClick", PostClick)
        s:SetScript("OnDragStart", Act)
        s:SetScript("OnReceiveDrag", Act)
        s:SetScript("OnEnter", ShowTip)
        s:SetScript("OnLeave", GameTooltip_Hide)
        slots[i] = s
    end

    bar:SetScript("OnShow", function(f)
        -- Événements propres à chaque client : ignorés s'ils n'existent pas.
        for _, name in ipairs({ "BAG_UPDATE_DELAYED", "PLAYERBANKBAGSLOTS_CHANGED",
                                "PLAYERBANKSLOTS_CHANGED", "BANK_TABS_CHANGED", "ITEM_LOCK_CHANGED" }) do
            pcall(f.RegisterEvent, f, name)
        end
        Refresh()
    end)
    bar:SetScript("OnHide", function(f) f:UnregisterAllEvents() end)
    bar:SetScript("OnEvent", Refresh)
end

ns.On("BANK_BAGS_TOGGLE", function(newDef)
    if not newDef or not newDef.bagSlots then return end
    def = newDef
    if not bar then
        local count = def.bagSlots.Count()
        if count < 1 then return end
        Build(count)
    end
    if bar:IsShown() then
        bar:Hide()
        return
    end
    local bank = ns.UI.Bank.GetFrame()
    if not bank then return end
    bar:ClearAllPoints()
    bar:SetPoint("BOTTOMLEFT", bank, "BOTTOMRIGHT", 8, 0)
    bar:Show()
end)

ns.On("BANK_HIDDEN", function()
    if bar then bar:Hide() end
end)
