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

            -- Emit swaps: swap cycle[1] with each subsequent element
            -- This resolves the cycle in (#cycle - 1) swaps
            for k = 2, #cycle do
                table_insert(moveQueue, {
                    from = { bagID = current[cycle[1]].bagID, slot = current[cycle[1]].slot },
                    to = { bagID = current[cycle[k]].bagID, slot = current[cycle[k]].slot },
                })
                -- Update current so the pivot tracks its new physical position
                current[cycle[1]], current[cycle[k]] = current[cycle[k]], current[cycle[1]]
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
            -- Emit the swap using the physical bag positions
            table_insert(moveQueue, {
                from = { bagID = copy[i].bagID, slot = copy[i].slot },
                to = { bagID = copy[minIdx].bagID, slot = copy[minIdx].slot },
            })

            -- Swap in our working copy
            copy[i], copy[minIdx] = copy[minIdx], copy[i]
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
                table_insert(moveQueue, {
                    from = { bagID = copy[k].bagID, slot = copy[k].slot },
                    to = { bagID = copy[k - 1].bagID, slot = copy[k - 1].slot },
                })

                -- Swap in working copy to track physical positions
                copy[k], copy[k - 1] = copy[k - 1], copy[k]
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
                    -- Emit swap for each displacement
                    table_insert(moveQueue, {
                        from = { bagID = copy[j].bagID, slot = copy[j].slot },
                        to = { bagID = copy[j - gap].bagID, slot = copy[j - gap].slot },
                    })

                    copy[j], copy[j - gap] = copy[j - gap], copy[j]
                    j = j - gap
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
