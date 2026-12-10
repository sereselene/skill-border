--[[
Every border style as data: the name players see, and the look at each milestone.
]]

---@alias FillKind "solid"
---@alias ColourSource "milestone"

---@class ColourRef
---@field from ColourSource where the colour comes from

---@class MilestoneLook
---@field fill FillKind
---@field colours ColourRef[] the border's colours in order, one for a solid fill
---@field icon string|nil the icon shown when icons match the style

---@class Style
---@field name string the name players see
---@field milestones table<MilestoneId, MilestoneLook>

local Styles = {}

local ORIGINAL_LOOK = { fill = "solid", colours = { { from = "milestone" } }, icon = "sparkle" }

---@type table<string, Style> by style id
Styles.BY_ID = {
    solid = {
        name = "Original",
        milestones = {
            ["99"] = ORIGINAL_LOOK,
            ["110"] = ORIGINAL_LOOK,
            ["120"] = ORIGINAL_LOOK,
            ["150"] = ORIGINAL_LOOK,
            ["200m"] = ORIGINAL_LOOK,
        },
    },
}

return Styles
