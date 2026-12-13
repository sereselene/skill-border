--[[
Every border style as data: the name players see, and the look at each milestone. Then every animation's numbers: the colours each cycle blends through,
each running light, drawn in colour 2 over any style, and the timing and look of Pulse, Flow, Breathe, Charge, Twinkle and Shimmer, the last two on cards too.
Last, the Animation and Colour by choices, each animation with the highest colour it uses.
]]

local XpTable = require("src/data/xp_table")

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
---@field description string
---@field colours integer the highest colour it uses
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

---@class PulseLook
---@field ticks integer to fade out and back
---@field lowestOpacity number 0 to 1, halfway

---@class FlowLook
---@field ticks integer to move the colours once round
---@field segments integer gradients each strip is drawn as

---@class BreatheLook
---@field ticks integer to grow and shrink once
---@field fewestLines integer
---@field mostLines integer

---@class ChargeLook
---@field ticks integer from an empty border to the next
---@field frameAlpha integer 0 to 255, the faint whole border under the charge
---@field fullAt integer the tick the border is drawn all the way round
---@field fadeFrom integer the tick the fade starts
---@field fadeTo integer the tick it's gone

---@class TwinkleLook
---@field glints integer spaced evenly through a life
---@field life integer ticks
---@field risesFrom integer the tick in a life a glint starts to show
---@field peaksAt integer
---@field goneBy integer
---@field pixels integer across a glint on the border, and across its plus on a card

---@class ShimmerLook
---@field ticks integer from one sweep's start to the next
---@field sweepTicks integer to cross the tile
---@field width integer pixels
---@field peakAlpha integer 0 to 255, in the sheen's middle
---@field rowsPerPixel integer rows down for each pixel of slant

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
        description = "One solid colour.",
        colours = 1,
        milestones = XpTable.EveryMilestone(ORIGINAL_LOOK),
    },
    glow = {
        name = "Glow",
        description = "A glow that gets stronger with each milestone.",
        colours = 1,
        animation = "pulse",
        milestones = XpTable.ByMilestone(
            glowingLook(1),
            glowingLook(2),
            glowingLook(3),
            glowingLook(4),
            glowingLook(5)
        ),
    },
    ombre = {
        name = "Ombre",
        description = "A smooth blend of two colours.",
        colours = 2,
        animation = "flow",
        milestones = XpTable.EveryMilestone(OMBRE_LOOK, {
            ["200m"] = {
                fill = "gradient",
                colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2, MILESTONE_COLOUR },
            },
        }),
    },
    mastery = {
        name = "Mastery",
        description = "Gains colour with each milestone, ending in a rainbow at 200m.",
        colours = 3,
        animation = "flow",
        milestones = XpTable.ByMilestone(ORIGINAL_LOOK, OMBRE_LOOK, {
            fill = "gradient",
            colours = { MILESTONE_COLOUR, MILESTONE_COLOUR_2, { rgb = WHITE } },
        }, {
            fill = "gradient",
            colours = { MILESTONE_COLOUR_3, MILESTONE_COLOUR, MILESTONE_COLOUR_2 },
        }, {
            fill = "gradient",
            colours = RAINBOW,
            glow = { colour = MILESTONE_COLOUR, strength = 3 },
        }),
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

---@type PulseLook
Styles.PULSE = { ticks = 100, lowestOpacity = 0.4 }

---@type FlowLook
Styles.FLOW = { ticks = 150, segments = 12 }

---@type BreatheLook
Styles.BREATHE = { ticks = 120, fewestLines = 1, mostLines = 6 }

---@type ChargeLook
Styles.CHARGE = { ticks = 150, frameAlpha = 64, fullAt = 82, fadeFrom = 120, fadeTo = 149 }

---@type TwinkleLook
Styles.TWINKLE = { glints = 4, life = 110, risesFrom = 77, peaksAt = 88, goneBy = 99, pixels = 3 }

---@type ShimmerLook
Styles.SHIMMER = { ticks = 150, sweepTicks = 67, width = 16, peakAlpha = 230, rowsPerPixel = 3 }

---@type Choice[]
Styles.ANIMATIONS = {
    {
        value = "default",
        label = "Default",
        description = "Each style moves its own way.",
        colours = 0,
    },
    {
        value = "colourPulse",
        label = "Colour pulse",
        description = "Fades through colours 1, 2 and 3.",
        colours = 3,
    },
    {
        value = "comet",
        label = "Comet",
        description = "A bright light with a soft tail runs round the border in colour 2.",
        colours = 2,
    },
    {
        value = "chase",
        label = "Chasing lights",
        description = "Little lights chase each other round the border in colour 2.",
        colours = 2,
    },
    {
        value = "twin",
        label = "Twin comets",
        description = "Two lights run round the border together in colour 2.",
        colours = 2,
    },
    {
        value = "rainbow",
        label = "Rainbow",
        description = "The whole border fades through the colours of the rainbow.",
        colours = 0,
    },
    {
        value = "charge",
        label = "Charge",
        description = "The border draws itself round in colour 1, holds, then fades and starts again.",
        colours = 0,
    },
    {
        value = "breathe",
        label = "Breathe",
        description = "A glow in colour 1 grows and shrinks inside the border.",
        colours = 0,
    },
    {
        value = "twinkle",
        label = "Twinkle",
        description = "Little white glints sparkle along the border at random.",
        colours = 0,
    },
    {
        value = "shimmer",
        label = "Shimmer",
        description = "A bright sheen sweeps across the border every few seconds.",
        colours = 0,
    },
}

---@type Choice[]
Styles.COLOUR_BY = {
    { value = "milestone", label = "Milestone" },
    { value = "category", label = "Skill category" },
}

return Styles
