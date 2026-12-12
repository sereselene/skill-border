--[[
The settings page beside Skill Border in the Plugin Hub: one row of tabs of switches, choices and colours, each section built on its own.
]]

local BorderLayer = require("src/ui/border_layer")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Choices = require("src/core/choices")
local Colour = require("src/core/colour")
local Safe = require("src/core/safe")
local SavedSettings = require("src/core/saved_settings")
local SettingsOptions = require("src/data/settings_options")

local SettingsPage = {}

local LABEL_WIDTH = 170
local COLOUR_WIDTH = 110
local MOST_COLOURS_AT_FULL_WIDTH = 2
local NARROW_LABEL_WIDTH = 100
local NARROW_COLOUR_WIDTH = 90
local CHOICE_WIDTH = 180
local CARD_WIDTH = 140
local DESCRIPTION_COLOUR = Colour.Opaque(0xb8ae9c)

---@param name string
---@return integer|nil font nil when the client doesn't have it, quietly, since a missing size isn't an error
local function fontNamed(name)
    local found, font = pcall(function()
        return id.Font[name]
    end)
    return found and type(font) == "number" and font >= 0 and font or nil
end

---@type integer|nil the smallest of the usual Museo Sans sizes the client has, nil for PrettyUI's own font
local DESCRIPTION_FONT = fontNamed("MUSEO_SANS_12PT_REGULAR")
    or fontNamed("MUSEO_SANS_11PT_REGULAR")
    or fontNamed("MUSEO_SANS_13PT_REGULAR")

---@class Palette
---@field entries table[] the dropdown's entries, alphabetical
---@field colourById any[] what each entry id stands for
---@field customId integer Custom's entry

---@param choices Choice[]
---@return Palette
local function newPalette(choices)
    local entries, colourById = Choices.Sorted(choices)
    local customId = assert(Choices.IdFor(colourById, SettingsOptions.CUSTOM_COLOUR))
    return { entries = entries, colourById = colourById, customId = customId }
end

---@type table<Choice[], Palette> by the named colours it offers
local PALETTE_BY_CHOICES = {
    [SettingsOptions.COLOUR_CHOICES] = newPalette(SettingsOptions.COLOUR_CHOICES),
    [SettingsOptions.TINT_CHOICES] = newPalette(SettingsOptions.TINT_CHOICES),
}

---@type any|nil the mounted SimpleView
local view = nil

---@type integer the tab shown when the page opens, kept while the plugin is loaded
local shownTab = 1

---@class ConditionalControl
---@field control any a dropdown or colour picker
---@field enabledWhen SettingCondition[] enabled while any one holds

---@type ConditionalControl[] the mounted controls enabled only while one of their conditions holds
local conditionalControls = {}

---@type any|nil the settings layer the page is open in, kept to build it again
local openComponent = nil
---@type Settings|nil
local openSettings = nil
---@type boolean a saved change shows or hides a section, so the next Update builds the page again
local rebuildDue = false

---@type table<string, true> each setting a section's shownWhen names
local REBUILDING_SETTINGS = {}
for _, tab in ipairs(SettingsOptions.TABS) do
    for _, section in ipairs(tab.sections) do
        if section.shownWhen ~= nil then
            REBUILDING_SETTINGS[section.shownWhen.setting] = true
        end
    end
end

---@param handler function
---@return function guarded the handler, run through Safe.Call
local function guarded(handler)
    return function(...)
        Safe.Call(handler, ...)
    end
end

---@param eventType any a dropdown's selection event
---@return boolean selected false only for a deselection
local function isSelection(eventType)
    return eventType ~= ui.SelectionChangeEvent.DESELECTED
end

---@param settings Settings
---@param condition SettingCondition|nil
---@return boolean holds false for no condition
local function holds(settings, condition)
    return condition ~= nil and settings[condition.setting] == condition.value
end

---@param settings Settings
---@param conditions SettingCondition[]
---@return boolean holds whether any one does
local function anyHolds(settings, conditions)
    for _, condition in ipairs(conditions) do
        if holds(settings, condition) then
            return true
        end
    end
    return false
end

---@param control any
---@param disabled boolean
local function setDisabled(control, disabled)
    control:SetDisabled(disabled)
end

---@param settings Settings
local function refreshEnabled(settings)
    for _, conditional in ipairs(conditionalControls) do
        Safe.Call(setDisabled, conditional.control, not anyHolds(settings, conditional.enabledWhen))
    end
end

---@param enabledWhen SettingCondition[]|nil
---@param ... any the controls it applies to
local function trackEnabled(enabledWhen, ...)
    if enabledWhen == nil then
        return
    end
    for _, control in ipairs({ ... }) do
        table.insert(conditionalControls, { control = control, enabledWhen = enabledWhen })
    end
end

---@param settings Settings
---@param name string
---@param value any
---@param entry string|nil
local function change(settings, name, value, entry)
    if SavedSettings.Set(settings, name, value, entry) then
        BorderLayer.MarkChanged()
        refreshEnabled(settings)
        rebuildDue = rebuildDue or REBUILDING_SETTINGS[name] == true
    end
end

---@param settings Settings
---@param name string
---@param entry string|nil
---@return any value the setting's value, or its entry's
local function valueOf(settings, name, entry)
    local value = settings[name]
    if entry ~= nil then
        return value[entry]
    end
    return value
end

---@param palette Palette
---@param rgb integer
---@return integer id the named colour's entry, or Custom's
local function colourIdFor(palette, rgb)
    return Choices.IdFor(palette.colourById, rgb) or palette.customId
end

---@param dropdown any
---@param id integer
local function selectEntry(dropdown, id)
    dropdown:Select(id)
end

---@param host any the page or section the control goes in
---@param settings Settings
---@param setting string the colour setting the control saves
---@param entry string the milestone or category it saves
---@param palette Palette the named colours it offers
---@param width integer the dropdown's
---@return any dropdown
---@return any picker
local function addColourControl(host, settings, setting, entry, palette, width)
    local colours = settings[setting]
    local dropdown, picker
    local selecting = false

    local function showSavedEntry()
        selecting = true
        Safe.Call(selectEntry, dropdown, colourIdFor(palette, colours[entry]))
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

---@param host any the page or section the control goes in
---@param settings Settings
---@param setting string the setting the dropdown saves
---@param choices Choice[]
---@param entry string|nil the entry it saves, nil for a setting with one value
---@param width integer
---@param descriptions table<any, string>|nil by value, a line under the dropdown kept to the saved choice, nil for none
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

---@param host any
---@param _settings Settings
---@param row TextRow
local function addTextRow(host, _settings, row)
    host:AddText(row.label)
end

---@param host any
---@param settings Settings
---@param row ColourRow
local function addColourRow(host, settings, row)
    local entry = row.entry
    local labelWidth, colourWidth = LABEL_WIDTH, COLOUR_WIDTH
    if #row.colourSettings > MOST_COLOURS_AT_FULL_WIDTH then
        labelWidth, colourWidth = NARROW_LABEL_WIDTH, NARROW_COLOUR_WIDTH
    end
    host:AddText({ text = row.label, width = labelWidth })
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

---@param host any
---@param settings Settings
---@param row ChoiceRow
local function addChoiceRow(host, settings, row)
    host:AddText({ text = row.label, width = LABEL_WIDTH })
    addChoiceControl(host, settings, row.setting, row.choices, nil, CHOICE_WIDTH, row.descriptions)
end

---@param host any
---@param settings Settings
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

---@param host any
---@param settings Settings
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

---@type table<string, fun(host: any, settings: Settings, row: SettingsRow)> by row kind
local ROW_BUILDERS = {
    text = addTextRow,
    colour = addColourRow,
    choice = addChoiceRow,
    radio = addRadioRow,
    switches = addSwitchRow,
}

---@param page any
---@param settings Settings
---@param section SettingsSection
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

---@param component any
---@param settings Settings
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

local function destroy()
    view:Destroy()
end

---@param component any the settings layer from SettingsLayerReady
---@param settings Settings the app's settings, changed in place
function SettingsPage.Open(component, settings)
    SettingsPage.Close()
    openComponent, openSettings = component, settings
    Safe.Call(build, component, settings)
end

---Builds the page again on the same tab when a rebuild is due, from the Logic tick so no control is destroyed inside its own onChange.
function SettingsPage.Update()
    if rebuildDue then
        SettingsPage.Open(openComponent, assert(openSettings))
    end
end

function SettingsPage.Close()
    if view ~= nil then
        Safe.Call(destroy)
    end
    view = nil
    conditionalControls = {}
    openComponent, openSettings = nil, nil
    rebuildDue = false
end

return SettingsPage
