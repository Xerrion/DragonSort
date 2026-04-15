-------------------------------------------------------------------------------
-- Init.lua
-- DragonSort addon bootstrap and namespace setup
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

local C_AddOns = C_AddOns -- luacheck: ignore 211/C_AddOns

-------------------------------------------------------------------------------
-- Constants
-------------------------------------------------------------------------------

ns.ADDON_NAME = ADDON_NAME
ns.ADDON_TITLE = "DragonSort"
ns.VERSION = "@project-version@"

-- Color constants
ns.COLOR_GOLD = "|cffffd700"
ns.COLOR_GREEN = "|cff00ff00"
ns.COLOR_RED = "|cffff0000"
ns.COLOR_GRAY = "|cff888888"
ns.COLOR_WHITE = "|cffffffff"
ns.COLOR_RESET = "|r"

-------------------------------------------------------------------------------
-- Namespace sub-tables (populated by other files)
-------------------------------------------------------------------------------

ns.BagUtils = {}
ns.Algorithms = {}
ns.Stacker = {}
ns.Sorter = {}
ns.ConfigWindow = {}
ns.MinimapIcon = {}

-------------------------------------------------------------------------------
-- AceAddon Setup
-------------------------------------------------------------------------------

local Addon = LibStub("AceAddon-3.0"):NewAddon(ADDON_NAME, "AceConsole-3.0", "AceEvent-3.0", "AceTimer-3.0")
ns.Addon = Addon
ns.L = LibStub("AceLocale-3.0"):GetLocale(ADDON_NAME)

local L = ns.L

-------------------------------------------------------------------------------
-- Utility: Print with addon prefix
-------------------------------------------------------------------------------

function ns.Print(msg)
    print(ns.COLOR_GOLD .. "[DragonSort]|r " .. msg)
end

function ns.DebugPrint(msg)
    local db = ns.Addon.db
    if db and db.profile and db.profile.debug then
        print(ns.COLOR_GRAY .. "[DragonSort Debug]|r " .. msg)
    end
end

-------------------------------------------------------------------------------
-- Bridge global for companion addons (e.g. DragonSort_Options)
-------------------------------------------------------------------------------

DragonSortNS = ns

-------------------------------------------------------------------------------
-- AceAddon Lifecycle
-------------------------------------------------------------------------------

-- Module initialization order matters: utilities first, then consumers.
-- passAddon = true passes the AceAddon object to Initialize(addon).
local MODULES = {
    { name = "BagUtils" },
    { name = "Stacker",  passAddon = true },
    { name = "Sorter",   passAddon = true },
}

function Addon:OnInitialize()
    ns.InitializeDB(self)

    self:RegisterChatCommand("dragonsort", "OnSlashCommand")
    self:RegisterChatCommand("ds", "OnSlashCommand")

    if ns.MinimapIcon.Initialize then
        ns.MinimapIcon.Initialize()
    end

    ns.Print(L["Loaded. Type /ds help for commands."])
end

function Addon:OnEnable()
    local db = self.db and self.db.profile
    if not db or not db.enabled then
        return
    end

    -- Initialize modules in declared order
    for _, mod in ipairs(MODULES) do
        local m = ns[mod.name]
        if m and m.Initialize then
            if mod.passAddon then
                m.Initialize(self)
            else
                m.Initialize()
            end
        end
    end
end

function Addon:OnDisable()
    -- Shutdown modules in reverse order for clean teardown
    for i = #MODULES, 1, -1 do
        local m = ns[MODULES[i].name]
        if m and m.Shutdown then
            m.Shutdown()
        end
    end
end

function Addon:OnSlashCommand(input)
    if ns.HandleSlashCommand then
        ns.HandleSlashCommand(input)
    end
end
