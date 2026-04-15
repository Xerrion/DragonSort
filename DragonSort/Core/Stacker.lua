-------------------------------------------------------------------------------
-- Stacker.lua
-- Async partial stack consolidation
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local _, ns = ...

local Stacker = ns.Stacker

-------------------------------------------------------------------------------
-- Cached WoW API
-------------------------------------------------------------------------------

local C_Container = C_Container
local ClearCursor = ClearCursor
local CreateFrame = CreateFrame
local coroutine_create = coroutine.create
local coroutine_resume = coroutine.resume
local coroutine_status = coroutine.status
local coroutine_yield = coroutine.yield
local ipairs = ipairs
local table_sort = table.sort
local tostring = tostring

-------------------------------------------------------------------------------
-- Module State
-------------------------------------------------------------------------------

local isStackActive = false
local stackFrame = nil
local stackCoroutine = nil

-------------------------------------------------------------------------------
-- Internal Helpers
-------------------------------------------------------------------------------

--- Create or reuse the hidden frame that drives the stacking coroutine via OnUpdate.
--- @return Frame The OnUpdate driver frame
local function GetStackFrame()
    if not stackFrame then
        stackFrame = CreateFrame("Frame")
        stackFrame:Hide()
    end
    return stackFrame
end

--- Build a flat list of consolidation operations from stack target groups.
--- Each operation is {srcBagID, srcSlot, dstBagID, dstSlot, splitCount}.
--- splitCount is nil for full pickups, or a number for partial splits.
--- @param targets table Array of {itemID, slots} groups from BagUtils.FindStackTargets
--- @return table Array of operation descriptors
local function BuildStackOps(targets)
    local ops = {}

    for _, group in ipairs(targets) do
        local slots = group.slots

        -- Sort by stackCount descending: fill the fullest stacks first
        table_sort(slots, function(a, b)
            return a.stackCount > b.stackCount
        end)

        -- Two-pointer approach: fill from front (dst), drain from back (src)
        local lo = 1
        local hi = #slots

        while lo < hi do
            local dst = slots[lo]
            local src = slots[hi]

            local spaceInDst = dst.maxStack - dst.stackCount
            if spaceInDst <= 0 then
                -- Destination is full, advance
                lo = lo + 1
            elseif src.stackCount <= 0 then
                -- Source is empty, retreat
                hi = hi - 1
            elseif src.stackCount <= spaceInDst then
                -- Source fits entirely into destination
                ops[#ops + 1] = {
                    srcBagID = src.bagID,
                    srcSlot = src.slot,
                    dstBagID = dst.bagID,
                    dstSlot = dst.slot,
                    splitCount = nil,  -- full pickup
                }
                dst.stackCount = dst.stackCount + src.stackCount
                src.stackCount = 0
                hi = hi - 1
            else
                -- Source is larger than available space; split
                ops[#ops + 1] = {
                    srcBagID = src.bagID,
                    srcSlot = src.slot,
                    dstBagID = dst.bagID,
                    dstSlot = dst.slot,
                    splitCount = spaceInDst,
                }
                dst.stackCount = dst.maxStack
                src.stackCount = src.stackCount - spaceInDst
                lo = lo + 1
            end
        end
    end

    return ops
end

-------------------------------------------------------------------------------
-- Public API
-------------------------------------------------------------------------------

--- Start asynchronous stack consolidation for the given bag IDs.
--- @param bagIDs table Array of bag IDs to consolidate
--- @param onComplete function|nil Callback on successful completion
--- @param onError function|nil Callback on error, receives reason string
function Stacker.StartStack(bagIDs, onComplete, onError)
    if isStackActive then
        if onError then onError("already active") end
        return
    end

    if not bagIDs or #bagIDs == 0 then
        if onComplete then onComplete() end
        return
    end

    local db = ns.Addon.db.profile
    local snapshot = ns.BagUtils.SnapshotBags(bagIDs, db)
    local targets = ns.BagUtils.FindStackTargets(snapshot)

    if #targets == 0 then
        if onComplete then onComplete() end
        return
    end

    local ops = BuildStackOps(targets)
    if #ops == 0 then
        if onComplete then onComplete() end
        return
    end

    isStackActive = true

    stackCoroutine = coroutine_create(function()
        for _, op in ipairs(ops) do
            -- Wait for both source and destination to be unlocked
            while true do
                local srcInfo = C_Container.GetContainerItemInfo(op.srcBagID, op.srcSlot)
                local dstInfo = C_Container.GetContainerItemInfo(op.dstBagID, op.dstSlot)
                local isSrcLocked = srcInfo and srcInfo.isLocked
                local isDstLocked = dstInfo and dstInfo.isLocked
                if not isSrcLocked and not isDstLocked then break end
                coroutine_yield()
            end

            ClearCursor()

            if op.splitCount then
                -- Split pickup: grab only the needed amount
                C_Container.SplitContainerItem(op.srcBagID, op.srcSlot, op.splitCount)
            else
                -- Full pickup
                C_Container.PickupContainerItem(op.srcBagID, op.srcSlot)
            end

            -- Place onto destination
            C_Container.PickupContainerItem(op.dstBagID, op.dstSlot)
            ClearCursor()

            coroutine_yield()
        end
    end)

    -- Drive the coroutine from OnUpdate
    local frame = GetStackFrame()
    frame:SetScript("OnUpdate", function()
        if coroutine_status(stackCoroutine) == "dead" then
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
            isStackActive = false
            if onComplete then onComplete() end
            return
        end

        local ok, err = coroutine_resume(stackCoroutine)
        if not ok then
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
            isStackActive = false
            ClearCursor()
            if onError then onError(tostring(err)) end
        end
    end)
    frame:Show()
end

--- Cancel any active stack consolidation.
function Stacker.Cancel()
    isStackActive = false
    ClearCursor()

    if stackFrame then
        stackFrame:SetScript("OnUpdate", nil)
        stackFrame:Hide()
    end

    stackCoroutine = nil
end

--- Initialize the Stacker module.
--- @param _addonArg table The AceAddon object (reserved for future use)
function Stacker.Initialize(_addonArg) -- luacheck: ignore 212/_addonArg
end

--- Shut down the Stacker module, cancelling any active operation.
function Stacker.Shutdown()
    Stacker.Cancel()
end
