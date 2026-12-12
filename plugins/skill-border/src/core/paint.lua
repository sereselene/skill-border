--[[
Turns a skill's milestone and category and the settings into what to draw, using only the style data.
]]

local Colour = require("src/core/colour")
local Styles = require("src/data/styles")

---@class GlowPaint
---@field colour integer packed 0xRRGGBBAA
---@field strength integer how many lines the glow spreads over

---@class Paint
---@field fill FillKind
---@field colours integer[] packed 0xRRGGBBAA, one for a solid fill, left to right for a gradient
---@field glow GlowPaint|nil
---@field inset integer pixels between the tile's edge and the border
---@field thickness integer pixels, from the border's outer edge inward
---@field animation AnimationKind|nil how the border moves, nil when it stays still
---@field cycle integer[]|nil packed 0xRRGGBBAA, the colour pulse's colours 1, 2, 3 and 1 again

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
---@type table<string, string> the category colour each milestone colour stands for
local CATEGORY_SOURCES = {
    milestoneColours = "categoryColours",
    milestoneColours2 = "categoryColours2",
    milestoneColours3 = "categoryColours3",
}

---@param settings Settings
---@param source string a milestone colour setting
---@param milestone MilestoneId
---@param category CategoryId
---@return integer rgb 0xRRGGBB, the category's colour instead when colouring by category
local function savedColour(settings, source, milestone, category)
    if settings.colourBy == BY_CATEGORY then
        return settings[CATEGORY_SOURCES[source]][category]
    end
    return settings[source][milestone]
end

---@param settings Settings
---@param milestone MilestoneId
---@param category CategoryId
---@param reference ColourRef
---@return integer packed the colour the reference names, for this milestone and category
local function resolve(settings, milestone, category, reference)
    local rgb = reference.rgb
    if reference.from then
        rgb = savedColour(settings, reference.from, milestone, category)
    end
    return Colour.Opaque(assert(rgb))
end

---@param style Style
---@param look MilestoneLook
---@param settings Settings
---@param milestone MilestoneId
---@return AnimationKind|nil animation nil unless the milestone is ticked in Animate at, then a cycle for Colour pulse, otherwise the style's own, never a flow on a solid border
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

---@param settings Settings
---@param milestone MilestoneId
---@param category CategoryId
---@param animation AnimationKind|nil
---@return integer[]|nil cycle packed, colours 1, 2, 3 and 1 again, nil unless cycling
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
---@param cycling boolean
---@return FillKind fill
---@return ColourRef[] references the border's colours, only colour 1 while cycling
---@return ColourRef|nil glowReference the glow's colour, colour 1 while cycling
local function fillFor(look, cycling)
    if cycling then
        return SOLID, CYCLING_COLOURS, CYCLING_COLOURS[1]
    end
    return look.fill, look.colours, look.glow and look.glow.colour
end

---@param milestone MilestoneId|nil the highest milestone the skill has reached
---@param settings Settings
---@param category CategoryId the skill's category
---@return Paint|nil paint nil when the skill gets no border
function Paint.ForMilestone(milestone, settings, category)
    if milestone == nil or not settings.milestonesShown[milestone] then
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
