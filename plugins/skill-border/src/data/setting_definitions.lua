--[[
Every setting: the key it's saved under, the values it accepts and its starting value.
]]

local CardStyles = require("src/data/card_styles")
local LevelIcons = require("src/data/level_icons")
local Skills = require("src/data/skills")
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

---@param ... any one value per category, in Skills.CATEGORIES order
---@return table<CategoryId, any>
local function byCategory(...)
    local values, byId = { ... }, {}
    for index, row in ipairs(Skills.CATEGORIES) do
        byId[row.category] = values[index]
    end
    return byId
end

---@param choices table[] each with its value under field
---@param field string|nil "value" when nil
---@return table<any, true> accepted
local function valuesOf(choices, field)
    local accepted = {}
    for _, choice in ipairs(choices) do
        accepted[choice[field or "value"]] = true
    end
    return accepted
end

local iconChoices = valuesOf(LevelIcons.ICONS, "id")
iconChoices[LevelIcons.NONE] = true

local function choice(key, choices, default)
    return { key = key, kind = "choice", choices = choices, default = default }
end

local function colour(key, default)
    return { key = key, kind = "colour", default = default }
end

local function switch(key, default)
    return { key = key, kind = "switch", default = default }
end

local function whole(key, minimum, maximum, default)
    return { key = key, kind = "whole", minimum = minimum, maximum = maximum, default = default }
end

---@type table<string, SettingDefinition> by name in Settings
SettingDefinitions.SETTINGS = {
    style = choice("style", Styles.BY_ID, "solid"),
    milestoneColours = colour(
        "milestone_colour",
        XpTable.ByMilestone(0xa7b0ba, 0xc27a3f, 0xd4a93c, 0x9b6bd6, 0x3c8de0)
    ),
    milestoneColours2 = colour(
        "milestone_colour_2",
        XpTable.ByMilestone(0xd3d8dd, 0xe1bd9f, 0xead49e, 0xcdb5eb, 0x9ec6f0)
    ),
    milestoneColours3 = colour(
        "milestone_colour_3",
        XpTable.ByMilestone(0x646a70, 0x744926, 0x7f6524, 0x5d4080, 0x245586)
    ),
    categoryColours = colour(
        "category_colour",
        byCategory(0xe04848, 0x5cc25c, 0xd4a93c, 0x3c8de0, 0x9b6bd6)
    ),
    categoryColours2 = colour(
        "category_colour_2",
        byCategory(0xf0a4a4, 0xaee1ae, 0xead49e, 0x9ec6f0, 0xcdb5eb)
    ),
    categoryColours3 = colour(
        "category_colour_3",
        byCategory(0x862b2b, 0x377437, 0x7f6524, 0x245586, 0x5d4080)
    ),
    colourBy = choice("colour_by", valuesOf(Styles.COLOUR_BY), "milestone"),
    milestonesShown = switch("milestone_shown", XpTable.EveryMilestone(true)),
    borderInset = whole("border_inset", 0, 2, 0),
    borderThickness = whole("border_thickness", 1, 3, 1),
    maxLevelIcon = choice("max_level_icon", iconChoices, LevelIcons.NONE),
    maxXpIcon = choice("max_xp_icon", iconChoices, LevelIcons.NONE),
    animation = choice("animation", valuesOf(Styles.ANIMATIONS), "default"),
    milestonesAnimated = switch(
        "milestone_animated",
        XpTable.EveryMilestone(false, { ["200m"] = true })
    ),
    cardStyle = choice("card_style", valuesOf(CardStyles.CHOICES), "off"),
    cardAnimation = choice("card_animation", valuesOf(CardStyles.ANIMATIONS), "none"),
    cardColours = colour(
        "card_colour",
        XpTable.ByMilestone(0x3b4148, 0x4a2b14, 0x4d3d12, 0x36234f, 0x13345a)
    ),
    cardColours2 = colour(
        "card_colour_2",
        XpTable.ByMilestone(0x6b737c, 0x8a5228, 0x8f7122, 0x6b4aa0, 0x2a65a8)
    ),
    categoryCardColours = colour(
        "category_card_colour",
        byCategory(0x511a1a, 0x214621, 0x4d3d12, 0x13345a, 0x36234f)
    ),
    categoryCardColours2 = colour(
        "category_card_colour_2",
        byCategory(0x943030, 0x3d803d, 0x8f7122, 0x2a65a8, 0x6b4aa0)
    ),
}

return SettingDefinitions
