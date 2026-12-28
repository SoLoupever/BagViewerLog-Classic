local addonName, ns = ...

-- Cadenas des objets verrouillés, bord droit (les coins portent d'autres pastilles).

ns.UI.RegisterBadge({
    id = "lock", texture = "Interface\\Buttons\\LockButton-Locked-Up", size = 24, backdrop = 16,
    point = "RIGHT", offsetX = 2, offsetY = 0,
    get = function(entry)
        return ns.Lock.Is(entry) or nil
    end,
})
