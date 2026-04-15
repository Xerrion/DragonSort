-------------------------------------------------------------------------------
-- ConfigWindow.lua
-- Configuration window management for DragonSort
-- Loads DragonSort_Options companion addon on demand
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local _, ns = ...

local C_AddOns = C_AddOns
local IsAddOnLoaded = IsAddOnLoaded

local L = ns.L

-------------------------------------------------------------------------------
-- Helpers
-------------------------------------------------------------------------------

local function IsOptionsLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded("DragonSort_Options")
    elseif IsAddOnLoaded then
        return IsAddOnLoaded("DragonSort_Options")
    end
    return false
end

local function LoadOptions()
    if IsOptionsLoaded() then
        return true
    end

    if C_AddOns and C_AddOns.LoadAddOn then
        C_AddOns.LoadAddOn("DragonSort_Options")
    elseif LoadAddOn then
        LoadAddOn("DragonSort_Options")
    end

    return IsOptionsLoaded()
end

-------------------------------------------------------------------------------
-- Config Window Management
-------------------------------------------------------------------------------

function ns.OpenConfigWindow()
    if not LoadOptions() then
        ns.Print(L["Could not load options addon."])
        return
    end

    if DragonSort_Options and DragonSort_Options.Open then
        DragonSort_Options.Open()
    end
end

function ns.CloseConfigWindow()
    if DragonSort_Options and DragonSort_Options.Close then
        DragonSort_Options.Close()
    end
end

function ns.ToggleConfigWindow()
    if DragonSort_Options and DragonSort_Options.Toggle then
        DragonSort_Options.Toggle()
    else
        ns.OpenConfigWindow()
    end
end
