--[[
Turns a skill's milestone and category and the settings into what to draw, using only the style data.
]]

local Colour = require("src/core/colour")
local Milestones = require("src/core/milestones")
local Styles = require("src/data/styles")

---@class GlowPaint
---@field colour integer 0xRRGGBBAA
---@field strength integer lines

---@class Paint
---@field fill FillKind
---@field colours integer[] 0xRRGGBBAA, one for a solid fill, left to right for a gradient
---@field glow GlowPaint|nil
---@field inset integer pixels from the tile's edge
---@field thickness integer pixels
---@field animation AnimationKind|nil nil when the border stays still
---@field cycle integer[]|nil 0xRRGGBBAA, colours 1, 2, 3 and 1 again

local Paint = {}

local FLOW = "flow"
local CYCLE = "cycle"
local COLOUR_PULSE = "colourPulse"
local SOLID = "solid"
local GRADIENT = "gradient"
local CYCLE_SOURCES =
    { "milestoneColours", "milestoneColours2", "milestoneColours3", "milestoneColours" }
local CYCLING_COLOURS = { { from = "milestoneColours" } }
local BY_CATEGORY = "category"
local CATEGORY_SOURCES = {
    milestoneColours = "categoryColours",
    milestoneColours2 = "categoryColours2",
    milestoneColours3 = "categoryColours3",
}

---@param source string a milestone colour setting's name
---@return integer rgb 0xRRGGBB, the category's when colouring by category
local function savedColour(settings, source, milestone, category)
    if settings.colourBy == BY_CATEGORY then
        return settings[CATEGORY_SOURCES[source]][category]
    end
    return settings[source][milestone]
end

---@param reference ColourRef
local function resolve(settings, milestone, category, reference)
    return Colour.Opaque(
        reference.rgb or savedColour(settings, reference.from, milestone, category)
    )
end

---@param style Style
---@param look MilestoneLook
---@return AnimationKind|nil animation nil when the border stays still
local function animationFor(style, look, settings, milestone)
    if not settings.milestonesAnimated[milestone] then
        return nil
    end
    if settings.animation == COLOUR_PULSE then
        return CYCLE
    end
    if style.animation == FLOW and look.fill ~= GRADIENT then
        return nil
    end
    return style.animation
end

---@return integer[]|nil cycle nil unless cycling
local function cycleFor(settings, milestone, category, animation)
    if animation ~= CYCLE then
        return nil
    end
    local cycle = {}
    for index, source in ipairs(CYCLE_SOURCES) do
        cycle[index] = Colour.Opaque(savedColour(settings, source, milestone, category))
    end
    return cycle
end

---@param look MilestoneLook
---@return FillKind fill
---@return ColourRef[] references only colour 1 while cycling
---@return ColourRef|nil glowReference
local function fillFor(look, cycling)
    if cycling then
        return SOLID, CYCLING_COLOURS, CYCLING_COLOURS[1]
    end
    return look.fill, look.colours, look.glow and look.glow.colour
end

---@param milestone MilestoneId|nil the highest reached, painted as the highest ticked at or below it
---@param settings Settings
---@param category CategoryId
---@return Paint|nil paint nil when the skill gets no border
function Paint.ForMilestone(milestone, settings, category)
    milestone = Milestones.Shown(milestone, category, settings.milestonesShown)
    if milestone == nil then
        return nil
    end
    local style = Styles.BY_ID[settings.style]
    local look = style.milestones[milestone]
    local animation = animationFor(style, look, settings, milestone)
    local cycle = cycleFor(settings, milestone, category, animation)
    local fill, references, glowReference = fillFor(look, cycle ~= nil)
    local colours = {}
    for index, reference in ipairs(references) do
        colours[index] = resolve(settings, milestone, category, reference)
    end
    return {
        fill = fill,
        colours = colours,
        glow = look.glow and {
            colour = resolve(settings, milestone, category, assert(glowReference)),
            strength = look.glow.strength,
        },
        inset = settings.borderInset,
        thickness = settings.borderThickness,
        animation = animation,
        cycle = cycle,
    }
end

return Paint
