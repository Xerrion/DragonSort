std = "lua51"
max_line_length = 120
codes = true
exclude_files = {
    "DragonSort/Libs/",
    "DragonSort_Options/Libs/",
    ".release/",
    ".types.lua",
}

ignore = {
    "212/self",
    "211/ADDON_NAME",
    "211/_.*",
    "212/_.*",
    "213/_.*",
}

read_globals = {
    -- Lua
    "table", "string", "math", "pairs", "ipairs", "type", "tostring", "tonumber",
    "select", "unpack", "wipe", "strsplit", "strmatch", "strtrim", "format", "pcall",
    "coroutine", "bit",

    -- WoW API - General
    "CreateFrame", "GetTime", "UIParent", "_G",
    "PlaySound", "SOUNDKIT", "C_Timer",

    -- Libraries
    "LibStub",

    -- WoW Globals
    "STANDARD_TEXT_FONT",
}

-----------------------------------------------------------------------
-- DragonSort (main addon)
-----------------------------------------------------------------------
files["DragonSort/"] = {
    globals = {
        "DragonSortDB",
        "DragonSortNS",
        "SLASH_DRAGONSORT1",
        "SLASH_DRAGONSORT2",
        "SlashCmdList",
    },

    read_globals = {
        -- WoW API - General
        "UnitName", "InCombatLockdown", "UnitIsDead",
        "IsShiftKeyDown",
        "C_AddOns", "IsAddOnLoaded", "LoadAddOn",

        -- WoW API - Container / Bags
        "C_Container", "ClearCursor", "CursorHasItem", "GetCursorInfo",
        "GetContainerNumFreeSlots",
        "SplitContainerItem",

        -- WoW API - Item
        "C_Item", "GetItemInfo", "GetItemInfoInstant",
        "GetItemFamily",
        "ItemLocation",

        -- WoW API - UI
        "Settings", "InterfaceOptionsFrame_OpenToCategory",

        -- WoW Globals - Version detection
        "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE",
        "WOW_PROJECT_BURNING_CRUSADE_CLASSIC", "WOW_PROJECT_MISTS_CLASSIC",

        -- WoW Globals - Bag constants
        "NUM_BAG_SLOTS", "NUM_BAG_SLOTS_BANK_BAG", "NUM_BANKBAGSLOTS",
        "Enum",

        -- WoW Globals - Item quality
        "ITEM_QUALITY_COLORS",
        "UNKNOWN",

        -- Companion addons
        "DragonSort_Options",
    },
}

-----------------------------------------------------------------------
-- DragonSort_Options (companion addon)
-----------------------------------------------------------------------
files["DragonSort_Options/"] = {
    globals = {
        "DragonSort_Options",
    },

    read_globals = {
        -- DragonSort bridge
        "DragonSortNS",

        -- DragonWidgets shared library
        "DragonWidgetsNS",

        -- WoW Globals
        "UNKNOWN",
    },
}
