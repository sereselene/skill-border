--[[
The settings page beside Skill Border in the Plugin Hub: each milestone's switch and colours, and the border's choices.
]]

local BorderLayer = require("src/ui/border_layer")
local Choices = require("src/core/choices")
local Colour = require("src/core/colour")
local Safe = require("src/core/safe")
local SavedSettings = require("src/core/saved_settings")
local SettingsOptions = require("src/data/settings_options")

local SettingsPage = {}

local LABEL_WIDTH = 170
local COLOUR_WIDTH = 110
local CHOICE_WIDTH = 180

local COLOUR_ENTRIES, COLOUR_BY_ID = Choices.Sorted(SettingsOptions.COLOUR_CHOICES)
local CUSTOM_ID = Choices.IdFor(COLOUR_BY_ID, SettingsOptions.CUSTOM_COLOUR)

---@type any|nil the mounted SimpleView
local view = nil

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
---@param name string
---@param value any
---@param entry string|nil
local function change(settings, name, value, entry)
    if SavedSettings.Set(settings, name, value, entry) then
        BorderLayer.MarkChanged()
    end
end

---@param rgb integer
---@return integer id the named colour's entry, or Custom's
local function colourIdFor(rgb)
    return Choices.IdFor(COLOUR_BY_ID, rgb) or CUSTOM_ID
end

---@param dropdown any
---@param id integer
local function selectEntry(dropdown, id)
    dropdown:Select(id)
end

---@param settings Settings
---@param setting string the colour setting the control saves
---@param milestone MilestoneId
local function addColourControl(settings, setting, milestone)
    local colours = settings[setting]
    local dropdown, picker
    local selecting = false

    local function showSavedEntry()
        selecting = true
        Safe.Call(selectEntry, dropdown, colourIdFor(colours[milestone]))
        selecting = false
    end

    dropdown = view:AddComboBox({
        inline = true,
        width = COLOUR_WIDTH,
        entries = COLOUR_ENTRIES,
        selectedID = colourIdFor(colours[milestone]),
        onChange = guarded(function(_, id, _, eventType)
            if selecting or not isSelection(eventType) then
                return
            end
            local rgb = COLOUR_BY_ID[id]
            if rgb == SettingsOptions.CUSTOM_COLOUR then
                showSavedEntry()
                picker:Open()
                return
            end
            change(settings, setting, rgb, milestone)
            picker:SetValue(Colour.Opaque(rgb), false)
        end),
    })
    picker = view:AddColourPicker({
        inline = true,
        value = Colour.Opaque(colours[milestone]),
        onChange = guarded(function(_, colour)
            change(settings, setting, Colour.FromPacked(colour), milestone)
            showSavedEntry()
        end),
    })
end

---@param settings Settings
---@param row ColourRow
local function addColourRow(settings, row)
    local switch, milestone = row.switch, row.milestone
    if switch == nil then
        view:AddText({ text = row.label, width = LABEL_WIDTH })
    else
        view:AddCheckboxButton({
            { text = row.label, value = milestone, selected = settings[switch][milestone] },
        }, {
            width = LABEL_WIDTH,
            onChange = guarded(function(_, _, _, selected)
                change(settings, switch, selected, milestone)
            end),
        })
    end
    for _, setting in ipairs(row.colourSettings) do
        addColourControl(settings, setting, milestone)
    end
end

---@param settings Settings
---@param row ChoiceRow
local function addChoiceRow(settings, row)
    local entries, valueById = Choices.Sorted(row.choices)
    view:AddText({ text = row.label, width = LABEL_WIDTH })
    view:AddComboBox({
        inline = true,
        width = CHOICE_WIDTH,
        entries = entries,
        selectedID = Choices.IdFor(valueById, settings[row.setting]),
        onChange = guarded(function(_, id, _, eventType)
            if isSelection(eventType) then
                change(settings, row.setting, valueById[id])
            end
        end),
    })
end

---@param component any
---@param settings Settings
local function build(component, settings)
    view = prettyui.SimpleView.new(component, {
        categoryID = "auto",
        width = component.width,
        height = component.height,
    })
    view:AddText(SettingsOptions.INTRO)
    for _, section in ipairs(SettingsOptions.COLOUR_SECTIONS) do
        view:AddTitle(section.heading)
        for _, row in ipairs(section.rows) do
            addColourRow(settings, row)
        end
    end
    view:AddTitle(SettingsOptions.BORDER_HEADING)
    for _, row in ipairs(SettingsOptions.BORDER_ROWS) do
        addChoiceRow(settings, row)
    end
end

local function destroy()
    view:Destroy()
end

---@param component any the settings layer from SettingsLayerReady
---@param settings Settings the app's settings, changed in place
function SettingsPage.Open(component, settings)
    SettingsPage.Close()
    Safe.Call(build, component, settings)
end

function SettingsPage.Close()
    if view ~= nil then
        Safe.Call(destroy)
    end
    view = nil
end

return SettingsPage
