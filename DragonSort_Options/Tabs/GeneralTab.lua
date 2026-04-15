-------------------------------------------------------------------------------
-- GeneralTab.lua
-- General settings tab: enable, minimap, sort options, sort keys
--
-- Supported versions: Retail, MoP Classic, TBC Anniversary
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ... -- luacheck: ignore 211/ADDON_NAME

-------------------------------------------------------------------------------
-- Cached globals
-------------------------------------------------------------------------------

local math_abs = math.abs

-------------------------------------------------------------------------------
-- DragonWidgets references
-------------------------------------------------------------------------------

local W = ns.DW.Widgets
local LC = ns.DW.LayoutConstants
local L = ns.L

-------------------------------------------------------------------------------
-- Namespace references
-------------------------------------------------------------------------------

local dsns

-------------------------------------------------------------------------------
-- Dropdown value tables
-------------------------------------------------------------------------------

local ALGORITHM_VALUES = {
    { value = "cycle",     text = L["Cycle Sort"] },
    { value = "selection", text = L["Selection Sort"] },
    { value = "insertion", text = L["Insertion Sort"] },
    { value = "shell",     text = L["Shell Sort"] },
}

local SCOPE_VALUES = {
    { value = "bags",    text = L["Bags"] },
    { value = "bank",    text = L["Bank"] },
    { value = "reagent", text = L["Reagent bag"] },
    { value = "warbank", text = L["Warbank"] },
    { value = "all",     text = L["All"] },
}

local SORT_KEY_VALUES = {
    { value = "type",     text = L["Item type"] },
    { value = "quality",  text = L["Item quality"] },
    { value = "ilvl",     text = L["Item level"] },
    { value = "name",     text = L["Alphabetical"] },
    { value = "quantity", text = L["Quantity"] },
}

local JUNK_POSITION_VALUES = {
    { value = "end",       text = L["End"] },
    { value = "beginning", text = L["Beginning"] },
}

-------------------------------------------------------------------------------
-- Section builders
-------------------------------------------------------------------------------

-- Builds the "Sort Options" section: enable, minimap, sort toggles, algorithm,
-- scope, and a Sort Now button.
-- @param parent The parent frame to anchor widgets to.
-- @param yOffset The starting vertical offset within parent.
-- @return number The updated vertical offset after placing all widgets.
local function CreateSortOptionsSection(parent, yOffset)
    local db = dsns.Addon.db

    local header = W.CreateHeader(parent, L["Sort Options"])
    LC.AnchorWidget(header, parent, yOffset)
    yOffset = yOffset - header:GetHeight() - LC.SPACING_AFTER_HEADER

    local enableToggle = W.CreateToggle(parent, {
        label = L["Enable addon"],
        tooltip = L["Enable or disable the addon"],
        get = function() return db.profile.enabled end,
        set = function(value)
            db.profile.enabled = value
            if value then
                dsns.Addon:Enable()
            else
                dsns.Addon:Disable()
            end
        end,
    })
    LC.AnchorWidget(enableToggle, parent, yOffset)
    yOffset = yOffset - enableToggle:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local minimapToggle = W.CreateToggle(parent, {
        label = L["Show minimap button"],
        tooltip = L["Toggle the minimap button"],
        get = function() return not db.profile.minimap.hide end,
        set = function()
            if dsns.MinimapIcon.Toggle then
                dsns.MinimapIcon.Toggle()
            end
        end,
    })
    LC.AnchorWidget(minimapToggle, parent, yOffset)
    yOffset = yOffset - minimapToggle:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local stackToggle = W.CreateToggle(parent, {
        label = L["Stack before sort"],
        tooltip = L["Consolidate partial stacks before sorting"],
        get = function() return db.profile.sort.stackBeforeSort end,
        set = function(value) db.profile.sort.stackBeforeSort = value end,
    })
    LC.AnchorWidget(stackToggle, parent, yOffset)
    yOffset = yOffset - stackToggle:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local deferToggle = W.CreateToggle(parent, {
        label = L["Defer in combat"],
        tooltip = L["Queue sort requests during combat and run them when combat ends"],
        get = function() return db.profile.sort.deferInCombat end,
        set = function(value) db.profile.sort.deferInCombat = value end,
    })
    LC.AnchorWidget(deferToggle, parent, yOffset)
    yOffset = yOffset - deferToggle:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local respectToggle = W.CreateToggle(parent, {
        label = L["Respect disable flag"],
        tooltip = L["Skip bags marked as non-sortable"],
        get = function() return db.profile.sort.respectDisableFlag end,
        set = function(value) db.profile.sort.respectDisableFlag = value end,
    })
    LC.AnchorWidget(respectToggle, parent, yOffset)
    yOffset = yOffset - respectToggle:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local algorithmDropdown = W.CreateDropdown(parent, {
        label = L["Sort algorithm"],
        tooltip = L["Algorithm used to sort items"],
        values = ALGORITHM_VALUES,
        get = function() return db.profile.sort.algorithm end,
        set = function(value) db.profile.sort.algorithm = value end,
    })
    LC.AnchorWidget(algorithmDropdown, parent, yOffset)
    yOffset = yOffset - algorithmDropdown:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local scopeDropdown = W.CreateDropdown(parent, {
        label = L["Sort scope"],
        tooltip = L["Which containers to sort"],
        values = SCOPE_VALUES,
        get = function() return db.profile.sort.scope end,
        set = function(value) db.profile.sort.scope = value end,
    })
    LC.AnchorWidget(scopeDropdown, parent, yOffset)
    yOffset = yOffset - scopeDropdown:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local sortButton = W.CreateButton(parent, {
        text = L["Sort now"],
        tooltip = L["Sort current scope"],
        onClick = function()
            if dsns.Sorter.StartSort then
                dsns.Sorter.StartSort(db.profile.sort.scope)
            end
        end,
    })
    LC.AnchorWidget(sortButton, parent, yOffset)
    yOffset = yOffset - sortButton:GetHeight()

    return yOffset
end

-- Builds the "Sort Keys" section: primary/secondary/tertiary key dropdowns
-- and junk position dropdown.
-- @param parent The parent frame to anchor widgets to.
-- @param yOffset The starting vertical offset within parent.
-- @return number The updated vertical offset after placing all widgets.
local function CreateSortKeysSection(parent, yOffset)
    local db = dsns.Addon.db

    yOffset = yOffset - LC.SPACING_BETWEEN_SECTIONS

    local header = W.CreateHeader(parent, L["Sort Keys"])
    LC.AnchorWidget(header, parent, yOffset)
    yOffset = yOffset - header:GetHeight() - LC.SPACING_AFTER_HEADER

    local primaryDropdown = W.CreateDropdown(parent, {
        label = L["Primary sort key"],
        tooltip = L["First criterion used when comparing items"],
        values = SORT_KEY_VALUES,
        get = function() return db.profile.sortKey.primary end,
        set = function(value) db.profile.sortKey.primary = value end,
    })
    LC.AnchorWidget(primaryDropdown, parent, yOffset)
    yOffset = yOffset - primaryDropdown:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local secondaryDropdown = W.CreateDropdown(parent, {
        label = L["Secondary sort key"],
        tooltip = L["Second criterion used when the primary key is equal"],
        values = SORT_KEY_VALUES,
        get = function() return db.profile.sortKey.secondary end,
        set = function(value) db.profile.sortKey.secondary = value end,
    })
    LC.AnchorWidget(secondaryDropdown, parent, yOffset)
    yOffset = yOffset - secondaryDropdown:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local tertiaryDropdown = W.CreateDropdown(parent, {
        label = L["Tertiary sort key"],
        tooltip = L["Third criterion used when the first two keys are equal"],
        values = SORT_KEY_VALUES,
        get = function() return db.profile.sortKey.tertiary end,
        set = function(value) db.profile.sortKey.tertiary = value end,
    })
    LC.AnchorWidget(tertiaryDropdown, parent, yOffset)
    yOffset = yOffset - tertiaryDropdown:GetHeight() - LC.SPACING_BETWEEN_WIDGETS

    local junkDropdown = W.CreateDropdown(parent, {
        label = L["Junk position"],
        tooltip = L["Where to place junk-quality items in the sort order"],
        values = JUNK_POSITION_VALUES,
        get = function() return db.profile.sortKey.junkPosition end,
        set = function(value) db.profile.sortKey.junkPosition = value end,
    })
    LC.AnchorWidget(junkDropdown, parent, yOffset)
    yOffset = yOffset - junkDropdown:GetHeight()

    return yOffset
end

-------------------------------------------------------------------------------
-- Build the General tab content
-------------------------------------------------------------------------------

local function CreateContent(parent)
    dsns = ns.dsns
    local yOffset = LC.PADDING_TOP

    yOffset = CreateSortOptionsSection(parent, yOffset)
    yOffset = CreateSortKeysSection(parent, yOffset)

    parent:SetHeight(math_abs(yOffset) + LC.PADDING_BOTTOM)
end

-------------------------------------------------------------------------------
-- Register tab
-------------------------------------------------------------------------------

ns.Tabs[#ns.Tabs + 1] = {
    id = "general",
    label = L["General"],
    order = 1,
    createFunc = CreateContent,
}
