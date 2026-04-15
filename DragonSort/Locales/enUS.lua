-------------------------------------------------------------------------------
-- enUS.lua
-- English (US) locale - base/default
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, _ = ...
local L = LibStub("AceLocale-3.0"):NewLocale(ADDON_NAME, "enUS", true, true)
if not L then return end

-- Core/Init.lua
L["Loaded. Type /ds help for commands."] = true

-- Core/SlashCommands.lua
L["--- DragonSort Commands ---"] = true
L["--- DragonSort Status ---"] = true
L["Toggle addon on/off"] = true
L["Sort current scope"] = true
L["Sort bags"] = true
L["Sort bank (requires bank open)"] = true
L["Sort reagent bag (Retail only)"] = true
L["Sort warbank (Retail only)"] = true
L["Sort all containers"] = true
L["Consolidate partial stacks"] = true
L["Open settings panel"] = true
L["Toggle minimap icon"] = true
L["Enable addon"] = true
L["Disable addon"] = true
L["Show current settings"] = true
L["Show this help"] = true
L["Addon enabled"] = true
L["Addon disabled"] = true
L["Enabled:"] = true
L["Algorithm:"] = true
L["Scope:"] = true
L["Stack before sort:"] = true
L["Defer in combat:"] = true
L["Yes"] = true
L["No"] = true
L["Unknown command:"] = true

-- Core/ConfigWindow.lua
L["Could not load options addon."] = true

-- Core/MinimapIcon.lua
L["Enabled"] = true
L["Disabled"] = true
L["Status:"] = true
L["Left-Click"] = true
L["Shift-Left-Click"] = true
L["Right-Click"] = true
L["Open settings"] = true
L["Show help"] = true

-- Core/Sorter.lua
L["Sort started."] = true
L["Sort complete."] = true
L["Sort cancelled: in combat."] = true
L["Sort cancelled: bank not open."] = true
L["Sort queued for after combat."] = true
L["Stacking complete."] = true
L["Open the bank first."] = true
L["Already sorting."] = true
L["Item data preload timed out."] = true

-- DragonSort_Options/Core/Core.lua
-- (no additional keys needed)

-- DragonSort_Options/Tabs/GeneralTab.lua
L["General"] = true
L["Sort Options"] = true
L["Sort Keys"] = true
L["Enable or disable the addon"] = true
L["Show minimap button"] = true
L["Toggle the minimap button"] = true
L["Stack before sort"] = true
L["Consolidate partial stacks before sorting"] = true
L["Defer in combat"] = true
L["Queue sort requests during combat and run them when combat ends"] = true
L["Respect disable flag"] = true
L["Skip bags marked as non-sortable"] = true
L["Sort algorithm"] = true
L["Algorithm used to sort items"] = true
L["Cycle Sort"] = true
L["Selection Sort"] = true
L["Insertion Sort"] = true
L["Shell Sort"] = true
L["Sort scope"] = true
L["Which containers to sort"] = true
L["Bags"] = true
L["Bank"] = true
L["Reagent bag"] = true
L["Warbank"] = true
L["All"] = true
L["Sort now"] = true
L["Primary sort key"] = true
L["First criterion used when comparing items"] = true
L["Secondary sort key"] = true
L["Second criterion used when the primary key is equal"] = true
L["Tertiary sort key"] = true
L["Third criterion used when the first two keys are equal"] = true
L["Item type"] = true
L["Item quality"] = true
L["Item level"] = true
L["Alphabetical"] = true
L["Quantity"] = true
L["Junk position"] = true
L["Where to place junk-quality items in the sort order"] = true
L["End"] = true
L["Beginning"] = true
