-------------------------------------------------------------------------------
-- Algorithms.lua
-- Pure sorting algorithms for bag slot arrays
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local _, ns = ...

local Algorithms = ns.Algorithms

-------------------------------------------------------------------------------
-- Cached locals
-------------------------------------------------------------------------------

local table_sort = table.sort
local table_insert = table.insert
local bit_band = bit.band
local ipairs = ipairs

-------------------------------------------------------------------------------
-- Default Comparator
-------------------------------------------------------------------------------

--- Compare two slot descriptors by sortKey. Empty slots sort after non-empty.
--- @param a table Slot descriptor
--- @param b table Slot descriptor
--- @return boolean True if a should come before b
function Algorithms.DefaultCompare(a, b)
    -- Empty slots always sort after non-empty
    if a.isEmpty and not b.isEmpty then return false end
    if not a.isEmpty and b.isEmpty then return true end
    if a.isEmpty and b.isEmpty then return false end

    -- Compare by sortKey (lexicographic)
    return a.sortKey < b.sortKey
end

-------------------------------------------------------------------------------
-- Specialty Bag Compatibility
-------------------------------------------------------------------------------

--- Check whether two slot descriptors can be swapped across bags.
--- Same-bag swaps are always allowed. Cross-bag swaps require that each item
--- is compatible with the other slot's bag family.
--- @param slotA table Slot descriptor (must have bagID, bagFamily, itemFamily)
--- @param slotB table Slot descriptor (must have bagID, bagFamily, itemFamily)
--- @return boolean True if the swap is allowed
local function IsSwapCompatible(slotA, slotB)
    if slotA.bagID == slotB.bagID then return true end

    -- Can slotA's item go into slotB's bag?
    local canAGoToB = (slotB.bagFamily == 0)
        or (slotA.itemFamily == 0)
        or (bit_band(slotB.bagFamily, slotA.itemFamily) > 0)
    if not canAGoToB then return false end

    -- Can slotB's item go into slotA's bag?
    local canBGoToA = (slotA.bagFamily == 0)
        or (slotB.itemFamily == 0)
        or (bit_band(slotA.bagFamily, slotB.itemFamily) > 0)
    return canBGoToA
end

-------------------------------------------------------------------------------
-- Move Queue Builder (shared by all algorithms)
-------------------------------------------------------------------------------

--- Build a move queue by comparing original slot positions to sorted target positions.
--- Uses cycle detection to produce the minimum number of swaps.
--- @param current table Array of slot descriptors in their original positions
--- @param target table Array of slot descriptors in their desired (sorted) positions
--- @return table Array of {from={bagID,slot}, to={bagID,slot}} move instructions
local function BuildMoveQueue(current, target)
    local n = #current
    if n == 0 then return {} end

    -- posMap[i] = j means "the content at current position i needs to move to position j"
    -- target[j].origIndex tells us which current position that content came from.
    -- So: posMap[target[j].origIndex] = j (content from position origIndex goes to position j)
    local posMap = {}
    for j = 1, n do
        posMap[target[j].origIndex] = j
    end

    -- Find cycles in the permutation and emit swaps
    local moveQueue = {}
    local isVisited = {}

    for cycleStart = 1, n do
        if not isVisited[cycleStart] and posMap[cycleStart] ~= cycleStart then
            -- Trace the cycle
            local cycle = {}
            local pos = cycleStart
            while not isVisited[pos] do
                isVisited[pos] = true
                cycle[#cycle + 1] = pos
                pos = posMap[pos]
            end

            -- Pre-check: simulate all swaps in this cycle to verify compatibility at each step
            local isCycleCompatible = true
            local simCurrent = {}
            for idx = 1, #current do
                simCurrent[idx] = current[idx]
            end
            for k = 2, #cycle do
                if not IsSwapCompatible(simCurrent[cycle[1]], simCurrent[cycle[k]]) then
                    isCycleCompatible = false
                    break
                end
                simCurrent[cycle[1]], simCurrent[cycle[k]] = simCurrent[cycle[k]], simCurrent[cycle[1]]
            end

            if not isCycleCompatible then
                ns.DebugPrint("Skipping cycle due to specialty bag incompatibility.")
            else
                -- Reset simCurrent from the unmodified current (still original order for this cycle)
                for idx = 1, #current do
                    simCurrent[idx] = current[idx]
                end
                -- Emit moves using simCurrent for stable reads; sync current for future cycle tracing
                for k = 2, #cycle do
                    local pivotSlot  = simCurrent[cycle[1]]
                    local targetSlot = simCurrent[cycle[k]]
                    table_insert(moveQueue, {
                        from = { bagID = pivotSlot.bagID,  slot = pivotSlot.slot  },
                        to   = { bagID = targetSlot.bagID, slot = targetSlot.slot },
                    })
                    -- Update both arrays: simCurrent tracks reads; current tracks posMap consistency
                    simCurrent[cycle[1]], simCurrent[cycle[k]] = simCurrent[cycle[k]], simCurrent[cycle[1]]
                    current[cycle[1]], current[cycle[k]] = current[cycle[k]], current[cycle[1]]
                end
            end
        end
    end

    return moveQueue
end

-------------------------------------------------------------------------------
-- Cycle Sort
-------------------------------------------------------------------------------

--- Sort using cycle detection for minimum swaps.
--- @param slots table Array of slot descriptors
--- @param compare function Comparator function(a, b) -> boolean
--- @return table Move queue
function Algorithms.CycleSort(slots, compare)
    local n = #slots
    if n <= 1 then return {} end

    -- Tag each slot with its original position
    for i = 1, n do
        slots[i].origIndex = i
    end

    -- Create sorted copy (shallow copy of references, then sort)
    local target = {}
    for i = 1, n do
        target[i] = slots[i]
    end
    table_sort(target, compare)

    -- Build move queue from the permutation
    local moveQueue = BuildMoveQueue(slots, target)

    -- Clean up origIndex tags
    for i = 1, n do
        slots[i].origIndex = nil
    end

    return moveQueue
end

-------------------------------------------------------------------------------
-- Selection Sort
-------------------------------------------------------------------------------

--- Sort using selection sort - simple but O(n^2) swaps.
--- @param slots table Array of slot descriptors
--- @param compare function Comparator function(a, b) -> boolean
--- @return table Move queue
function Algorithms.SelectionSort(slots, compare)
    local n = #slots
    if n <= 1 then return {} end

    -- Work on a copy to avoid mutating input
    local copy = {}
    for i = 1, n do
        copy[i] = slots[i]
    end

    local moveQueue = {}

    for i = 1, n - 1 do
        local minIdx = i
        for j = i + 1, n do
            if compare(copy[j], copy[minIdx]) then
                minIdx = j
            end
        end

        if minIdx ~= i then
            -- Skip cross-bag swaps where either item is incompatible with the destination bag
            if IsSwapCompatible(copy[i], copy[minIdx]) then
                -- Emit the swap using the physical bag positions
                table_insert(moveQueue, {
                    from = { bagID = copy[i].bagID, slot = copy[i].slot },
                    to = { bagID = copy[minIdx].bagID, slot = copy[minIdx].slot },
                })

                -- Swap in our working copy
                copy[i], copy[minIdx] = copy[minIdx], copy[i]
            end
        end
    end

    return moveQueue
end

-------------------------------------------------------------------------------
-- Insertion Sort
-------------------------------------------------------------------------------

--- Sort using insertion sort - good for nearly-sorted bags.
--- @param slots table Array of slot descriptors
--- @param compare function Comparator function(a, b) -> boolean
--- @return table Move queue
function Algorithms.InsertionSort(slots, compare)
    local n = #slots
    if n <= 1 then return {} end

    -- Work on a copy to avoid mutating input
    local copy = {}
    for i = 1, n do
        copy[i] = slots[i]
    end

    local moveQueue = {}

    for i = 2, n do
        local key = copy[i]
        local j = i - 1

        -- Find insertion point by scanning left
        while j >= 1 and compare(key, copy[j]) do
            j = j - 1
        end
        j = j + 1  -- insertion position

        if j < i then
            -- Shift elements right: emit one move per displaced element
            -- The physical effect is: item at position i moves to position j,
            -- and everything from j..i-1 shifts right by one.
            -- We emit these as individual swaps from position i backwards.
            for k = i, j + 1, -1 do
                if IsSwapCompatible(copy[k], copy[k - 1]) then
                    table_insert(moveQueue, {
                        from = { bagID = copy[k].bagID, slot = copy[k].slot },
                        to = { bagID = copy[k - 1].bagID, slot = copy[k - 1].slot },
                    })
                    copy[k], copy[k - 1] = copy[k - 1], copy[k]
                else
                    ns.DebugPrint("Skipping insertion chain due to specialty bag incompatibility.")
                    break
                end
            end
        end
    end

    return moveQueue
end

-------------------------------------------------------------------------------
-- Shell Sort
-------------------------------------------------------------------------------

-- Ciura gap sequence
local GAPS = { 701, 301, 132, 57, 23, 10, 4, 1 }

--- Sort using Shell sort - efficient general-purpose algorithm.
--- @param slots table Array of slot descriptors
--- @param compare function Comparator function(a, b) -> boolean
--- @return table Move queue
function Algorithms.ShellSort(slots, compare)
    local n = #slots
    if n <= 1 then return {} end

    -- Work on a copy to avoid mutating input
    local copy = {}
    for i = 1, n do
        copy[i] = slots[i]
    end

    local moveQueue = {}

    for _, gap in ipairs(GAPS) do
        if gap < n then
            for i = gap + 1, n do
                local key = copy[i]
                local j = i

                -- Insertion sort with gap stride
                while j > gap and compare(key, copy[j - gap]) do
                    if IsSwapCompatible(copy[j], copy[j - gap]) then
                        table_insert(moveQueue, {
                            from = { bagID = copy[j].bagID, slot = copy[j].slot },
                            to = { bagID = copy[j - gap].bagID, slot = copy[j - gap].slot },
                        })
                        copy[j], copy[j - gap] = copy[j - gap], copy[j]
                        j = j - gap
                    else
                        ns.DebugPrint("Skipping insertion chain due to specialty bag incompatibility.")
                        break
                    end
                end
            end
        end
    end

    return moveQueue
end

-------------------------------------------------------------------------------
-- Dispatcher
-------------------------------------------------------------------------------

local ALGORITHM_MAP = {
    cycle     = Algorithms.CycleSort,
    selection = Algorithms.SelectionSort,
    insertion = Algorithms.InsertionSort,
    shell     = Algorithms.ShellSort,
}

--- Dispatch to the appropriate sorting algorithm.
--- @param slots table Array of slot descriptors
--- @param algorithm string Algorithm name: "cycle", "selection", "insertion", "shell"
--- @param compare function Comparator function(a, b) -> boolean
--- @return table Move queue
function Algorithms.Sort(slots, algorithm, compare)
    local sortFn = ALGORITHM_MAP[algorithm] or Algorithms.CycleSort
    return sortFn(slots, compare)
end
