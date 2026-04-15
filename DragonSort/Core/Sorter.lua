-------------------------------------------------------------------------------
-- Sorter.lua
-- Sort orchestration, bank state tracking, combat deferral
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local _, ns = ...

local Sorter = ns.Sorter

-------------------------------------------------------------------------------
-- Cached WoW API
-------------------------------------------------------------------------------

local C_Container = C_Container
local C_Item = C_Item
local ClearCursor = ClearCursor
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local coroutine_create = coroutine.create
local coroutine_resume = coroutine.resume
local coroutine_status = coroutine.status
local coroutine_yield = coroutine.yield
local ipairs = ipairs
local tostring = tostring

-------------------------------------------------------------------------------
-- Module State
-------------------------------------------------------------------------------

local addon = nil
local isBankOpen = false
local isSortActive = false
local isSortDeferred = false
local deferredScope = nil
local moveFrame = nil
local moveCoroutine = nil
local pendingPreloads = 0
local preloadTimer = nil
local pendingBagIDs = nil
local pendingScope = nil

local PRELOAD_TIMEOUT = 5  -- seconds

local L = ns.L

-------------------------------------------------------------------------------
-- Internal Helpers
-------------------------------------------------------------------------------

--- Create or reuse the hidden frame that drives the move coroutine via OnUpdate.
--- @return Frame The OnUpdate driver frame
local function GetMoveFrame()
    if not moveFrame then
        moveFrame = CreateFrame("Frame")
        moveFrame:Hide()
    end
    return moveFrame
end

--- Execute a queue of item moves asynchronously via coroutine.
--- Each move swaps two slot positions, waiting for item locks to clear.
--- @param moveQueue table Array of {from={bagID,slot}, to={bagID,slot}}
--- @param onComplete function Callback when all moves finish
local function ExecuteMoves(moveQueue, onComplete)
    moveCoroutine = coroutine_create(function()
        for _, move in ipairs(moveQueue) do
            -- Wait for both slots to be unlocked before swapping
            while true do
                local srcInfo = C_Container.GetContainerItemInfo(move.from.bagID, move.from.slot)
                local dstInfo = C_Container.GetContainerItemInfo(move.to.bagID, move.to.slot)
                local isSrcLocked = srcInfo and srcInfo.isLocked
                local isDstLocked = dstInfo and dstInfo.isLocked
                if not isSrcLocked and not isDstLocked then break end
                coroutine_yield()
            end

            ClearCursor()
            C_Container.PickupContainerItem(move.from.bagID, move.from.slot)
            C_Container.PickupContainerItem(move.to.bagID, move.to.slot)
            ClearCursor()

            coroutine_yield()  -- yield after each swap, resume next frame
        end

        onComplete()
    end)

    -- Drive the coroutine from OnUpdate
    local frame = GetMoveFrame()
    frame:SetScript("OnUpdate", function()
        if coroutine_status(moveCoroutine) == "dead" then
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
            return
        end

        local ok, err = coroutine_resume(moveCoroutine)
        if not ok then
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
            isSortActive = false
            ClearCursor()
            ns.DebugPrint("Move coroutine error: " .. tostring(err))
        end
    end)
    frame:Show()
end

--- Proceed with preload completion: start stacking or sorting.
--- @param bagIDs table Array of bag IDs to sort
--- @param scope string Sort scope name
local function OnPreloadComplete(bagIDs, scope)
    local db = ns.Addon.db.profile

    if db.sort.stackBeforeSort then
        ns.Stacker.StartStack(bagIDs, function()
            Sorter._DoSort(bagIDs, scope)
        end, function(err)
            ns.DebugPrint("Stack error: " .. tostring(err))
            Sorter._DoSort(bagIDs, scope)
        end)
    else
        Sorter._DoSort(bagIDs, scope)
    end
end

-------------------------------------------------------------------------------
-- Sort Eligibility
-------------------------------------------------------------------------------

--- Check whether sorting is allowed for the given scope.
--- @param scope string Sort scope: "bags", "bank", "reagent", "warbank", "all"
--- @return boolean canSort
--- @return string|nil reason Why sorting is not allowed
function Sorter.CanSort(scope)
    if isSortActive then
        return false, "already_sorting"
    end

    local db = ns.Addon.db.profile
    if InCombatLockdown() and db.sort.deferInCombat then
        return false, "in_combat"
    end

    local isBankScope = scope == "bank" or scope == "warbank" or scope == "all"
    if isBankScope and not isBankOpen then
        return false, "bank_not_open"
    end

    return true, nil
end

-------------------------------------------------------------------------------
-- Sort Execution
-------------------------------------------------------------------------------

--- Internal: perform the actual sort after preloading and optional stacking.
--- @param bagIDs table Array of bag IDs to sort
--- @param scope string Sort scope name (for logging only)
function Sorter._DoSort(bagIDs, scope) -- luacheck: ignore 212/scope
    local db = ns.Addon.db.profile
    local snapshot = ns.BagUtils.SnapshotBags(bagIDs, db)

    if #snapshot == 0 then
        isSortActive = false
        return
    end

    local moveQueue = ns.Algorithms.Sort(snapshot, db.sort.algorithm, ns.Algorithms.DefaultCompare)

    if #moveQueue == 0 then
        isSortActive = false
        ns.Print(L["Sort complete."])
        return
    end

    ExecuteMoves(moveQueue, function()
        isSortActive = false
        ns.Print(L["Sort complete."])
    end)
end

--- Start a sort operation for the given scope.
--- Handles combat deferral, bank validation, item preloading, and optional stacking.
--- @param scope string Sort scope: "bags", "bank", "reagent", "warbank", "all"
function Sorter.StartSort(scope)
    local db = ns.Addon.db.profile
    local canSort, reason = Sorter.CanSort(scope)

    if not canSort then
        if reason == "already_sorting" then
            ns.Print(L["Already sorting."])
            return
        end

        if reason == "in_combat" then
            if db.sort.deferInCombat then
                isSortDeferred = true
                deferredScope = scope
                ns.Print(L["Sort queued for after combat."])
            else
                ns.Print(L["Sort cancelled: in combat."])
            end
            return
        end

        if reason == "bank_not_open" then
            ns.Print(L["Sort cancelled: bank not open."])
            return
        end

        return
    end

    isSortActive = true
    ns.Print(L["Sort started."])

    -- Resolve bag IDs for the requested scope, filtering unsortable bags
    local allBagIDs = ns.BagUtils.GetBagIDsForScope(scope)
    local bagIDs = {}
    local bagCount = 0
    for _, bagID in ipairs(allBagIDs) do
        if ns.BagUtils.IsBagSortable(bagID, db) then
            bagCount = bagCount + 1
            bagIDs[bagCount] = bagID
        end
    end

    if bagCount == 0 then
        isSortActive = false
        ns.Print(L["Sort complete."])
        return
    end

    -- Preload uncached item data
    pendingPreloads = 0
    for _, bagID in ipairs(bagIDs) do
        local numSlots = C_Container.GetContainerNumSlots(bagID)
        if numSlots and numSlots > 0 then
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bagID, slot)
                if info and info.itemID then
                    if not C_Item.IsItemDataCachedByID(info.itemID) then
                        C_Item.RequestLoadItemDataByID(info.itemID)
                        pendingPreloads = pendingPreloads + 1
                    end
                end
            end
        end
    end

    if pendingPreloads > 0 then
        -- Store context for the ITEM_DATA_LOAD_RESULT handler
        pendingBagIDs = bagIDs
        pendingScope = scope

        -- Set a timeout so we don't wait forever
        preloadTimer = addon:ScheduleTimer(function()
            ns.DebugPrint(L["Item data preload timed out."])
            preloadTimer = nil
            pendingPreloads = 0

            local bags = pendingBagIDs
            local sc = pendingScope
            pendingBagIDs = nil
            pendingScope = nil

            if bags then
                OnPreloadComplete(bags, sc)
            else
                isSortActive = false
            end
        end, PRELOAD_TIMEOUT)
    else
        OnPreloadComplete(bagIDs, scope)
    end
end

--- Cancel any active or deferred sort operation.
function Sorter.CancelSort()
    isSortActive = false
    isSortDeferred = false
    deferredScope = nil
    pendingPreloads = 0
    pendingBagIDs = nil
    pendingScope = nil

    ClearCursor()

    if preloadTimer then
        addon:CancelTimer(preloadTimer)
        preloadTimer = nil
    end

    if moveFrame then
        moveFrame:SetScript("OnUpdate", nil)
        moveFrame:Hide()
    end

    moveCoroutine = nil
end

-------------------------------------------------------------------------------
-- Lifecycle
-------------------------------------------------------------------------------

--- Initialize the Sorter module. Registers bank and combat events.
--- @param addonArg table The AceAddon object
function Sorter.Initialize(addonArg)
    addon = addonArg

    -- Bank open/close tracking
    addon:RegisterEvent("BANKFRAME_OPENED", function()
        isBankOpen = true
    end)

    addon:RegisterEvent("BANKFRAME_CLOSED", function()
        isBankOpen = false
    end)

    -- Combat deferral: resume sort when combat ends
    addon:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if not isSortDeferred then return end

        local scope = deferredScope
        isSortDeferred = false
        deferredScope = nil

        if scope then
            Sorter.StartSort(scope)
        end
    end)

    -- Item data preload completion
    addon:RegisterEvent("ITEM_DATA_LOAD_RESULT", function(_, _, itemID, isSuccess)
        if pendingPreloads == 0 then return end  -- already done or cancelled

        pendingPreloads = pendingPreloads - 1
        if pendingPreloads < 0 then pendingPreloads = 0 end

        if not isSuccess then
            ns.DebugPrint("Item data load failed for itemID: " .. tostring(itemID))
        end

        if pendingPreloads == 0 then
            if preloadTimer then
                addon:CancelTimer(preloadTimer)
                preloadTimer = nil
            end

            local bags = pendingBagIDs
            local scope = pendingScope
            pendingBagIDs = nil
            pendingScope = nil

            if bags then
                OnPreloadComplete(bags, scope)
            end
        end
    end)
end

--- Shut down the Sorter module. Unregisters events and cancels active operations.
function Sorter.Shutdown()
    Sorter.CancelSort()

    if addon then
        addon:UnregisterEvent("BANKFRAME_OPENED")
        addon:UnregisterEvent("BANKFRAME_CLOSED")
        addon:UnregisterEvent("PLAYER_REGEN_ENABLED")
        addon:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
    end
end
