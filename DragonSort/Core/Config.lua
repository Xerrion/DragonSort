-------------------------------------------------------------------------------
-- Config.lua
-- AceDB defaults and schema migration
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ... -- luacheck: ignore 211/ADDON_NAME

-------------------------------------------------------------------------------
-- Database Defaults
-------------------------------------------------------------------------------

local defaults = {
    profile = {
        enabled = true,
        debug = false,
        schemaVersion = 0,

        minimap = {
            hide = false,
        },

        sort = {
            algorithm = "cycle",       -- "cycle"|"selection"|"insertion"|"shell"
            scope = "bags",            -- "bags"|"bank"|"reagent"|"warbank"|"all"
            stackBeforeSort = true,
            deferInCombat = true,
            respectDisableFlag = true,
        },

        sortKey = {
            primary = "type",       -- "type"|"quality"|"ilvl"|"name"|"quantity"
            secondary = "quality",
            tertiary = "ilvl",
            junkPosition = "end",   -- "end"|"beginning"
        },
    },
}

-------------------------------------------------------------------------------
-- Profile Migration
-------------------------------------------------------------------------------

local CURRENT_SCHEMA = 1

-- Simple single-field migrations (will grow as schema evolves)
local SIMPLE_MIGRATIONS = {}

local function MigrateProfile(db)
    local profile = db.profile
    profile.schemaVersion = profile.schemaVersion or 0

    -- Simple single-field migrations
    for _, migration in ipairs(SIMPLE_MIGRATIONS) do
        if profile.schemaVersion < migration.version then
            if not profile[migration.section] then
                profile[migration.section] = {}
            end
            if profile[migration.section][migration.key] == nil then
                profile[migration.section][migration.key] = migration.default
            end
            profile.schemaVersion = migration.version
        end
    end

    -- Ensure schema version is current even when no migrations ran
    if profile.schemaVersion < CURRENT_SCHEMA then
        profile.schemaVersion = CURRENT_SCHEMA
    end
end

-------------------------------------------------------------------------------
-- Initialization (called from Init.lua OnInitialize)
-------------------------------------------------------------------------------

function ns.InitializeDB(addon)
    addon.db = LibStub("AceDB-3.0"):New("DragonSortDB", defaults, true)

    -- Migrate active profile
    MigrateProfile(addon.db)

    -- Re-migrate on profile changes
    addon.db.RegisterCallback(addon, "OnProfileChanged", function() MigrateProfile(addon.db) end)
    addon.db.RegisterCallback(addon, "OnProfileCopied", function() MigrateProfile(addon.db) end)
    addon.db.RegisterCallback(addon, "OnProfileReset", function() MigrateProfile(addon.db) end)
end
