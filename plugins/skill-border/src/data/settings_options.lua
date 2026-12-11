--[[
What the settings page shows: its text, a row for each milestone, the named colours and the border's choices.
]]

local Styles = require("src/data/styles")

---@class Choice
---@field label string what the player sees
---@field value any what the choice saves

---@class MilestoneRow
---@field milestone MilestoneId
---@field label string

---@class ChoiceRow
---@field label string
---@field setting string the setting the row saves
---@field choices Choice[]

local SettingsOptions = {}

SettingsOptions.INTRO = "Changes save straight away."
SettingsOptions.MILESTONES_HEADING = "Milestones"
SettingsOptions.BORDER_HEADING = "Border"
SettingsOptions.SAMPLE = "Sample"
SettingsOptions.CUSTOM_COLOUR = "custom"

---@type MilestoneRow[]
SettingsOptions.MILESTONE_ROWS = {
    { milestone = "99", label = "Level 99" },
    { milestone = "110", label = "Level 110" },
    { milestone = "120", label = "Level 120" },
    { milestone = "150", label = "Level 150 (Invention)" },
    { milestone = "200m", label = "200m XP" },
}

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
}

return SettingsOptions
