--[[
Every setting: the key it's saved under, the values it accepts and its starting value.
]]

local LevelIcons = require("src/data/level_icons")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

---@alias SettingKind "choice"|"whole"|"colour"|"switch"

---@class SettingDefinition
---@field key string saved as skill_border_<key>, plus _<entry> per entry
---@field kind SettingKind
---@field choices table<string, any>|nil accepted values, as keys
---@field minimum integer|nil
---@field maximum integer|nil
---@field default any or a table with one per entry, such as each milestone

local SettingDefinitions = {}

---@return table<MilestoneId, any>
local function forEveryMilestone(value)
    local defaults = {}
    for _, row in ipairs(XpTable.MILESTONES) do
        defaults[row.milestone] = value
    end
    return defaults
end

local animatedByDefault = forEveryMilestone(false)
animatedByDefault["200m"] = true

local iconChoices = { [LevelIcons.NONE] = true }
for _, icon in ipairs(LevelIcons.ICONS) do
    iconChoices[icon.id] = true
end

---@type table<string, SettingDefinition> by name in Settings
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
    maxLevelIcon = {
        key = "max_level_icon",
        kind = "choice",
        choices = iconChoices,
        default = LevelIcons.NONE,
    },
    maxXpIcon = {
        key = "max_xp_icon",
        kind = "choice",
        choices = iconChoices,
        default = LevelIcons.NONE,
    },
    animation = {
        key = "animation",
        kind = "choice",
        choices = {
            default = true,
            colourPulse = true,
            rainbow = true,
            charge = true,
            breathe = true,
            twinkle = true,
            shimmer = true,
            comet = true,
            chase = true,
            twin = true,
        },
        default = "default",
    },
    milestonesAnimated = {
        key = "milestone_animated",
        kind = "switch",
        default = animatedByDefault,
    },
    cardStyle = {
        key = "card_style",
        kind = "choice",
        choices = { off = true, solid = true, ombre = true, edge = true },
        default = "off",
    },
    cardAnimation = {
        key = "card_animation",
        kind = "choice",
        choices = { none = true, twinkle = true, shimmer = true },
        default = "none",
    },
    cardColours = {
        key = "card_colour",
        kind = "colour",
        default = {
            ["99"] = 0x3b4148,
            ["110"] = 0x4a2b14,
            ["120"] = 0x4d3d12,
            ["150"] = 0x36234f,
            ["200m"] = 0x13345a,
        },
    },
    cardColours2 = {
        key = "card_colour_2",
        kind = "colour",
        default = {
            ["99"] = 0x6b737c,
            ["110"] = 0x8a5228,
            ["120"] = 0x8f7122,
            ["150"] = 0x6b4aa0,
            ["200m"] = 0x2a65a8,
        },
    },
    categoryCardColours = {
        key = "category_card_colour",
        kind = "colour",
        default = {
            combat = 0x511a1a,
            gathering = 0x214621,
            artisan = 0x4d3d12,
            support = 0x13345a,
            elite = 0x36234f,
        },
    },
    categoryCardColours2 = {
        key = "category_card_colour_2",
        kind = "colour",
        default = {
            combat = 0x943030,
            gathering = 0x3d803d,
            artisan = 0x8f7122,
            support = 0x2a65a8,
            elite = 0x6b4aa0,
        },
    },
}

return SettingDefinitions
