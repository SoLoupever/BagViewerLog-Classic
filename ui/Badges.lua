local addonName, ns = ...

-- Registre de pastilles sur les boutons d'objet (niveau d'objet, clé...).
-- def = { id, point, offsetX, offsetY, font,
--         get = function(entry) -> texte|nil, r, g, b }.
-- Pastille icône : def.atlas (+ size) ; get renvoie alors true|nil.
-- def.texture (chemin de fichier) remplace def.atlas de la même façon.
-- def.backdrop (taille) : carré sombre derrière l'icône, pour la détacher de l'objet.
-- Une FontString (ou Texture) par pastille et par bouton, créée à la demande.

local defs = {}

function ns.UI.RegisterBadge(def)
    defs[#defs + 1] = def
end

function ns.UI.ApplyBadges(btn, entry)
    local fsList = btn.badges
    for i = 1, #defs do
        local d = defs[i]
        local text, r, g, b = d.get(entry)
        local fs = fsList and fsList[d.id]
        local isIcon = d.atlas or d.texture
        if text then
            if not fs then
                fsList = fsList or {}
                btn.badges = fsList
                if isIcon then
                    fs = btn:CreateTexture(nil, "OVERLAY", nil, 7)
                    if d.atlas then fs:SetAtlas(d.atlas)
                    else fs:SetTexture(d.texture) end
                    fs:SetSize(d.size or 14, d.size or 14)
                else
                    fs = btn:CreateFontString(nil, "OVERLAY", d.font or "NumberFontNormal")
                end
                fs:SetPoint(d.point, d.offsetX or 0, d.offsetY or 0)
                fsList[d.id] = fs
                if d.backdrop then
                    local bg = btn:CreateTexture(nil, "OVERLAY", nil, 6)
                    bg:SetColorTexture(0, 0, 0, 0.8)
                    bg:SetSize(d.backdrop, d.backdrop)
                    bg:SetPoint("CENTER", fs, "CENTER", 0, 0)
                    fsList[d.id .. "Backdrop"] = bg
                end
            end
            if not isIcon then
                fs:SetTextColor(r or 1, g or 1, b or 1)
                fs:SetText(text)
            end
            fs:Show()
        elseif fs then
            fs:Hide()
        end
        local bg = d.backdrop and btn.badges and btn.badges[d.id .. "Backdrop"]
        if bg then bg:SetShown(text ~= nil and text ~= false) end
    end
end

function ns.UI.HideBadges(btn)
    if not btn.badges then return end
    for _, fs in pairs(btn.badges) do fs:Hide() end
end
