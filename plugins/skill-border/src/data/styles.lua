--[[
Every border style as data: the name players see, and the look at each milestone.
]]

---@alias FillKind "solid"|"gradient"
---@alias AnimationKind "pulse"|"flow"|"cycle"
---@alias ColourSource "milestoneColours"|"milestoneColours2"|"categoryColours"

---@class ColourRef
---@field from ColourSource|nil the setting the colour comes from, nil for a fixed colour
---@field byCategory boolean|nil read the setting for the skill's category, not the milestone
---@field rgb integer|nil the fixed 0xRRGGBB colour, when from is nil
---@field towards integer|nil 0xRRGGBB to blend the colour towards, nil to leave it
---@field amount number|nil how far to blend it, from 0 to 1

---@class GlowLook
---@field colour ColourRef
---@field strength integer how many lines the glow spreads over, from 1 to 5

---@class MilestoneLook
---@field fill FillKind
---@field colours ColourRef[] one for a solid fill, two or more from left to right for a gradient
---@field glow GlowLook|nil

---@class Style
---@field name string the name players see
---@field animation AnimationKind|nil how the style moves at the milestones that animate, nil for never
---@field milestones table<MilestoneId, MilestoneLook>

local Styles = {}

local MILESTONE_COLOUR = { from = "milestoneColours" }
local MILESTONE_COLOUR_2 = { from = "milestoneColours2" }

local OMBRE_LOOK = { fill = "gradient", colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2 } }

local ORIGINAL_LOOK = { fill = "solid", colours = { MILESTONE_COLOUR } }

local WHITE = 0xffffff
local BLACK = 0x000000
local CATEGORY_COLOUR = { from = "categoryColours", byCategory = true }
local CATEGORY_LIGHTER =
    { from = "categoryColours", byCategory = true, towards = WHITE, amount = 0.45 }
local RAINBOW_RED = { rgb = 0xff3b3b }
local RAINBOW = {
    RAINBOW_RED,
    { rgb = 0xff9f1c },
    { rgb = 0xffe23b },
    { rgb = 0x3ddc5a },
    { rgb = 0x3b8bff },
    { rgb = 0xa45bff },
    RAINBOW_RED,
}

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
        animation = "pulse",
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
        animation = "flow",
        milestones = {
            ["99"] = OMBRE_LOOK,
            ["110"] = OMBRE_LOOK,
            ["120"] = OMBRE_LOOK,
            ["150"] = OMBRE_LOOK,
            ["200m"] = {
                fill = "gradient",
                colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2, MILESTONE_COLOUR },
            },
        },
    },
    category = {
        name = "Rainbow by category",
        animation = "flow",
        milestones = {
            ["99"] = { fill = "solid", colours = { CATEGORY_COLOUR } },
            ["110"] = { fill = "gradient", colours = { CATEGORY_COLOUR, CATEGORY_LIGHTER } },
            ["120"] = {
                fill = "gradient",
                colours = { CATEGORY_COLOUR, CATEGORY_LIGHTER, { rgb = WHITE } },
            },
            ["150"] = {
                fill = "gradient",
                colours = {
                    { from = "categoryColours", byCategory = true, towards = BLACK, amount = 0.35 },
                    CATEGORY_COLOUR,
                    { from = "categoryColours", byCategory = true, towards = WHITE, amount = 0.55 },
                },
            },
            ["200m"] = {
                fill = "gradient",
                colours = RAINBOW,
                glow = { colour = CATEGORY_COLOUR, strength = 3 },
            },
        },
    },
}

return Styles
