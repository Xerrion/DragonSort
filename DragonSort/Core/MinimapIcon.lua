-------------------------------------------------------------------------------
-- MinimapIcon.lua
-- Minimap button via LibDBIcon-1.0 and LibDataBroker-1.1
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

local IsShiftKeyDown = IsShiftKeyDown

local L = ns.L

local MinimapIcon = ns.MinimapIcon

-------------------------------------------------------------------------------
-- Click and Tooltip Handlers
-------------------------------------------------------------------------------

local function OnMinimapClick(_, button)
    if button == "LeftButton" then
        if IsShiftKeyDown() then
            if ns.Sorter.StartSort then
                ns.Sorter.StartSort(ns.Addon.db.profile.sort.scope)
            end
        else
            if ns.ToggleConfigWindow then
                ns.ToggleConfigWindow()
            end
        end
    elseif button == "RightButton" then
        if ns.HandleSlashCommand then
            ns.HandleSlashCommand("help")
        end
    end
end

local function OnMinimapTooltipShow(tooltip)
    tooltip:AddDoubleLine("DragonSort", ns.VERSION or "", 1, 0.82, 0, 0.6, 0.6, 0.6)
    tooltip:AddLine(" ")

    local db = ns.Addon.db.profile
    local status = db.enabled and (ns.COLOR_GREEN .. L["Enabled"] .. ns.COLOR_RESET)
        or (ns.COLOR_RED .. L["Disabled"] .. ns.COLOR_RESET)
    tooltip:AddLine(L["Status:"] .. " " .. status)
    tooltip:AddLine(" ")

    tooltip:AddLine(ns.COLOR_WHITE .. L["Left-Click"] .. ns.COLOR_RESET .. " - " .. L["Open settings"])
    tooltip:AddLine(ns.COLOR_WHITE .. L["Shift-Left-Click"] .. ns.COLOR_RESET .. " - " .. L["Sort bags"])
    tooltip:AddLine(ns.COLOR_WHITE .. L["Right-Click"] .. ns.COLOR_RESET .. " - " .. L["Show help"])
end

-------------------------------------------------------------------------------
-- Initialization
-------------------------------------------------------------------------------

function MinimapIcon.Initialize()
    local LDB = LibStub("LibDataBroker-1.1", true)
    local LDBIcon = LibStub("LibDBIcon-1.0", true)

    if not LDB or not LDBIcon then
        ns.DebugPrint("LibDataBroker or LibDBIcon not found, minimap icon disabled")
        return
    end

    local dataObject = LDB:NewDataObject(ADDON_NAME, {
        type = "launcher",
        icon = "Interface\\AddOns\\DragonSort\\DragonSort_Icon",
        label = "DragonSort",
        text = "DragonSort",
        OnClick = OnMinimapClick,
        OnTooltipShow = OnMinimapTooltipShow,
    })

    LDBIcon:Register(ADDON_NAME, dataObject, ns.Addon.db.profile.minimap)

    if ns.Addon.db.profile.minimap.hide then
        LDBIcon:Hide(ADDON_NAME)
    end

    ns.DebugPrint("Minimap icon initialized")
end

function MinimapIcon.Toggle()
    local LDBIcon = LibStub("LibDBIcon-1.0", true)
    if not LDBIcon then
        return
    end

    local db = ns.Addon.db.profile.minimap
    if db.hide then
        LDBIcon:Show(ADDON_NAME)
        db.hide = false
    else
        LDBIcon:Hide(ADDON_NAME)
        db.hide = true
    end
end
