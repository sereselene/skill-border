--[[
What the settings page shows: its tabs, their sections and rows, the named colours and the choices.
]]

local CardLooks = require("src/data/card_looks")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@class Choice
---@field label string what the player sees
---@field value any what the choice saves

---@class TextRow
---@field kind "text"
---@field label string

---@class ColourRow
---@field kind "colour"
---@field label string
---@field entry string the entry its settings save, a milestone or a category
---@field cardSpriteSetting string|nil the card sprite setting shown as a dropdown before the colours, nil for none
---@field cardSpriteChoices Choice[]|nil that dropdown's choices, before dropping any the client doesn't know
---@field colourSettings string[] the colour settings it shows, left to right
---@field colourChoices Choice[]|nil the named colours its colour controls offer, nil for the usual ones
---@field enabledWhen table<string, SettingCondition[]>|nil by colour setting, the conditions that enable its controls when any one holds, others always are enabled

---@class ChoiceRow
---@field kind "choice"|"radio" a dropdown, or radio buttons on one line in data order
---@field label string
---@field setting string the setting the row saves
---@field choices Choice[]
---@field descriptions table<any, string>|nil by value, a line under the dropdown describing the saved choice, nil for none

---@class Switch
---@field label string
---@field entry string|nil the entry it saves, nil for a setting with one value

---@class SwitchRow
---@field kind "switches"
---@field setting string the switch setting the row saves
---@field switches Switch[] shown as checkboxes on one row

---@alias SettingsRow TextRow|ColourRow|ChoiceRow|SwitchRow

---@class SettingCondition
---@field setting string
---@field value any the value the setting must have

---@class SettingsSection
---@field heading string|nil a title over the rows, nil for none
---@field shownWhen SettingCondition|nil builds the section only while it holds, nil for always
---@field rows SettingsRow[]

---@class SettingsTab
---@field label string
---@field sections SettingsSection[]

local SettingsOptions = {}

SettingsOptions.CUSTOM_COLOUR = "custom"

---@type Choice[] each named colour as 0xRRGGBB, then Custom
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

---@type Choice[] None, then the named colours, for a card's tint
SettingsOptions.TINT_CHOICES =
    { { label = "None", value = CardLooks.NO_TINT }, table.unpack(SettingsOptions.COLOUR_CHOICES) }

local LEVEL_LABEL = "Level %s"

---@type table<MilestoneId, string> each milestone's short label, a level's row label adding Level before it
local MILESTONE_LABELS = {
    ["99"] = "99",
    ["110"] = "110",
    ["120"] = "120",
    ["150"] = "150",
    ["200m"] = "200m XP",
}

---@param label string
---@return TextRow
local function textRow(label)
    return { kind = "text", label = label }
end

---@param label string
---@param entry string
---@param colourSettings string[]
---@return ColourRow
local function colourRow(label, entry, colourSettings)
    return { kind = "colour", label = label, entry = entry, colourSettings = colourSettings }
end

---@param label string
---@param setting string
---@param choices Choice[]
---@param descriptions table<any, string>|nil
---@return ChoiceRow
local function choiceRow(label, setting, choices, descriptions)
    return {
        kind = "choice",
        label = label,
        setting = setting,
        choices = choices,
        descriptions = descriptions,
    }
end

---@type SettingCondition
local PULSE_ON = { setting = "animation", value = "colourPulse" }
---@type SettingCondition
local OMBRE_ON = { setting = "style", value = "ombre" }
---@type SettingCondition
local MASTERY_ON = { setting = "style", value = "mastery" }

---@type table<string, SettingCondition[]>
local COLOURS_ENABLED_WHEN = {
    milestoneColours2 = { OMBRE_ON, MASTERY_ON, PULSE_ON },
    milestoneColours3 = { MASTERY_ON, PULSE_ON },
    categoryColours2 = { OMBRE_ON, MASTERY_ON, PULSE_ON },
    categoryColours3 = { MASTERY_ON, PULSE_ON },
}

---@type Switch[]
local milestoneSwitches = {}
---@type SettingsRow[]
local milestoneRows = {}
---@type SettingsRow[]
local cardRows = {
    {
        kind = "switches",
        setting = "cardBackgrounds",
        switches = { { label = "Show card backgrounds" } },
    },
    textRow("A boosted or drained skill always shows the game's own card."),
}
for _, row in ipairs(XpTable.MILESTONES) do
    local milestone = row.milestone
    local shortLabel = MILESTONE_LABELS[milestone]
    local label = tonumber(milestone) and string.format(LEVEL_LABEL, shortLabel) or shortLabel
    table.insert(milestoneSwitches, { label = shortLabel, entry = milestone })
    local milestoneRow = colourRow(
        shortLabel,
        milestone,
        { "milestoneColours", "milestoneColours2", "milestoneColours3" }
    )
    milestoneRow.enabledWhen = COLOURS_ENABLED_WHEN
    table.insert(milestoneRows, milestoneRow)
    local cardRow = colourRow(label, milestone, { "cardTints" })
    cardRow.cardSpriteSetting = "cardSprites"
    cardRow.cardSpriteChoices = CardLooks.SPRITE_CHOICES
    cardRow.colourChoices = SettingsOptions.TINT_CHOICES
    table.insert(cardRows, cardRow)
end

local CATEGORY_LABELS = {
    { category = "combat", label = "Combat" },
    { category = "gathering", label = "Gathering" },
    { category = "artisan", label = "Artisan" },
    { category = "support", label = "Support" },
    { category = "elite", label = "Elite" },
}

---@type SettingsRow[]
local categoryRows = {}
for _, entry in ipairs(CATEGORY_LABELS) do
    local categoryRow = colourRow(
        entry.label,
        entry.category,
        { "categoryColours", "categoryColours2", "categoryColours3" }
    )
    categoryRow.enabledWhen = COLOURS_ENABLED_WHEN
    table.insert(categoryRows, categoryRow)
end

---@type Choice[] every style, by the name players see
local styleChoices = {}
for id, style in pairs(Styles.BY_ID) do
    table.insert(styleChoices, { label = style.name, value = id })
end

---@type SettingsTab[] the page's tabs, in order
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
        },
    },
    {
        label = "Style",
        sections = {
            {
                rows = {
                    choiceRow("Style", "style", styleChoices, {
                        solid = "One solid colour.",
                        glow = "A glow that gets stronger with each milestone.",
                        ombre = "A smooth blend of two colours.",
                        mastery = "Gains colour with each milestone, ending in a rainbow at 200m.",
                    }),
                    choiceRow("Animation", "animation", {
                        { label = "Default", value = "default" },
                        { label = "Colour pulse", value = PULSE_ON.value },
                    }, {
                        default = "Each style moves its own way.",
                        colourPulse = "Fades through colours 1, 2 and 3.",
                    }),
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
                        choices = {
                            { label = "Milestone", value = "milestone" },
                            { label = "Skill category", value = "category" },
                        },
                    },
                },
            },
            { shownWhen = { setting = "colourBy", value = "milestone" }, rows = milestoneRows },
            { shownWhen = { setting = "colourBy", value = "category" }, rows = categoryRows },
        },
    },
    { label = "Cards", sections = { { rows = cardRows } } },
}

return SettingsOptions
