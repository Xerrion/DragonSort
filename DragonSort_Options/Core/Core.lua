-------------------------------------------------------------------------------
-- Core.lua
-- DragonSort_Options bootstrap - bridges DragonWidgets for DragonSort config
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ... -- luacheck: ignore 211/ADDON_NAME

-------------------------------------------------------------------------------
-- Cached Lua globals
-------------------------------------------------------------------------------

local tinsert = table.insert

-------------------------------------------------------------------------------
-- DragonWidgets bridge
-------------------------------------------------------------------------------

local DW = DragonWidgetsNS
if not DW then
    error("[DragonSort_Options] DragonWidgets is not loaded. Ensure DragonWidgets is installed and enabled.", 2)
end

ns.DW = DW

-------------------------------------------------------------------------------
-- Localization
-------------------------------------------------------------------------------

ns.L = LibStub("AceLocale-3.0"):GetLocale("DragonSort")

-------------------------------------------------------------------------------
-- Tab registry (populated by subsequent tab files)
-------------------------------------------------------------------------------

ns.Tabs = {}

-------------------------------------------------------------------------------
-- Panel state
-------------------------------------------------------------------------------

local panelResult

-------------------------------------------------------------------------------
-- Create the options panel (called lazily on first Open)
-------------------------------------------------------------------------------

local function CreateOptionsPanel()
    ns.dsns = _G.DragonSortNS
    if not ns.dsns then
        print("|cffff6600[DragonSort_Options]|r DragonSort namespace not found.")
        return
    end

    local tabDefs = {}
    for i = 1, #ns.Tabs do
        tinsert(tabDefs, ns.Tabs[i])
    end

    panelResult = DW.CreateOptionsPanel({
        name = "DragonSortOptionsFrame",
        title = "DragonSort Options",
        width = 800,
        height = 600,
        tabs = tabDefs,
    })

    ns.RefreshVisibleWidgets = panelResult.RefreshVisibleWidgets
end

-------------------------------------------------------------------------------
-- Global API
-------------------------------------------------------------------------------

DragonSort_Options = {}

function DragonSort_Options.Open()
    if not panelResult then
        CreateOptionsPanel()
    end
    if not panelResult then return end
    panelResult.Open()
end

function DragonSort_Options.Close()
    if not panelResult then return end
    panelResult.Close()
end

function DragonSort_Options.Toggle()
    if not panelResult then
        CreateOptionsPanel()
    end
    if not panelResult then return end
    panelResult.Toggle()
end
