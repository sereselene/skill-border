--[[
What the settings page shows: its tabs, their sections and rows, the named colours and the choices.
]]

local LevelIcons = require("src/data/level_icons")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@class Choice
---@field label string
---@field value any saved when chosen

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
---@field choices Choice[]
---@field descriptions table<any, string>|nil by value, shown under the dropdown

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

---@return TextRow
local function textRow(label)
    return { kind = "text", label = label }
end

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

local PULSE_ON = { setting = "animation", value = "colourPulse" }
local COMET_ON = { setting = "animation", value = "comet" }
local CHASE_ON = { setting = "animation", value = "chase" }
local TWIN_ON = { setting = "animation", value = "twin" }
local OMBRE_ON = { setting = "style", value = "ombre" }
local MASTERY_ON = { setting = "style", value = "mastery" }

local CARD_SOLID = { setting = "cardStyle", value = "solid" }
local CARD_OMBRE = { setting = "cardStyle", value = "ombre" }
local CARD_EDGE = { setting = "cardStyle", value = "edge" }

local COLOUR_2_WHEN = { OMBRE_ON, MASTERY_ON, PULSE_ON, COMET_ON, CHASE_ON, TWIN_ON }
local COLOUR_3_WHEN = { MASTERY_ON, PULSE_ON }
local CARD_COLOUR_WHEN = { CARD_SOLID, CARD_OMBRE, CARD_EDGE }
local CARD_COLOUR_2_WHEN = { CARD_OMBRE }
local COLOURS_ENABLED_WHEN = {
    milestoneColours2 = COLOUR_2_WHEN,
    milestoneColours3 = COLOUR_3_WHEN,
    categoryColours2 = COLOUR_2_WHEN,
    categoryColours3 = COLOUR_3_WHEN,
    cardColours = CARD_COLOUR_WHEN,
    cardColours2 = CARD_COLOUR_2_WHEN,
    categoryCardColours = CARD_COLOUR_WHEN,
    categoryCardColours2 = CARD_COLOUR_2_WHEN,
}

---@type Switch[]
local milestoneSwitches = {}
for _, row in ipairs(XpTable.MILESTONES) do
    table.insert(milestoneSwitches, { label = row.label, entry = row.milestone })
end

local CATEGORY_LABELS = {
    { category = "combat", label = "Combat" },
    { category = "gathering", label = "Gathering" },
    { category = "artisan", label = "Artisan" },
    { category = "support", label = "Support" },
    { category = "elite", label = "Elite" },
}

---@return ColourRow
local function colourRow(label, entry, colourSettings)
    return {
        kind = "colour",
        label = label,
        entry = entry,
        colourSettings = colourSettings,
        enabledWhen = COLOURS_ENABLED_WHEN,
    }
end

---@param milestoneSettings string[]
---@param categorySettings string[]
---@return SettingsSection milestones shown when colouring by milestone
---@return SettingsSection categories shown when colouring by category
local function colourSections(milestoneSettings, categorySettings)
    local milestoneRows, categoryRows = {}, {}
    for _, row in ipairs(XpTable.MILESTONES) do
        table.insert(milestoneRows, colourRow(row.label, row.milestone, milestoneSettings))
    end
    for _, row in ipairs(CATEGORY_LABELS) do
        table.insert(categoryRows, colourRow(row.label, row.category, categorySettings))
    end
    return { shownWhen = { setting = "colourBy", value = "milestone" }, rows = milestoneRows }, {
        shownWhen = { setting = "colourBy", value = "category" },
        rows = categoryRows,
    }
end

---@type Choice[]
local iconChoices = { { label = "None", value = LevelIcons.NONE } }
for _, icon in ipairs(LevelIcons.ICONS) do
    table.insert(iconChoices, { label = icon.label, value = icon.id })
end

---@type Choice[]
local styleChoices = {}
for id, style in pairs(Styles.BY_ID) do
    table.insert(styleChoices, { label = style.name, value = id })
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
                    choiceRow("Style", "style", styleChoices, {
                        solid = "One solid colour.",
                        glow = "A glow that gets stronger with each milestone.",
                        ombre = "A smooth blend of two colours.",
                        mastery = "Gains colour with each milestone, ending in a rainbow at 200m.",
                    }),
                    choiceRow("Animation", "animation", {
                        { label = "Default", value = "default" },
                        { label = "Colour pulse", value = PULSE_ON.value },
                        { label = "Comet", value = COMET_ON.value },
                        { label = "Chasing lights", value = CHASE_ON.value },
                        { label = "Twin comets", value = TWIN_ON.value },
                        { label = "Rainbow", value = "rainbow" },
                        { label = "Charge", value = "charge" },
                        { label = "Breathe", value = "breathe" },
                        { label = "Twinkle", value = "twinkle" },
                        { label = "Shimmer", value = "shimmer" },
                    }, {
                        default = "Each style moves its own way.",
                        colourPulse = "Fades through colours 1, 2 and 3.",
                        comet = "A bright light with a soft tail runs round the border in colour 2.",
                        chase = "Little lights chase each other round the border in colour 2.",
                        twin = "Two lights run round the border together in colour 2.",
                        rainbow = "The whole border fades through the colours of the rainbow.",
                        charge = "The border draws itself round in colour 1, holds, then fades and starts again.",
                        breathe = "A glow in colour 1 grows and shrinks inside the border.",
                        twinkle = "Little white glints sparkle along the border at random.",
                        shimmer = "A bright sheen sweeps across the border every few seconds.",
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
                    choiceRow("Card style", "cardStyle", {
                        { label = "Off", value = "off" },
                        { label = "Solid", value = CARD_SOLID.value },
                        { label = "Ombre", value = CARD_OMBRE.value },
                        { label = "Edge", value = CARD_EDGE.value },
                    }, {
                        off = "The game's own card.",
                        solid = "One flat colour.",
                        ombre = "A smooth blend of two colours.",
                        edge = "The game's card, glowing in from its edges.",
                    }),
                    choiceRow("Card animation", "cardAnimation", {
                        { label = "None", value = "none" },
                        { label = "Twinkle", value = "twinkle" },
                        { label = "Shimmer", value = "shimmer" },
                    }, {
                        none = "The card stays still.",
                        twinkle = "Little white glints sparkle across the card.",
                        shimmer = "A bright sheen sweeps across the card every few seconds.",
                    }),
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
