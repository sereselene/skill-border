--[[
Every border style as data: the name players see, and the look at each milestone. Then the colours each cycle blends through, and each running light, drawn in colour 2 over any style.
]]

---@alias FillKind "solid"|"gradient"
---@alias CycleKind "cycle"|"rainbow"
---@alias LightKind "comet"|"chase"|"twin"
---@alias AnimationKind "pulse"|"flow"|"charge"|"breathe"|"twinkle"|"shimmer"|CycleKind|LightKind
---@alias ColourSource "milestoneColours"|"milestoneColours2"|"milestoneColours3"|"cardColours"|"cardColours2"

---@class ColourRef
---@field from ColourSource|nil nil for a fixed colour
---@field rgb integer|nil 0xRRGGBB, used when from is nil

---@class GlowLook
---@field colour ColourRef
---@field strength integer lines, 1 to 5
---@field firstAlpha integer|nil 0 to 255, the line beside the border, 153 when nil
---@field lastAlpha integer|nil 0 to 255, the innermost line, 38 when nil

---@class MilestoneLook
---@field fill FillKind
---@field colours ColourRef[] one for a solid fill, two or more from left to right for a gradient
---@field glow GlowLook|nil

---@class Style
---@field name string
---@field animation AnimationKind|nil nil for a style that never moves
---@field milestones table<MilestoneId, MilestoneLook>

---@class CycleLook
---@field ticks integer to go a lap
---@field colours ColourRef[] blended through in turn, ending on the first

---@class LightPart
---@field length integer pixels
---@field alpha integer 0 to 255

---@class LightLook
---@field ticks integer to go one lap, or one spacing when spacing is set
---@field copies integer|nil spaced evenly round the lap, when spacing is nil
---@field spacing integer|nil pixels from one copy to the next, repeating all the way round
---@field parts LightPart[] clockwise, each straight after the last

local Styles = {}

local MILESTONE_COLOUR = { from = "milestoneColours" }
local MILESTONE_COLOUR_2 = { from = "milestoneColours2" }
local MILESTONE_COLOUR_3 = { from = "milestoneColours3" }

local OMBRE_LOOK = { fill = "gradient", colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2 } }

local ORIGINAL_LOOK = { fill = "solid", colours = { MILESTONE_COLOUR } }

local WHITE = 0xffffff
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

---@return MilestoneLook
local function glowingLook(strength)
    return {
        fill = "solid",
        colours = { MILESTONE_COLOUR },
        glow = { colour = MILESTONE_COLOUR, strength = strength },
    }
end

---@type table<string, Style>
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
    mastery = {
        name = "Mastery",
        animation = "flow",
        milestones = {
            ["99"] = ORIGINAL_LOOK,
            ["110"] = OMBRE_LOOK,
            ["120"] = {
                fill = "gradient",
                colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2, { rgb = WHITE } },
            },
            ["150"] = {
                fill = "gradient",
                colours = { MILESTONE_COLOUR_3, MILESTONE_COLOUR, MILESTONE_COLOUR_2 },
            },
            ["200m"] = {
                fill = "gradient",
                colours = RAINBOW,
                glow = { colour = MILESTONE_COLOUR, strength = 3 },
            },
        },
    },
}

---@type table<CycleKind, CycleLook>
Styles.CYCLES = {
    cycle = {
        ticks = 200,
        colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2, MILESTONE_COLOUR_3, MILESTONE_COLOUR },
    },
    rainbow = { ticks = 150, colours = RAINBOW },
}

local FULL = 255

---@type table<LightKind, LightLook>
Styles.LIGHTS = {
    comet = {
        ticks = 120,
        copies = 1,
        parts = { { length = 13, alpha = 115 }, { length = 10, alpha = FULL } },
    },
    chase = { ticks = 30, spacing = 10, parts = { { length = 3, alpha = FULL } } },
    twin = { ticks = 150, copies = 2, parts = { { length = 12, alpha = FULL } } },
}

return Styles
