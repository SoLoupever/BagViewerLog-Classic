local addonName, ns = ...

-- Remplace le sac Blizzard sans toucher à ses fonctions.
-- UI moderne : cadres Blizzard reparentés sur un cadre caché (jamais affichés),
-- post-hooks Open*/Close*/Toggle* alignés sur l'état Blizzard.
-- UI Classic : Blizzard ouvre ses cadres (OnShow), on les masque aussitôt.

local Frame = ns.UI.Frame

if ns.Env.modernBags then
    local hidden = CreateFrame("Frame")
    hidden:Hide()

    local function EachBlizzardBag(fn)
        if ContainerFrameContainer then
            fn(ContainerFrameContainer)
            for _, f in ipairs(ContainerFrameContainer.ContainerFrames or {}) do fn(f) end
        end
        if ContainerFrameCombinedBags then fn(ContainerFrameCombinedBags) end
    end

    EachBlizzardBag(function(f) f:SetParent(hidden) end)

    -- Ouvert côté Blizzard => notre sac ouvert, sinon fermé.
    local function Sync()
        if IsAnyBagOpen() then
            Frame.Show()
        else
            Frame.Hide()
        end
    end

    for _, name in ipairs({
        "OpenAllBags", "CloseAllBags",
        "OpenBackpack", "CloseBackpack",
        "OpenBag", "CloseBag", "ToggleBag",
    }) do
        if _G[name] then hooksecurefunc(name, Sync) end
    end

    -- Banque : sac ouvert sans passer par Blizzard, qui le croit donc fermé. La touche B
    -- "ouvre" alors côté Blizzard : c'est en fait une demande de fermeture.
    local direct = false

    function ns.UI.Frame.ShowDirect()
        direct = not IsAnyBagOpen()
        Frame.Show()
    end

    local function AfterToggle()
        if direct and IsAnyBagOpen() then
            Frame.Hide()
        else
            Sync()
        end
    end

    for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do
        if _G[name] then hooksecurefunc(name, AfterToggle) end
    end

    -- Fermeture de notre cadre : Blizzard repasse à "fermé" sans script.
    ns.On("FRAME_HIDDEN", function()
        direct = false
        EachBlizzardBag(function(f)
            if f ~= ContainerFrameContainer and f:IsShown() then f:Hide() end
        end)
    end)
    return
end

-- true pendant l'image où l'ouverture vient d'avoir lieu (Toggle* imbriqués).
local justOpened = false

local function ClearOpened() justOpened = false end

local function HideBlizzardFrame(f)
    if not f or not f.Hide then return end
    f:SetAlpha(0)
    -- Différé : on ne masque pas un cadre au milieu de son propre OnShow.
    C_Timer.After(0, function()
        f:Hide()
        f:SetAlpha(1)
    end)
end

local function OpenOurs()
    if Frame.IsShown() then return end
    justOpened = true
    C_Timer.After(0, ClearOpened)
    Frame.Show()
end

local LAST_BAG = NUM_BAG_SLOTS
local function OnBlizzShow(f)
    local id = f:GetID()
    if id < 0 then return end          -- porte-clés : laissé à Blizzard
    HideBlizzardFrame(f)
    if id <= LAST_BAG then OpenOurs() end   -- sacs de banque : cadre banque
end
local i = 1
while _G["ContainerFrame" .. i] do
    _G["ContainerFrame" .. i]:HookScript("OnShow", OnBlizzShow)
    i = i + 1
end

-- Blizzard ne voit jamais de sac ouvert : un Toggle rouvre donc toujours côté
-- Blizzard. Si notre cadre était déjà ouvert, c'est une demande de fermeture.
local function AfterToggle()
    if not justOpened then Frame.Hide() end
end

hooksecurefunc("ToggleAllBags", AfterToggle)
hooksecurefunc("ToggleBackpack", AfterToggle)
hooksecurefunc("ToggleBag", AfterToggle)

hooksecurefunc("CloseAllBags", function() Frame.Hide() end)
hooksecurefunc("CloseBackpack", function() Frame.Hide() end)
