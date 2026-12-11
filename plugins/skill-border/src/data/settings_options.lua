--[[
What the settings page shows: its text, its colour and card rows, the named colours and the border's choices.
]]

local CardLooks = require("src/data/card_looks")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@class Choice
---@field label string what the player sees
---@field value any what the choice saves

---@class ColourRow
---@field label string
---@field entry string|nil the entry its settings save, a milestone or a category, nil for a setting with one value
---@field switch string|nil the switch setting shown as the row's checkbox, nil for a plain label
---@field cardSpriteSetting string|nil the card sprite setting shown as a dropdown before the colours, nil for none
---@field cardSpriteChoices Choice[]|nil that dropdown's choices, before dropping any the client doesn't know
---@field colourSettings string[] the colour settings it shows, left to right
---@field colourChoices Choice[]|nil the named colours its colour controls offer, nil for the usual ones

---@class ColourSection
---@field heading string
---@field rows ColourRow[]

---@class ChoiceRow
---@field label string
---@field setting string the setting the row saves
---@field choices Choice[]

local SettingsOptions = {}

SettingsOptions.INTRO = "Changes save straight away."
SettingsOptions.BORDER_HEADING = "Border"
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

---@type table<MilestoneId, string>
local MILESTONE_LABELS = {
    ["99"] = "Level 99",
    ["110"] = "Level 110",
    ["120"] = "Level 120",
    ["150"] = "Level 150 (Invention)",
    ["200m"] = "200m XP",
}

---@type ColourRow[]
local milestoneRows = {}
---@type ColourRow[]
local ombreRows = {}
---@type ColourRow[]
local cardRows =
    { { label = "Show card backgrounds", switch = "cardBackgrounds", colourSettings = {} } }
for _, row in ipairs(XpTable.MILESTONES) do
    local milestone = row.milestone
    local label = MILESTONE_LABELS[milestone]
    table.insert(milestoneRows, {
        label = label,
        entry = milestone,
        colourSettings = { "milestoneColours" },
        switch = "milestonesShown",
    })
    table.insert(ombreRows, {
        label = label,
        entry = milestone,
        colourSettings = { "ombreStartColours", "ombreEndColours" },
    })
    table.insert(cardRows, {
        label = label,
        entry = milestone,
        cardSpriteSetting = "cardSprites",
        cardSpriteChoices = CardLooks.SPRITE_CHOICES,
        colourSettings = { "cardTints" },
        colourChoices = SettingsOptions.TINT_CHOICES,
    })
end

local CATEGORY_LABELS = {
    { category = "combat", label = "Combat" },
    { category = "gathering", label = "Gathering" },
    { category = "artisan", label = "Artisan" },
    { category = "support", label = "Support" },
    { category = "elite", label = "Elite (Invention)" },
}

---@type ColourRow[]
local categoryRows = {}
for _, entry in ipairs(CATEGORY_LABELS) do
    table.insert(categoryRows, {
        label = entry.label,
        entry = entry.category,
        colourSettings = { "categoryColours" },
    })
end

---@type ColourSection[] the colour sections, in order, above the Border heading
SettingsOptions.COLOUR_SECTIONS = {
    { heading = "Milestones", rows = milestoneRows },
    { heading = "Ombre colours", rows = ombreRows },
    { heading = "Category colours", rows = categoryRows },
    { heading = "Card backgrounds", rows = cardRows },
}

---@type Choice[] every style, by the name players see
local styleChoices = {}
for id, style in pairs(Styles.BY_ID) do
    table.insert(styleChoices, { label = style.name, value = id })
end

---@type ChoiceRow[] the rows under the Border heading, in order
SettingsOptions.BORDER_ROWS = {
    { label = "Style", setting = "style", choices = styleChoices },
    {
        label = "Inset",
        setting = "borderInset",
        choices = {
            { label = "0 pixels, on the edge", value = 0 },
            { label = "1 pixel in", value = 1 },
            { label = "2 pixels in", value = 2 },
        },
    },
    {
        label = "Thickness",
        setting = "borderThickness",
        choices = {
            { label = "1 pixel", value = 1 },
            { label = "2 pixels", value = 2 },
            { label = "3 pixels", value = 3 },
        },
    },
    {
        label = "Animation",
        setting = "animation",
        choices = {
            { label = "Off", value = "off" },
            { label = "200m only", value = "milestone200m" },
            { label = "Every milestone", value = "everyMilestone" },
        },
    },
}

return SettingsOptions
