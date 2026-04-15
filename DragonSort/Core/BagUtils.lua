-------------------------------------------------------------------------------
-- BagUtils.lua
-- Bag reading, ID computation, and sort key construction
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local _, ns = ...

local BagUtils = ns.BagUtils

-------------------------------------------------------------------------------
-- Cached WoW API
-------------------------------------------------------------------------------

local C_Container = C_Container
local C_Item = C_Item
local math_floor = math.floor -- luacheck: ignore 211/math_floor
local string_format = string.format
local string_lower = string.lower
local ipairs = ipairs
local tonumber = tonumber
local select = select

-- Specialty bag compatibility API (with global fallbacks for TBC Anniversary)
local _GetContainerNumFreeSlots = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
-- GetItemFamily is available as a global on all supported versions
local _GetItemFamily = GetItemFamily

-- Version detection
local IS_RETAIL = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE

-------------------------------------------------------------------------------
-- Constants
-------------------------------------------------------------------------------

local PLAYER_BAG_IDS = { 0, 1, 2, 3, 4 }
local REAGENT_BAG_ID = 5       -- Retail only
-- Retail bank bag IDs (CharacterBankTab_1 through _6)
local RETAIL_BANK_BAG_IDS = { 6, 7, 8, 9, 10, 11 }
-- Retail warbank IDs (AccountBankTab_1 through _5)
local WARBANK_BAG_IDS = { 12, 13, 14, 15, 16 }

-- Item class IDs for sort grouping (Enum.ItemClass values)
local CLASS_CONSUMABLE    = 0
local CLASS_CONTAINER     = 1
local CLASS_WEAPON        = 2
local CLASS_ARMOR         = 4
local CLASS_REAGENT       = 5
local CLASS_QUESTITEM     = 12
local CLASS_KEY           = 13
local CLASS_MISCELLANEOUS = 15
local CLASS_GLYPH         = 16
local CLASS_BATTLEPET     = 17

-- Sort group priority (lower = earlier in bag)
local SORT_GROUP = {
    [CLASS_CONSUMABLE]    = 2,
    [CLASS_CONTAINER]     = 8,
    [CLASS_WEAPON]        = 3,
    [CLASS_ARMOR]         = 3,
    [CLASS_REAGENT]       = 5,
    [CLASS_QUESTITEM]     = 1,
    [CLASS_KEY]           = 4,
    [CLASS_MISCELLANEOUS] = 9,
    [CLASS_GLYPH]         = 6,
    [CLASS_BATTLEPET]     = 7,
}
local SORT_GROUP_DEFAULT = 5
local SORT_GROUP_JUNK    = 99  -- grey items (quality 0) go to end when junkPosition = "end"
local SORT_KEY_EMPTY     = "\255"  -- empty slots sort last

-------------------------------------------------------------------------------
-- Bag ID Accessors
-------------------------------------------------------------------------------

function BagUtils.GetPlayerBagIDs()
    return PLAYER_BAG_IDS
end

function BagUtils.GetBankBagIDs()
    if IS_RETAIL then
        return RETAIL_BANK_BAG_IDS
    end

    local ids = {}
    local numBankBags = NUM_BANKBAGSLOTS or 7
    local bagSlots = NUM_BAG_SLOTS or 4
    for i = 1, numBankBags do
        ids[i] = bagSlots + i
    end
    return ids
end

function BagUtils.GetReagentBagID()
    if IS_RETAIL then
        return REAGENT_BAG_ID
    end
    return nil
end

function BagUtils.GetWarbankBagIDs()
    if IS_RETAIL then
        return WARBANK_BAG_IDS
    end
    return {}
end

function BagUtils.GetBagIDsForScope(scope)
    if scope == "bags" then
        return PLAYER_BAG_IDS
    end

    if scope == "bank" then
        return BagUtils.GetBankBagIDs()
    end

    if scope == "reagent" then
        if IS_RETAIL then
            return { REAGENT_BAG_ID }
        end
        return {}
    end

    if scope == "warbank" then
        return BagUtils.GetWarbankBagIDs()
    end

    if scope == "all" then
        local ids = {}
        local count = 0

        -- Player bags
        for _, bagID in ipairs(PLAYER_BAG_IDS) do
            count = count + 1
            ids[count] = bagID
        end

        -- Bank bags
        local bankIDs = BagUtils.GetBankBagIDs()
        for _, bagID in ipairs(bankIDs) do
            count = count + 1
            ids[count] = bagID
        end

        -- Reagent bag (Retail only)
        if IS_RETAIL then
            count = count + 1
            ids[count] = REAGENT_BAG_ID
        end

        -- Warbank bags (Retail only)
        if IS_RETAIL then
            for _, bagID in ipairs(WARBANK_BAG_IDS) do
                count = count + 1
                ids[count] = bagID
            end
        end

        return ids
    end

    -- Unknown scope falls back to player bags
    return PLAYER_BAG_IDS
end

-------------------------------------------------------------------------------
-- Bag Sortability
-------------------------------------------------------------------------------

function BagUtils.IsBagSortable(bagID, db)
    if db.sort.respectDisableFlag and C_Container.GetBagSlotFlag then
        local isDisabled = C_Container.GetBagSlotFlag(bagID, Enum.BagSlotFlags.DisableAutoSort)
        if isDisabled then
            return false
        end
    end
    return true
end

-------------------------------------------------------------------------------
-- Specialty Bag Compatibility
-------------------------------------------------------------------------------

--- Return the bag family bitfield for a bag (0 = normal bag, accepts all items).
--- @param bagID number Bag container ID
--- @return number bagFamily Bitfield of accepted item families
function BagUtils.GetBagFamily(bagID)
    if not _GetContainerNumFreeSlots then return 0 end
    local _, bagFamily = _GetContainerNumFreeSlots(bagID)
    return bagFamily or 0
end

--- Return the item family bitfield for an item (0 = fits in any bag).
--- Returns 0 for nil itemID or uncached items (assume compatible).
--- @param itemID number|nil Item ID
--- @return number itemFamily Bitfield of required bag families
function BagUtils.GetItemFamily(itemID)
    if not itemID then return 0 end
    return _GetItemFamily(itemID) or 0
end

-------------------------------------------------------------------------------
-- Sort Key Construction
-------------------------------------------------------------------------------

--- Encode a single sort key component based on the field name.
--- @param field string One of "type", "quality", "ilvl", "name"
--- @param sortGroup number Computed sort group priority
--- @param subclassID number Item subclass ID
--- @param quality number Item quality (0-8)
--- @param ilvl number Item level
--- @param name string Item name (lowercased)
--- @return string Encoded component for lexicographic comparison
local function EncodeSortField(field, sortGroup, subclassID, quality, ilvl, name)
    if field == "type" then
        return string_format("%02d%02d", sortGroup, subclassID or 0)
    end

    if field == "quality" then
        return string_format("%02d", 9 - (quality or 1))
    end

    if field == "ilvl" then
        return string_format("%05d", 99999 - (ilvl or 0))
    end

    if field == "name" then
        return name or ""
    end

    -- "quantity" is slot-specific, handled in Sorter; skip here
    return ""
end

function BagUtils.BuildSortKey(itemID, itemLink, db) -- luacheck: ignore 212/itemLink
    if not itemID then
        return SORT_KEY_EMPTY
    end

    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    if not classID then
        -- Item not in cache; return stable fallback key so it sorts to end of its group
        return string_format("99|99|99|%09d", itemID)
    end
    subclassID = subclassID or 0

    -- GetItemInfo may return nil if the item is not yet cached; default gracefully
    local itemName, _, itemQuality, itemLevel = C_Item.GetItemInfo(itemID)
    local name = string_lower(itemName or "")
    local quality = itemQuality or 0
    local ilvl = itemLevel or 0

    -- Determine sort group
    local sortGroup = SORT_GROUP[classID] or SORT_GROUP_DEFAULT
    if quality == 0 and db.sortKey.junkPosition == "end" then
        sortGroup = SORT_GROUP_JUNK
    end

    -- Build composite key from primary/secondary/tertiary fields
    local primary = EncodeSortField(db.sortKey.primary, sortGroup, subclassID, quality, ilvl, name)
    local secondary = EncodeSortField(db.sortKey.secondary, sortGroup, subclassID, quality, ilvl, name)
    local tertiary = EncodeSortField(db.sortKey.tertiary, sortGroup, subclassID, quality, ilvl, name)

    -- Append itemID as final tiebreaker for deterministic ordering
    return primary .. "|" .. secondary .. "|" .. tertiary .. "|" .. itemID
end

-------------------------------------------------------------------------------
-- Bag Snapshotting
-------------------------------------------------------------------------------

function BagUtils.SnapshotBags(bagIDs, db)
    local snapshot = {}
    local count = 0

    for _, bagID in ipairs(bagIDs) do
        if BagUtils.IsBagSortable(bagID, db) then
            local numSlots = C_Container.GetContainerNumSlots(bagID)
            local bagFamily = BagUtils.GetBagFamily(bagID)
            if numSlots and numSlots > 0 then
                for slot = 1, numSlots do
                    local info = C_Container.GetContainerItemInfo(bagID, slot)

                    if not info then
                        -- Empty slot
                        count = count + 1
                        snapshot[count] = {
                            bagID = bagID,
                            slot = slot,
                            itemID = nil,
                            itemLink = nil,
                            stackCount = 0,
                            maxStack = 1,
                            sortKey = SORT_KEY_EMPTY,
                            isEmpty = true,
                            bagFamily = bagFamily,
                            itemFamily = 0,
                        }
                    else
                        -- Occupied slot
                        local itemLink = C_Container.GetContainerItemLink(bagID, slot)
                        local itemID = itemLink and tonumber(itemLink:match("item:(%d+)")) or info.itemID
                        local maxStack = select(8, C_Item.GetItemInfo(itemID)) or 1

                        count = count + 1
                        snapshot[count] = {
                            bagID = bagID,
                            slot = slot,
                            itemID = itemID,
                            itemLink = itemLink,
                            stackCount = info.stackCount or 1,
                            maxStack = maxStack,
                            sortKey = BagUtils.BuildSortKey(itemID, itemLink, db),
                            isEmpty = false,
                            bagFamily = bagFamily,
                            itemFamily = BagUtils.GetItemFamily(itemID),
                        }
                    end
                end
            end
        end
    end

    return snapshot
end

-------------------------------------------------------------------------------
-- Stack Target Discovery
-------------------------------------------------------------------------------

function BagUtils.FindStackTargets(snapshot)
    -- Group partial stacks by itemID
    local itemGroups = {}

    for _, descriptor in ipairs(snapshot) do
        if not descriptor.isEmpty and descriptor.stackCount < descriptor.maxStack then
            local id = descriptor.itemID
            if not itemGroups[id] then
                itemGroups[id] = {}
            end
            local group = itemGroups[id]
            group[#group + 1] = descriptor
        end
    end

    -- Only keep groups with 2+ partial stacks (consolidation possible)
    local targets = {}
    for itemID, slots in pairs(itemGroups) do
        if #slots >= 2 then
            targets[#targets + 1] = { itemID = itemID, slots = slots }
        end
    end

    return targets
end
