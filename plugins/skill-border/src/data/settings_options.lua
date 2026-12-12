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

---@class ChoiceRow
---@field kind "choice"
---@field label string
---@field setting string the setting the row saves
---@field choices Choice[]

---@class Switch
---@field label string
---@field entry string|nil the entry it saves, nil for a setting with one value

---@class SwitchRow
---@field kind "switches"
---@field setting string the switch setting the row saves
---@field switches Switch[] shown as checkboxes on one row

---@alias SettingsRow TextRow|ColourRow|ChoiceRow|SwitchRow

---@class SectionUse
---@field setting string the setting that puts the section in use
---@field value any the value that does

---@class SettingsSection
---@field heading string|nil a title over the rows, nil for none
---@field usedWhen SectionUse|nil puts the section first among the headed ones, marked in use, when the setting has the value
---@field rows SettingsRow[]

---@class SettingsTab
---@field label string
---@field sections SettingsSection[]

local SettingsOptions = {}

SettingsOptions.IN_USE_LABEL = "%s (In use)"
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
    ["150"] = "150 (Invention)",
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
---@return ChoiceRow
local function choiceRow(label, setting, choices)
    return { kind = "choice", label = label, setting = setting, choices = choices }
end

---@type Switch[]
local milestoneSwitches = {}
---@type SettingsRow[]
local milestoneRows = { textRow("Used by Original and Glow.") }
---@type SettingsRow[]
local ombreRows = {}
---@type SettingsRow[]
local cycleRows = {}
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
    table.insert(milestoneRows, colourRow(label, milestone, { "milestoneColours" }))
    table.insert(ombreRows, colourRow(label, milestone, { "ombreStartColours", "ombreEndColours" }))
    table.insert(cycleRows, colourRow(label, milestone, { "cycleColoursA", "cycleColoursB" }))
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
    { category = "elite", label = "Elite (Invention)" },
}

---@type SettingsRow[]
local categoryRows = {}
for _, entry in ipairs(CATEGORY_LABELS) do
    table.insert(categoryRows, colourRow(entry.label, entry.category, { "categoryColours" }))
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
                rows = {
                    choiceRow("Style", "style", styleChoices),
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
                heading = "Show borders at",
                rows = {
                    {
                        kind = "switches",
                        setting = "milestonesShown",
                        switches = milestoneSwitches,
                    },
                },
            },
        },
    },
    {
        label = "Colours",
        sections = {
            { heading = "Milestone colours", rows = milestoneRows },
            {
                heading = "Ombre colours",
                usedWhen = { setting = "style", value = "ombre" },
                rows = ombreRows,
            },
            {
                heading = "Category colours",
                usedWhen = { setting = "style", value = "category" },
                rows = categoryRows,
            },
        },
    },
    {
        label = "Effects",
        sections = {
            {
                rows = {
                    choiceRow("Effect", "effect", {
                        { label = "Style default", value = "styleDefault" },
                        { label = "Colour cycle", value = "colourCycle" },
                    }),
                    choiceRow("Animation", "animation", {
                        { label = "Off", value = "off" },
                        { label = "200m only", value = "milestone200m" },
                        { label = "Every milestone", value = "everyMilestone" },
                    }),
                    textRow("Animation picks which milestones move. Effect picks how they move."),
                },
            },
            {
                heading = "Cycle colours",
                usedWhen = { setting = "effect", value = "colourCycle" },
                rows = cycleRows,
            },
        },
    },
    { label = "Cards", sections = { { rows = cardRows } } },
}

return SettingsOptions
