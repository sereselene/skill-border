--[[
What the settings page shows: its tabs, their sections and rows, the named colours and the choices.
]]

local CardStyles = require("src/data/card_styles")
local LevelIcons = require("src/data/level_icons")
local Skills = require("src/data/skills")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@class Choice
---@field label string
---@field value any saved when chosen
---@field description string|nil shown under the dropdown, on a setting that shows them
---@field colours integer|nil the highest colour it uses, where colours depend on the choice

---@class TextRow
---@field kind "text"
---@field label string

---@class ColourRow
---@field kind "colour"
---@field label string
---@field entry string a milestone or a category
---@field colourSettings string[] left to right
---@field enabledWhen table<string, SettingCondition[]> by colour setting, enabled when any holds, other settings always

---@class ChoiceRow
---@field kind "choice"|"radio" radio buttons sit on one line in data order
---@field label string
---@field setting string
---@field choices Choice[] the dropdown shows the chosen one's description when any has one

---@class Switch
---@field label string
---@field entry string|nil nil for a setting with one value

---@class SwitchRow
---@field kind "switches"
---@field setting string
---@field switches Switch[]

---@alias SettingsRow TextRow|ColourRow|ChoiceRow|SwitchRow

---@class SettingCondition
---@field setting string
---@field value any

---@class SettingsSection
---@field heading string|nil
---@field shownWhen SettingCondition|nil built only while it holds, nil for always
---@field rows SettingsRow[]

---@class SettingsTab
---@field label string
---@field sections SettingsSection[]

local SettingsOptions = {}

SettingsOptions.CUSTOM_COLOUR = "custom"

---@type Choice[] 0xRRGGBB, then Custom
SettingsOptions.COLOUR_CHOICES = {
    { label = "Silver", value = 0xa7b0ba },
    { label = "Copper", value = 0xc27a3f },
    { label = "Gold", value = 0xd4a93c },
    { label = "Violet", value = 0x9b6bd6 },
    { label = "Blue", value = 0x3c8de0 },
    { label = "White", value = 0xffffff },
    { label = "Red", value = 0xe04848 },
    { label = "Green", value = 0x5cc25c },
    { label = "Pink", value = 0xff8fc8 },
    { label = "Teal", value = 0x3cc8c0 },
    { label = "Purple", value = 0x8a4fe0 },
    { label = "Custom", value = SettingsOptions.CUSTOM_COLOUR },
}

local function textRow(label)
    return { kind = "text", label = label }
end

local function choiceRow(label, setting, choices)
    return { kind = "choice", label = label, setting = setting, choices = choices }
end

local styleChoices = {}
for id, style in pairs(Styles.BY_ID) do
    table.insert(styleChoices, {
        label = style.name,
        value = id,
        description = style.description,
        colours = style.colours,
    })
end

local BORDER_CHOICES = { style = styleChoices, animation = Styles.ANIMATIONS }
local CARD_CHOICES = { cardStyle = CardStyles.CHOICES }

---@param colour integer 1 to 3
---@param choicesBySetting table<string, Choice[]>
---@return SettingCondition[] each choice using that colour or a higher one
local function usingColour(colour, choicesBySetting)
    local conditions = {}
    for setting, choices in pairs(choicesBySetting) do
        for _, choice in ipairs(choices) do
            if (choice.colours or 0) >= colour then
                table.insert(conditions, { setting = setting, value = choice.value })
            end
        end
    end
    return conditions
end

local COLOURS_ENABLED_WHEN = {
    milestoneColours2 = usingColour(2, BORDER_CHOICES),
    milestoneColours3 = usingColour(3, BORDER_CHOICES),
    categoryColours2 = usingColour(2, BORDER_CHOICES),
    categoryColours3 = usingColour(3, BORDER_CHOICES),
    cardColours = usingColour(1, CARD_CHOICES),
    cardColours2 = usingColour(2, CARD_CHOICES),
    categoryCardColours = usingColour(1, CARD_CHOICES),
    categoryCardColours2 = usingColour(2, CARD_CHOICES),
}

local milestoneSwitches = {}
for _, row in ipairs(XpTable.MILESTONES) do
    table.insert(milestoneSwitches, { label = row.label, entry = row.milestone })
end

local function colourRow(label, entry, colourSettings)
    return {
        kind = "colour",
        label = label,
        entry = entry,
        colourSettings = colourSettings,
        enabledWhen = COLOURS_ENABLED_WHEN,
    }
end

---@return SettingsSection milestones shown when colouring by milestone
---@return SettingsSection categories shown when colouring by category
local function colourSections(milestoneSettings, categorySettings)
    local milestoneRows, categoryRows = {}, {}
    for _, row in ipairs(XpTable.MILESTONES) do
        table.insert(milestoneRows, colourRow(row.label, row.milestone, milestoneSettings))
    end
    for _, row in ipairs(Skills.CATEGORIES) do
        table.insert(categoryRows, colourRow(row.label, row.category, categorySettings))
    end
    return { shownWhen = { setting = "colourBy", value = "milestone" }, rows = milestoneRows }, {
        shownWhen = { setting = "colourBy", value = "category" },
        rows = categoryRows,
    }
end

local iconChoices = { { label = "None", value = LevelIcons.NONE } }
for _, icon in ipairs(LevelIcons.ICONS) do
    table.insert(iconChoices, { label = icon.label, value = icon.id })
end

---@type SettingsTab[] in order
SettingsOptions.TABS = {
    {
        label = "Borders",
        sections = {
            {
                heading = "Show borders at",
                rows = {
                    {
                        kind = "switches",
                        setting = "milestonesShown",
                        switches = milestoneSwitches,
                    },
                },
            },
            {
                heading = "Border size",
                rows = {
                    choiceRow("Thickness", "borderThickness", {
                        { label = "1 pixel", value = 1 },
                        { label = "2 pixels", value = 2 },
                        { label = "3 pixels", value = 3 },
                    }),
                    choiceRow("Inset", "borderInset", {
                        { label = "0 pixels, on the edge", value = 0 },
                        { label = "1 pixel in", value = 1 },
                        { label = "2 pixels in", value = 2 },
                    }),
                },
            },
            {
                heading = "Icons",
                rows = {
                    choiceRow("Max level", "maxLevelIcon", iconChoices),
                    choiceRow("200m XP", "maxXpIcon", iconChoices),
                    textRow("Max level is 120, or 150 for Invention. 200m XP replaces it."),
                },
            },
        },
    },
    {
        label = "Style",
        sections = {
            {
                rows = {
                    choiceRow("Style", "style", styleChoices),
                    choiceRow("Animation", "animation", Styles.ANIMATIONS),
                },
            },
            {
                heading = "Animate at",
                rows = {
                    {
                        kind = "switches",
                        setting = "milestonesAnimated",
                        switches = milestoneSwitches,
                    },
                },
            },
            {
                heading = "Colours",
                rows = {
                    {
                        kind = "radio",
                        label = "Colour by",
                        setting = "colourBy",
                        choices = Styles.COLOUR_BY,
                    },
                },
            },
            colourSections(
                { "milestoneColours", "milestoneColours2", "milestoneColours3" },
                { "categoryColours", "categoryColours2", "categoryColours3" }
            ),
        },
    },
    {
        label = "Cards",
        sections = {
            {
                rows = {
                    choiceRow("Card style", "cardStyle", CardStyles.CHOICES),
                    choiceRow("Card animation", "cardAnimation", CardStyles.ANIMATIONS),
                    textRow("A boosted or drained skill always shows the game's own card."),
                },
            },
            colourSections(
                { "cardColours", "cardColours2" },
                { "categoryCardColours", "categoryCardColours2" }
            ),
        },
    },
}

return SettingsOptions
