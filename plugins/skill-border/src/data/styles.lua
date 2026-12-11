--[[
Every border style as data: the name players see, and the look at each milestone.
]]

---@alias FillKind "solid"|"gradient"
---@alias ColourSource "milestone"

---@class ColourRef
---@field from ColourSource where the colour comes from
---@field tint number|nil from -1, towards black, to 1, towards white, unchanged when left out

---@class GlowLook
---@field colour ColourRef
---@field strength integer how many lines the glow spreads over, from 1 to 5

---@class MilestoneLook
---@field fill FillKind
---@field colours ColourRef[] one for a solid fill, two or more from left to right for a gradient
---@field glow GlowLook|nil
---@field icon string|nil the icon shown when icons match the style

---@class Style
---@field name string the name players see
---@field milestones table<MilestoneId, MilestoneLook>

local Styles = {}

local MILESTONE_COLOUR = { from = "milestone" }

---@param tint number
---@return ColourRef shade the milestone colour, tinted
local function milestoneShade(tint)
    return { from = "milestone", tint = tint }
end

local OMBRE_LOOK = {
    fill = "gradient",
    colours = { milestoneShade(-0.45), MILESTONE_COLOUR, milestoneShade(0.6) },
}

local ORIGINAL_LOOK = { fill = "solid", colours = { MILESTONE_COLOUR }, icon = "sparkle" }

---@param strength integer
---@return MilestoneLook look a solid border with a glow of that strength, in the milestone colour
local function glowingLook(strength)
    return {
        fill = "solid",
        colours = { MILESTONE_COLOUR },
        glow = { colour = MILESTONE_COLOUR, strength = strength },
    }
end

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
    glow = {
        name = "Glow",
        milestones = {
            ["99"] = glowingLook(1),
            ["110"] = glowingLook(2),
            ["120"] = glowingLook(3),
            ["150"] = glowingLook(4),
            ["200m"] = glowingLook(5),
        },
    },
    ombre = {
        name = "Ombre",
        milestones = {
            ["99"] = OMBRE_LOOK,
            ["110"] = OMBRE_LOOK,
            ["120"] = OMBRE_LOOK,
            ["150"] = OMBRE_LOOK,
            ["200m"] = {
                fill = "gradient",
                colours = {
                    milestoneShade(-0.6),
                    MILESTONE_COLOUR,
                    milestoneShade(0.7),
                    MILESTONE_COLOUR,
                    milestoneShade(-0.6),
                },
            },
        },
    },
}

return Styles
