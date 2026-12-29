local addonName, ns = ...

-- Reprise des réglages de l'ancien dossier "BagViewerLog" (BagViewerLogDB) dans la
-- nouvelle variable BagViewerLogClassicDB, à la première connexion.
-- WoW nomme la sauvegarde d'après le dossier : seul l'ancien addon (réduit à son .toc,
-- chargé avant nous via OptionalDeps) peut relire les anciens réglages.

local legacy = _G.BagViewerLogDB

-- Jamais réglé : absent, ou sous-table créée vide à la demande.
local function Unset(v)
    return v == nil or (type(v) == "table" and next(v) == nil)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterAllEvents()
    -- Ancien addon absent ou désactivé : on retentera à la prochaine connexion.
    if not legacy then return end

    local db = _G.BagViewerLogClassicDB
    if not db then
        db = {}
        _G.BagViewerLogClassicDB = db
    end
    if db.migrated then return end

    -- Un réglage déjà fait depuis le changement de dossier est conservé.
    for key, value in pairs(legacy) do
        if Unset(db[key]) then db[key] = value end
    end
    db.migrated = true
end)
