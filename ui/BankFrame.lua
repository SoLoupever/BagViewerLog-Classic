local addonName, ns = ...

-- Cadre de banque : types et onglets viennent de
-- ns.Bank, les emplacements sont de vrais boutons (dépôt / retrait natifs).
-- Tous les onglets du type actif sont fusionnés en une seule vue par catégories ;
-- en mode compact : emplacements réduits et barre d'onglets (un onglet = ses
-- emplacements). La hauteur suit le contenu.

local C  = ns.UI.Colors
local IB = ns.UI.NewItemButtons()

local COLS_STD, COLS_COMPACT = 20, 16
local SCROLLBAR_W = 24
local TOP_CHROME, BOTTOM_CHROME = 80, 52
local TAB_ROW_H = 30   -- barre d'onglets (mode compact)
local GRIP_W = 20       -- poignée de redimensionnement, en bas à droite

local MIN_CONTENT_W = 570   -- boutons du haut et du bas tiennent sur cette largeur
local COLS, PAD, CONTENT_W, FRAME_W
local capH   -- hauteur max choisie (ns.Resize), nil : écran

-- Dimensions vues par la poignée (ui/widgets/ResizeGrip.lua), mises à jour avec le mode.
local M = { id = "bank", bodyX = 0, scrollW = SCROLLBAR_W, pad = 0, slot = 0, gap = 0, fitCols = 1 }

local frame, content, emptyText, Grid, scroll, tabBar, close, bottomBtn, buyBtn, bagsBtn, grip
local typeBtns = {}
local curType, keepInteraction
local topChrome = TOP_CHROME
local EMPTY_SNAP = { groups = {}, free = {}, slots = {}, numTabs = 0 }
local OPTS = {}

local Refresh

-- ── Boutons ───────────────────────────────────────────────────────
local function Highlight(btn, on)
    local c = on and C.btnHoverBorder or C.btnBorder
    btn:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    btn.selected = on
end

local SwitchType

local function GetTypeButton(i)
    local b = typeBtns[i]
    if not b then
        b = ns.UI.Button(frame, 110, 26, "")
        b:SetScript("OnLeave", function(s) Highlight(s, s.selected) end)
        b.bvlPaint = function(s) Highlight(s, s.selected) end
        b:SetScript("OnClick", function(s) SwitchType(s.typeID) end)
        typeBtns[i] = b
    end
    return b
end

-- ── Grille ────────────────────────────────────────────────────────
-- Profil de dimensions du mode courant (ui/metrics/) : colonnes (taille choisie
-- sinon celles du mode), marges, largeur.
local function ApplyMetrics()
    local compact = ns.Compact.IsEnabled()
    local m = ns.UI.GetMetrics(compact and "compact" or "standard")
    PAD = m.pad
    M.bodyX, M.pad, M.slot, M.gap = PAD, PAD, m.slot, m.gap
    M.fitCols = math.ceil((MIN_CONTENT_W + m.gap) / (m.slot + m.gap))
    local cols, maxH = ns.Resize.Get(M.id)
    COLS = math.max(M.fitCols, cols or (compact and COLS_COMPACT or COLS_STD))
    capH = maxH
    CONTENT_W = COLS * m.slot + (COLS - 1) * m.gap
    FRAME_W = PAD * 2 + CONTENT_W + SCROLLBAR_W
    return m, compact
end

local function AnchorScroll()
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -topChrome)
    ns.UI.ScrollGutter(scroll, true, SCROLLBAR_W, PAD, BOTTOM_CHROME)   -- ajusté par Layout
end

local function SetTopChrome(h)
    if h == topChrome then return end
    topChrome = h
    AnchorScroll()
end

-- Applique les dimensions : cadre, ancrages, barre d'onglets et grille.
local function ApplyLayout()
    local m, compact = ApplyMetrics()
    frame:SetWidth(FRAME_W)
    content:SetWidth(CONTENT_W)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -10)
    bottomBtn:ClearAllPoints()
    bottomBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD)
    bagsBtn.Anchor(PAD, GRIP_W)
    grip:ClearAllPoints()
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
    AnchorScroll()
    tabBar.SetWidth(compact and 60 or 84, 4)
    Grid.SetMetrics(m, COLS)
end

local function Layout()
    local def = curType and ns.Bank.GetType(curType)
    local snap = def and ns.Bank.Get(curType) or EMPTY_SNAP

    -- Mode compact : barre d'onglets, un onglet choisi = vue par emplacements.
    local tabs = ns.Compact.IsEnabled() and snap.numTabs > 0 and ns.Bank.GetTabs(curType)
    OPTS.view = nil
    if tabs then
        local index, tab = ns.BankTabs.Resolve(tabs)
        tabBar.Update(tabs, index)
        if tab then OPTS.view = ns.BankTabs.GetView(tab) end
    else
        tabBar.Hide()
    end
    SetTopChrome(tabs and TOP_CHROME + TAB_ROW_H or TOP_CHROME)

    OPTS.holding = ns.Cursor.GetItemID() ~= nil
    OPTS.pickFree = ns.UI.DropZone.PickFree
    local contentH = Grid.Render(snap, OPTS)
    content:SetHeight(contentH)
    emptyText:SetShown(snap.numTabs == 0)
    -- La fenêtre suit le contenu, plafonnée à la hauteur de l'écran.
    local total = contentH + topChrome + BOTTOM_CHROME
    local cap = math.min(capH or math.huge, UIParent:GetHeight())
    local g = ns.UI.ScrollGutter(scroll, total > cap + 1, SCROLLBAR_W, PAD, BOTTOM_CHROME)
    frame:SetWidth(PAD * 2 + CONTENT_W + g)
    frame:SetHeight(math.min(total, cap))
end

function SwitchType(id)
    curType = id
    Refresh()
end

Refresh = function()
    local types = ns.Bank.GetTypes()

    if not (curType and ns.Bank.GetType(curType)) then
        curType = types[1] and types[1].id
    end
    local def = curType and ns.Bank.GetType(curType)
    buyBtn.Update(def)
    bagsBtn.Update(def)

    -- Un seul type : pas de sélecteur.
    local showTypes = #types > 1
    for i, def in ipairs(types) do
        if not showTypes then break end
        local b = GetTypeButton(i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * 116, -44)
        b.label:SetText(ns.L(def.labelKey))
        b.typeID = def.id
        Highlight(b, def.id == curType)
        b:Show()
    end
    for i = (showTypes and #types or 0) + 1, #typeBtns do typeBtns[i]:Hide() end

    Layout()
end

-- ── Construction ──────────────────────────────────────────────────
local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    ns.UI.Surface(frame)
    _G["BagViewerLogBankFrame"] = frame
    ApplyMetrics()
    frame:SetSize(FRAME_W, TOP_CHROME + BOTTOM_CHROME)
    ns.UI.Movable.Attach(frame, "bank", "BOTTOMLEFT", 0, 0)
    frame:SetFrameStrata("DIALOG")   -- au-dessus du chat (HIGH)
    frame:EnableMouse(true)
    ns.UI.DropZone.Attach(frame, function()
        local snap = curType and ns.Bank.Get(curType)
        return snap and snap.free
    end)
    frame:Hide()
    table.insert(UISpecialFrames, "BagViewerLogBankFrame")

    local title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", frame, "TOP", 0, -20)
    ns.UI.Tint(title, "SetTextColor", "heading")
    title:SetText(ns.L("BANK_TITLE"))

    close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)
    close:SetFrameLevel(close:GetFrameLevel() + 5)   -- au-dessus de la poignée

    buyBtn = ns.UI.BankBuyButton.New(frame, close)
    bagsBtn = ns.UI.BankBagsButton.New(frame)

    tabBar = ns.UI.GuildTabBar.New(frame, function(index)
        local tab = index and ns.Bank.GetTabs(curType)[index]
        ns.BankTabs.Set(tab and tab.ID)
    end, { y = -(TOP_CHROME - 6), allKey = "BANK_TAB_ALL", always = true })

    local blizz = ns.UI.Button(frame, 160, 26, ns.L("BANK_BLIZZARD"))
    blizz:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD)
    bottomBtn = blizz
    blizz:SetScript("OnClick", function() ns.Fire("BANK_BLIZZARD_REQUESTED") end)
    local hover = blizz:GetScript("OnEnter")
    blizz:SetScript("OnEnter", function(s)
        hover(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("BANK_BLIZZARD_TIP"), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    local leave = blizz:GetScript("OnLeave")
    blizz:SetScript("OnLeave", function(s)
        leave(s)
        GameTooltip_Hide()
    end)

    scroll = ns.UI.ScrollFrame(frame)
    scroll:SetPoint("TOPLEFT",     frame, "TOPLEFT",     PAD, -TOP_CHROME)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(PAD + SCROLLBAR_W), BOTTOM_CHROME)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 1)
    scroll:SetScrollChild(content)
    IB.SetContainer(content)
    Grid = ns.UI.NewCategoryGrid({
        content = content, IB = IB, Sections = ns.UI.NewSections(),
        cols = COLS, prefix = "bank:", refresh = Refresh, usePlus = true,
    })
    grip = ns.UI.ResizeGrip.New(frame, {
        frame   = function() return frame end,
        metrics = function() return M end,
        gutter  = function() return scroll.bvlGutter end,
        descKey = "BANK_RESIZE_DESC",
    })
    ApplyLayout()

    emptyText = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    emptyText:SetPoint("CENTER", frame, "CENTER", 0, 0)
    ns.UI.Tint(emptyText, "SetTextColor", "textDim")
    emptyText:SetText(ns.L("BANK_NO_TABS"))

    frame:SetScript("OnShow", function()
        curType = nil
        ns.Bank.SetActive(true)
        Refresh()
    end)
    frame:SetScript("OnHide", function()
        ns.Bank.SetActive(false)
        ns.Fire("BANK_HIDDEN")
        IB.ReleaseAll()
        -- ÉCHAP ou X : l'interaction banquier se ferme aussi.
        if not keepInteraction and _G.BankFrame and _G.BankFrame:IsShown() then
            HideUIPanel(_G.BankFrame)
        end
        keepInteraction = false
    end)

    ns.On("BANK_CHANGED", function()
        if frame:IsShown() then Refresh() end
    end)
    ns.On("COMPACT_CHANGED", function()
        ApplyLayout()
        if frame:IsShown() then Refresh() end
    end)
    ns.On("RESIZE_CHANGED", function(id)
        if id ~= M.id then return end
        ApplyLayout()
        if frame:IsShown() then Layout() end
    end)
    ns.On("BANK_TAB_CHANGED", function()
        if not frame:IsShown() then return end
        scroll:SetVerticalScroll(0)
        Layout()
    end)

    -- Objet tenu au curseur ("+") et changements de classement : un seul
    -- rendu par image, même si plusieurs événements arrivent ensemble.
    local queued = false
    local function QueueLayout()
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if frame:IsShown() then Layout() end
        end)
    end
    for _, ev in ipairs({ "CURSOR_ITEM_CHANGED", "ASSIGN_CHANGED", "CATEGORIES_CHANGED",
                          "LOCK_CHANGED" }) do
        ns.On(ev, QueueLayout)
    end
end

-- ── API du cadre ──────────────────────────────────────────────────
ns.UI.Bank = {}

function ns.UI.Bank.Show()
    if not frame then Build() end
    frame:Show()
end

-- Construit le cadre sans l'afficher.
function ns.UI.Bank.Preload()
    if not frame then Build() end
end

-- keep : masque la vue sans fermer l'interaction (passage au cadre Blizzard).
function ns.UI.Bank.Hide(keep)
    if not frame then return end
    keepInteraction = keep and frame:IsShown() or false
    frame:Hide()
end

function ns.UI.Bank.GetFrame()
    return frame
end

function ns.UI.Bank.IsShown()
    return frame ~= nil and frame:IsShown()
end
