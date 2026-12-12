--[[
Every setting: the key it's saved under, the values it accepts and its starting value.
]]

local CardLooks = require("src/data/card_looks")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@alias SettingKind "choice"|"whole"|"colour"|"switch"

---@class SettingDefinition
---@field key string saved as skill_border_ and the key, plus _ and the entry for each entry
---@field kind SettingKind
---@field choices table<string, any>|nil the values a choice accepts, as keys
---@field minimum integer|nil the smallest whole number accepted
---@field maximum integer|nil the largest whole number accepted
---@field default any the starting value, or a table of one per entry, such as each milestone

local SettingDefinitions = {}

---@param value any
---@return table<MilestoneId, any> defaults the value for every milestone
local function forEveryMilestone(value)
    local defaults = {}
    for _, row in ipairs(XpTable.MILESTONES) do
        defaults[row.milestone] = value
    end
    return defaults
end

---@type table<MilestoneId, boolean> only 200m moves on a fresh install
local animatedByDefault = forEveryMilestone(false)
animatedByDefault["200m"] = true

---@type table<string, true> every card sprite choice, by value
local cardSpriteValues = {}
for _, choice in ipairs(CardLooks.SPRITE_CHOICES) do
    cardSpriteValues[choice.value] = true
end

---@type table<string, SettingDefinition> by the setting's name in the settings
SettingDefinitions.SETTINGS = {
    style = {
        key = "style",
        kind = "choice",
        choices = Styles.BY_ID,
        default = "solid",
    },
    milestoneColours = {
        key = "milestone_colour",
        kind = "colour",
        default = {
            ["99"] = 0xa7b0ba,
            ["110"] = 0xc27a3f,
            ["120"] = 0xd4a93c,
            ["150"] = 0x9b6bd6,
            ["200m"] = 0x3c8de0,
        },
    },
    milestoneColours2 = {
        key = "milestone_colour_2",
        kind = "colour",
        default = {
            ["99"] = 0xd3d8dd,
            ["110"] = 0xe1bd9f,
            ["120"] = 0xead49e,
            ["150"] = 0xcdb5eb,
            ["200m"] = 0x9ec6f0,
        },
    },
    milestoneColours3 = {
        key = "milestone_colour_3",
        kind = "colour",
        default = {
            ["99"] = 0x646a70,
            ["110"] = 0x744926,
            ["120"] = 0x7f6524,
            ["150"] = 0x5d4080,
            ["200m"] = 0x245586,
        },
    },
    categoryColours = {
        key = "category_colour",
        kind = "colour",
        default = {
            combat = 0xe04848,
            gathering = 0x5cc25c,
            artisan = 0xd4a93c,
            support = 0x3c8de0,
            elite = 0x9b6bd6,
        },
    },
    categoryColours2 = {
        key = "category_colour_2",
        kind = "colour",
        default = {
            combat = 0xf0a4a4,
            gathering = 0xaee1ae,
            artisan = 0xead49e,
            support = 0x9ec6f0,
            elite = 0xcdb5eb,
        },
    },
    categoryColours3 = {
        key = "category_colour_3",
        kind = "colour",
        default = {
            combat = 0x862b2b,
            gathering = 0x377437,
            artisan = 0x7f6524,
            support = 0x245586,
            elite = 0x5d4080,
        },
    },
    colourBy = {
        key = "colour_by",
        kind = "choice",
        choices = { milestone = true, category = true },
        default = "milestone",
    },
    milestonesShown = {
        key = "milestone_shown",
        kind = "switch",
        default = forEveryMilestone(true),
    },
    borderInset = {
        key = "border_inset",
        kind = "whole",
        minimum = 0,
        maximum = 2,
        default = 0,
    },
    borderThickness = {
        key = "border_thickness",
        kind = "whole",
        minimum = 1,
        maximum = 3,
        default = 1,
    },
    animation = {
        key = "animation",
        kind = "choice",
        choices = { default = true, colourPulse = true },
        default = "default",
    },
    milestonesAnimated = {
        key = "milestone_animated",
        kind = "switch",
        default = animatedByDefault,
    },
    cardBackgrounds = {
        key = "card_backgrounds",
        kind = "switch",
        default = false,
    },
    cardSprites = {
        key = "card_sprite",
        kind = "choice",
        choices = cardSpriteValues,
        default = forEveryMilestone(CardLooks.GAME_SPRITE),
    },
    cardTints = {
        key = "card_tint",
        kind = "colour",
        default = forEveryMilestone(CardLooks.NO_TINT),
    },
}

return SettingDefinitions
