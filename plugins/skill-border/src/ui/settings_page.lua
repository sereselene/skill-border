--[[
The settings page beside Skill Border in the Plugin Hub: each milestone's switch and colours, the card backgrounds and the border's choices.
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
local CHOICE_WIDTH = 180
local CARD_WIDTH = 140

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

---@param settings Settings
---@param setting string the colour setting the control saves
---@param entry string the milestone or category it saves
---@param palette Palette the named colours it offers
local function addColourControl(settings, setting, entry, palette)
    local colours = settings[setting]
    local dropdown, picker
    local selecting = false

    local function showSavedEntry()
        selecting = true
        Safe.Call(selectEntry, dropdown, colourIdFor(palette, colours[entry]))
        selecting = false
    end

    dropdown = view:AddComboBox({
        inline = true,
        width = COLOUR_WIDTH,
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
    picker = view:AddColourPicker({
        inline = true,
        value = Colour.Opaque(colours[entry]),
        onChange = guarded(function(_, colour)
            change(settings, setting, Colour.FromPacked(colour), entry)
            showSavedEntry()
        end),
    })
end

---@param settings Settings
---@param setting string the setting the dropdown saves
---@param choices Choice[]
---@param entry string|nil the entry it saves, nil for a setting with one value
---@param width integer
local function addChoiceControl(settings, setting, choices, entry, width)
    local entries, valueById = Choices.Sorted(choices)
    view:AddComboBox({
        inline = true,
        width = width,
        entries = entries,
        selectedID = Choices.IdFor(valueById, valueOf(settings, setting, entry)),
        onChange = guarded(function(_, id, _, eventType)
            if isSelection(eventType) then
                change(settings, setting, valueById[id], entry)
            end
        end),
    })
end

---@param settings Settings
---@param row ColourRow
local function addColourRow(settings, row)
    local switch, entry = row.switch, row.entry
    if switch == nil then
        view:AddText({ text = row.label, width = LABEL_WIDTH })
    else
        view:AddCheckboxButton({
            { text = row.label, value = entry, selected = valueOf(settings, switch, entry) },
        }, {
            width = LABEL_WIDTH,
            onChange = guarded(function(_, _, _, selected)
                change(settings, switch, selected, entry)
            end),
        })
    end
    if row.cardSpriteSetting ~= nil then
        local choices = CardSpriteIds.Known(assert(row.cardSpriteChoices))
        addChoiceControl(settings, row.cardSpriteSetting, choices, entry, CARD_WIDTH)
    end
    local palette = PALETTE_BY_CHOICES[row.colourChoices or SettingsOptions.COLOUR_CHOICES]
    for _, setting in ipairs(row.colourSettings) do
        addColourControl(settings, setting, assert(entry), palette)
    end
end

---@param settings Settings
---@param row ChoiceRow
local function addChoiceRow(settings, row)
    view:AddText({ text = row.label, width = LABEL_WIDTH })
    addChoiceControl(settings, row.setting, row.choices, nil, CHOICE_WIDTH)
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
