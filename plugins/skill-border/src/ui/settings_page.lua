--[[
The settings page beside Skill Border in the Plugin Hub: each milestone's switch and colour, and the border inset.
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
local HEX_WIDTH = 80
local HEX_LENGTH = 7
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

---@param settings Settings
---@param row MilestoneRow
local function addMilestoneRow(settings, row)
    local milestone = row.milestone
    local colours = settings.milestoneColours
    local dropdown, hexBox, sample

    local function showColour()
        hexBox:SetText(Colour.Hex(colours[milestone]), false)
        sample.rgba = Colour.Opaque(colours[milestone])
    end

    view:AddCheckboxButton({
        { text = row.label, value = milestone, selected = settings.milestonesShown[milestone] },
    }, {
        width = LABEL_WIDTH,
        onChange = guarded(function(_, _, _, selected)
            change(settings, "milestonesShown", selected, milestone)
        end),
    })
    dropdown = view:AddComboBox({
        inline = true,
        width = COLOUR_WIDTH,
        entries = COLOUR_ENTRIES,
        selectedID = colourIdFor(colours[milestone]),
        onChange = guarded(function(_, id, _, eventType)
            local rgb = COLOUR_BY_ID[id]
            if isSelection(eventType) and rgb ~= SettingsOptions.CUSTOM_COLOUR then
                change(settings, "milestoneColours", rgb, milestone)
                showColour()
            end
        end),
    })
    hexBox = view:AddTextField({
        inline = true,
        width = HEX_WIDTH,
        maxLength = HEX_LENGTH,
        text = Colour.Hex(colours[milestone]),
        onChange = guarded(function(_, reason, text)
            local results = ui.InputFieldActionResult
            if reason == results.SUBMIT or reason == results.SUBMIT_ON_FOCUS_LOSS then
                local rgb = Colour.FromHex(text)
                if rgb ~= nil then
                    change(settings, "milestoneColours", rgb, milestone)
                end
                dropdown:Select(colourIdFor(colours[milestone]))
            elseif reason ~= results.SUBMIT_ON_ESCAPE then
                return
            end
            showColour()
        end),
    })
    sample = view:AddText({
        inline = true,
        text = SettingsOptions.SAMPLE,
        colour = Colour.Opaque(colours[milestone]),
    })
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
    view:AddTitle(SettingsOptions.MILESTONES_HEADING)
    for _, row in ipairs(SettingsOptions.MILESTONE_ROWS) do
        addMilestoneRow(settings, row)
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
