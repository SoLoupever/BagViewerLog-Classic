local addonName, ns = ...

-- Sacs de banque du personnage, selon le client. nil si le client n'en a pas.
--   Count()          nombre d'emplacements
--   Begin()          à appeler avant une série de Refresh
--   Refresh(i, out)  out.owned, out.link, out.icon, out.size, out.busy
--   Click(i)         prend, pose ou remplace le sac
--   Tip(i)           remplit GameTooltip avec le sac, renvoie true si présent
--   Proxy(i)         bouton Blizzard du slot (clic sécurisé), optionnel

local api

if C_Bank and C_Bank.FetchPurchasedBankTabData and Enum.BankType
    and Enum.BagIndex and Enum.BagIndex.Characterbanktab then
    -- Forever : emplacement N du pseudo-conteneur Characterbanktab (N >= 2 comme
    -- Blizzard : le premier onglet est offert et n'a pas de sac).
    local bankType = Enum.BankType.Character
    local HOLDER = Enum.BagIndex.Characterbanktab
    local purchased

    api = {
        Count = function() return math.max(C_Bank.FetchMaxNumBankTabs(bankType) - 1, 0) end,
        Begin = function() purchased = C_Bank.FetchPurchasedBankTabData(bankType) end,
        Refresh = function(i, out)
            local slot = i + 1
            local info
            out.owned = purchased ~= nil and purchased[slot] ~= nil
            if out.owned then info = C_Container.GetContainerItemInfo(HOLDER, slot) end
            out.link = info and info.hyperlink or nil
            out.icon = info and info.iconFileID or nil
            out.busy = info and info.isLocked or false
            out.size = out.link
                and C_Container.GetContainerNumSlots(Enum.BagIndex.CharacterBankTab_1 + slot - 1) or 0
        end,
        Click = function(i) C_Container.PickupContainerItem(HOLDER, i + 1) end,
        Tip = function(i) return GameTooltip:SetBagItem(HOLDER, i + 1) end,
        Proxy = function(i)
            local pool = BankFrame and BankFrame.itemButtonBagPool
            if not pool then return nil end
            for b in pool:EnumerateActive() do
                if b.bankType == bankType and b.bagSlotID == i + 1 then return b end
            end
        end,
    }
elseif BankButtonIDToInvSlotID and (NUM_BANKBAGSLOTS or 0) > 0 then
    -- Classic (Era -> MoP) : sacs équipés dans des slots d'inventaire.
    local owned

    local function Inv(i) return BankButtonIDToInvSlotID(i, 1) end

    api = {
        Count = function() return NUM_BANKBAGSLOTS end,
        Begin = function() owned = GetNumBankSlots() or 0 end,
        Refresh = function(i, out)
            local inv = Inv(i)
            out.owned = i <= owned
            out.link = out.owned and GetInventoryItemLink("player", inv) or nil
            out.icon = out.link and GetInventoryItemTexture("player", inv) or nil
            out.busy = out.icon ~= nil and IsInventoryItemLocked(inv) or false
            out.size = out.link and C_Container.GetContainerNumSlots(NUM_BAG_SLOTS + i) or 0
        end,
        Click = function(i)
            local inv = Inv(i)
            if not PutItemInBag(inv) then PickupBagFromSlot(inv) end
        end,
        Tip = function(i) return GameTooltip:SetInventoryItem("player", Inv(i)) end,
    }
end

ns.Bank.CharacterBagSlots = api
