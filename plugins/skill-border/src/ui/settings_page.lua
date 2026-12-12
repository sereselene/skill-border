--[[
The settings page beside Skill Border in the Plugin Hub: tabs of switches, choices and colours, each section built on its own.
]]

local BorderLayer = require("src/ui/border_layer")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Choices = require("src/core/choices")
local Colour = require("src/core/colour")
local Safe = require("src/core/safe")
local SavedSettings = require("src/core/saved_settings")
local SettingsOptions = require("src/data/settings_options")
local Whole = require("src/core/whole")

local SettingsPage = {}

local LABEL_WIDTH = 100
local COLOUR_WIDTH = 110
local MOST_COLOURS_AT_FULL_WIDTH = 2
local NARROW_COLOUR_WIDTH = 90
local CHOICE_WIDTH = 180
local CARD_WIDTH = 140
local DESCRIPTION_COLOUR = Colour.Opaque(0xb8ae9c)

---@return integer|nil font nil, without an error, when the client doesn't have it
local function fontNamed(name)
    local found, font = pcall(function()
        return id.Font[name]
    end)
    return found and Whole.Between(font, 0, math.maxinteger) or nil
end

---@type integer|nil the first of 12, 11 and 13 point the client has, nil for PrettyUI's own font
local DESCRIPTION_FONT = fontNamed("MUSEO_SANS_12PT_REGULAR")
    or fontNamed("MUSEO_SANS_11PT_REGULAR")
    or fontNamed("MUSEO_SANS_13PT_REGULAR")

---@class Palette
---@field entries table[] alphabetical
---@field colourById any[]
---@field customId integer

---@return Palette
local function newPalette(choices)
    local entries, colourById = Choices.Sorted(choices)
    local customId = assert(Choices.IdFor(colourById, SettingsOptions.CUSTOM_COLOUR))
    return { entries = entries, colourById = colourById, customId = customId }
end

local PALETTE_BY_CHOICES = {
    [SettingsOptions.COLOUR_CHOICES] = newPalette(SettingsOptions.COLOUR_CHOICES),
    [SettingsOptions.TINT_CHOICES] = newPalette(SettingsOptions.TINT_CHOICES),
}

---@type any|nil a SimpleView
local view = nil

local shownTab = 1

---@class ConditionalControl
---@field control any a dropdown or colour picker
---@field enabledWhen SettingCondition[] enabled while any holds

---@type ConditionalControl[]
local conditionalControls = {}

---@type any|nil kept to build the page again
local openComponent = nil
---@type Settings|nil
local openSettings = nil
local rebuildDue = false

local REBUILDING_SETTINGS = {}
for _, tab in ipairs(SettingsOptions.TABS) do
    for _, section in ipairs(tab.sections) do
        if section.shownWhen ~= nil then
            REBUILDING_SETTINGS[section.shownWhen.setting] = true
        end
    end
end

local function guarded(handler)
    return function(...)
        Safe.Call(handler, ...)
    end
end

local function isSelection(eventType)
    return eventType ~= ui.SelectionChangeEvent.DESELECTED
end

---@param condition SettingCondition|nil
---@return boolean holds false for no condition
local function holds(settings, condition)
    return condition ~= nil and settings[condition.setting] == condition.value
end

local function anyHolds(settings, conditions)
    for _, condition in ipairs(conditions) do
        if holds(settings, condition) then
            return true
        end
    end
    return false
end

local function refreshEnabled(settings)
    for _, conditional in ipairs(conditionalControls) do
        local control = conditional.control
        Safe.Call(control.SetDisabled, control, not anyHolds(settings, conditional.enabledWhen))
    end
end

---@param enabledWhen SettingCondition[]|nil
---@param ... any controls
local function trackEnabled(enabledWhen, ...)
    if enabledWhen == nil then
        return
    end
    for _, control in ipairs({ ... }) do
        table.insert(conditionalControls, { control = control, enabledWhen = enabledWhen })
    end
end

local function change(settings, name, value, entry)
    if SavedSettings.Set(settings, name, value, entry) then
        BorderLayer.MarkChanged()
        refreshEnabled(settings)
        rebuildDue = rebuildDue or REBUILDING_SETTINGS[name] == true
    end
end

local function valueOf(settings, name, entry)
    local value = settings[name]
    if entry ~= nil then
        return value[entry]
    end
    return value
end

---@param palette Palette
---@return integer id the named colour's entry, or Custom's
local function colourIdFor(palette, rgb)
    return Choices.IdFor(palette.colourById, rgb) or palette.customId
end

---@param host any the page or a section
---@param width integer the dropdown's
---@return any dropdown
---@return any picker
local function addColourControl(host, settings, setting, entry, palette, width)
    local colours = settings[setting]
    local dropdown, picker
    local selecting = false

    local function showSavedEntry()
        selecting = true
        Safe.Call(dropdown.Select, dropdown, colourIdFor(palette, colours[entry]))
        selecting = false
    end

    dropdown = host:AddComboBox({
        inline = true,
        width = width,
        entries = palette.entries,
        selectedID = colourIdFor(palette, colours[entry]),
        onChange = guarded(function(_, id, _, eventType)
            if selecting or not isSelection(eventType) then
                return
            end
            local rgb = palette.colourById[id]
            if rgb == SettingsOptions.CUSTOM_COLOUR then
                showSavedEntry()
                picker:Open()
                return
            end
            change(settings, setting, rgb, entry)
            picker:SetValue(Colour.Opaque(rgb), false)
        end),
    })
    picker = host:AddColourPicker({
        inline = true,
        value = Colour.Opaque(colours[entry]),
        onChange = guarded(function(_, colour)
            change(settings, setting, Colour.FromPacked(colour), entry)
            showSavedEntry()
        end),
    })
    return dropdown, picker
end

---@param host any the page or a section
---@param entry string|nil nil for a setting with one value
---@param descriptions table<any, string>|nil by value
local function addChoiceControl(host, settings, setting, choices, entry, width, descriptions)
    local entries, valueById = Choices.Sorted(choices)
    local description
    host:AddComboBox({
        inline = true,
        width = width,
        entries = entries,
        selectedID = Choices.IdFor(valueById, valueOf(settings, setting, entry)),
        onChange = guarded(function(_, id, _, eventType)
            if isSelection(eventType) then
                change(settings, setting, valueById[id], entry)
            end
            if descriptions and description then
                description.content = descriptions[valueOf(settings, setting, entry)]
            end
        end),
    })
    if descriptions then
        description = host:AddText({
            text = descriptions[valueOf(settings, setting, entry)],
            font = DESCRIPTION_FONT,
            colour = DESCRIPTION_COLOUR,
        })
    end
end

---@param row TextRow
local function addTextRow(host, _settings, row)
    host:AddText(row.label)
end

---@param row ColourRow
local function addColourRow(host, settings, row)
    local entry = row.entry
    local colourWidth = COLOUR_WIDTH
    if #row.colourSettings > MOST_COLOURS_AT_FULL_WIDTH then
        colourWidth = NARROW_COLOUR_WIDTH
    end
    host:AddText({ text = row.label, width = LABEL_WIDTH })
    if row.cardSpriteSetting ~= nil then
        local choices = CardSpriteIds.Known(assert(row.cardSpriteChoices))
        addChoiceControl(host, settings, row.cardSpriteSetting, choices, entry, CARD_WIDTH)
    end
    local palette = PALETTE_BY_CHOICES[row.colourChoices or SettingsOptions.COLOUR_CHOICES]
    local enabledWhen = row.enabledWhen or {}
    for _, setting in ipairs(row.colourSettings) do
        trackEnabled(
            enabledWhen[setting],
            addColourControl(host, settings, setting, entry, palette, colourWidth)
        )
    end
end

---@param row ChoiceRow
local function addChoiceRow(host, settings, row)
    host:AddText({ text = row.label, width = LABEL_WIDTH })
    addChoiceControl(host, settings, row.setting, row.choices, nil, CHOICE_WIDTH, row.descriptions)
end

---@param row ChoiceRow
local function addRadioRow(host, settings, row)
    host:AddText({ text = row.label, width = LABEL_WIDTH })
    local choices = {}
    for index, choice in ipairs(row.choices) do
        choices[index] = { text = choice.label, value = choice.value }
    end
    host:AddRadioButton(choices, {
        inline = true,
        selectedValue = valueOf(settings, row.setting),
        onChange = guarded(function(_, value)
            change(settings, row.setting, value)
        end),
    })
end

---@param row SwitchRow
local function addSwitchRow(host, settings, row)
    local choices = {}
    for index, switch in ipairs(row.switches) do
        choices[index] = {
            text = switch.label,
            value = index,
            selected = valueOf(settings, row.setting, switch.entry),
        }
    end
    host:AddCheckboxButton(choices, {
        inline = true,
        onChange = guarded(function(_, _, index, selected)
            change(settings, row.setting, selected, row.switches[index].entry)
        end),
    })
end

---@type table<string, fun(host: any, settings: Settings, row: SettingsRow)>
local ROW_BUILDERS = {
    text = addTextRow,
    colour = addColourRow,
    choice = addChoiceRow,
    radio = addRadioRow,
    switches = addSwitchRow,
}

local function addSection(page, settings, section)
    if section.shownWhen ~= nil and not holds(settings, section.shownWhen) then
        return
    end
    if section.heading ~= nil then
        page:AddTitle(section.heading)
    end
    for _, row in ipairs(section.rows) do
        ROW_BUILDERS[row.kind](page, settings, row)
    end
end

local function build(component, settings)
    view = prettyui.SimpleView.new(component, {
        categoryID = "auto",
        width = component.width,
        height = component.height,
        scrollable = false,
    })
    local entries = {}
    for index, tab in ipairs(SettingsOptions.TABS) do
        entries[index] = { text = tab.label }
    end
    local tabs = view:AddTabs(entries, {
        height = component.height,
        scrollable = true,
        activeIndex = shownTab,
        onChange = guarded(function(_, index)
            shownTab = index
        end),
    })
    for index, tab in ipairs(SettingsOptions.TABS) do
        local page = tabs:GetPage(index)
        for _, section in ipairs(tab.sections) do
            Safe.CallNamed(tab.label, addSection, page, settings, section)
        end
    end
    refreshEnabled(settings)
end

---@param component any the settings layer from SettingsLayerReady
---@param settings Settings changed in place
function SettingsPage.Open(component, settings)
    SettingsPage.Close()
    openComponent, openSettings = component, settings
    Safe.Call(build, component, settings)
end

---Rebuilds the page when due, from Logic so no control is destroyed inside its own onChange.
function SettingsPage.Update()
    if rebuildDue then
        SettingsPage.Open(openComponent, assert(openSettings))
    end
end

function SettingsPage.Close()
    if view ~= nil then
        Safe.Call(view.Destroy, view)
    end
    view = nil
    conditionalControls = {}
    openComponent, openSettings = nil, nil
    rebuildDue = false
end

return SettingsPage
