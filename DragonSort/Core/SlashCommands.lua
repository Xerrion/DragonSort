-------------------------------------------------------------------------------
-- SlashCommands.lua
-- Slash command handler for DragonSort
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ... -- luacheck: ignore 211/ADDON_NAME

-------------------------------------------------------------------------------
-- Cached references
-------------------------------------------------------------------------------

local print = print
local ipairs = ipairs
local string_lower = string.lower
local string_match = string.match

-------------------------------------------------------------------------------
-- Help Display
-------------------------------------------------------------------------------

local function PrintHelp()
    local L = ns.L

    local helpEntries = {
        { "",              L["Toggle addon on/off"] },
        { " sort",         L["Sort current scope"] },
        { " sort bags",    L["Sort bags"] },
        { " sort bank",    L["Sort bank (requires bank open)"] },
        { " sort reagent", L["Sort reagent bag (Retail only)"] },
        { " sort warbank", L["Sort warbank (Retail only)"] },
        { " sort all",     L["Sort all containers"] },
        { " stack",        L["Consolidate partial stacks"] },
        { " config",       L["Open settings panel"] },
        { " minimap",      L["Toggle minimap icon"] },
        { " enable",       L["Enable addon"] },
        { " disable",      L["Disable addon"] },
        { " status",       L["Show current settings"] },
        { " help",         L["Show this help"] },
    }

    print(ns.COLOR_GOLD .. L["--- DragonSort Commands ---"] .. ns.COLOR_RESET)
    for _, entry in ipairs(helpEntries) do
        print("  " .. ns.COLOR_WHITE .. "/ds" .. entry[1] .. ns.COLOR_RESET .. " - " .. entry[2])
    end
end

-------------------------------------------------------------------------------
-- Status Display
-------------------------------------------------------------------------------

local function PrintStatus()
    if not ns.Addon or not ns.Addon.db then return end
    local L = ns.L
    local db = ns.Addon.db.profile

    print(ns.COLOR_GOLD .. L["--- DragonSort Status ---"] .. ns.COLOR_RESET)

    local enabledStr = db.enabled and (ns.COLOR_GREEN .. L["Yes"] .. ns.COLOR_RESET)
        or (ns.COLOR_RED .. L["No"] .. ns.COLOR_RESET)
    print("  " .. L["Enabled:"] .. " " .. enabledStr)
    print("  " .. L["Algorithm:"] .. " " .. db.sort.algorithm)
    print("  " .. L["Scope:"] .. " " .. db.sort.scope)
    print("  " .. L["Stack before sort:"] .. " " .. (db.sort.stackBeforeSort and L["Yes"] or L["No"]))
    print("  " .. L["Defer in combat:"] .. " " .. (db.sort.deferInCombat and L["Yes"] or L["No"]))
end

-------------------------------------------------------------------------------
-- Command Router
-------------------------------------------------------------------------------

local function NormalizeCommand(input)
    local trimmedInput = string_match(input or "", "^%s*(.-)%s*$")
    return string_lower(trimmedInput)
end

local function ToggleAddon()
    if not ns.Addon or not ns.Addon.db then return end
    local L = ns.L
    local db = ns.Addon.db.profile
    db.enabled = not db.enabled

    if db.enabled then
        ns.Addon:Enable()
        ns.Print(L["Addon enabled"])
        return
    end

    ns.Addon:Disable()
    ns.Print(L["Addon disabled"])
end

function ns.HandleSlashCommand(input)
    local L = ns.L
    local cmd = NormalizeCommand(input)

    if cmd == "" or cmd == "toggle" then
        ToggleAddon()
    elseif cmd == "sort" then
        local scope = ns.Addon.db.profile.sort.scope
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort(scope)
        end
    elseif cmd == "sort bags" then
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort("bags")
        end
    elseif cmd == "sort bank" then
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort("bank")
        end
    elseif cmd == "sort reagent" then
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort("reagent")
        end
    elseif cmd == "sort warbank" then
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort("warbank")
        end
    elseif cmd == "sort all" then
        if ns.Sorter.StartSort then
            ns.Sorter.StartSort("all")
        end
    elseif cmd == "stack" then
        if ns.Stacker.StartStack and ns.BagUtils.GetPlayerBagIDs then
            ns.Stacker.StartStack(ns.BagUtils.GetPlayerBagIDs())
        end
    elseif cmd == "config" or cmd == "options" or cmd == "settings" then
        if ns.ToggleConfigWindow then
            ns.ToggleConfigWindow()
        end
    elseif cmd == "minimap" then
        if ns.MinimapIcon.Toggle then
            ns.MinimapIcon.Toggle()
        end
    elseif cmd == "enable" then
        if not ns.Addon or not ns.Addon.db then return end
        local db = ns.Addon.db.profile
        if not db.enabled then
            db.enabled = true
            ns.Addon:Enable()
        end
        ns.Print(L["Addon enabled"])
    elseif cmd == "disable" then
        if not ns.Addon or not ns.Addon.db then return end
        local db = ns.Addon.db.profile
        if db.enabled then
            db.enabled = false
            ns.Addon:Disable()
        end
        ns.Print(L["Addon disabled"])
    elseif cmd == "status" then
        PrintStatus()
    elseif cmd == "help" or cmd == "?" then
        PrintHelp()
    else
        ns.Print(L["Unknown command:"] .. " " .. ns.COLOR_WHITE .. cmd .. ns.COLOR_RESET)
        PrintHelp()
    end
end
