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

local Paint = {}

local EVERY_MILESTONE = "everyMilestone"
local ONLY_200M = "milestone200m"
local MILESTONE_200M = "200m"
local FLOW = "flow"
local GRADIENT = "gradient"

---@param settings Settings
---@param milestone MilestoneId
---@param category CategoryId
---@param reference ColourRef
---@return integer packed the colour the reference names, for this milestone and category
local function resolve(settings, milestone, category, reference)
    local rgb = reference.rgb
    if reference.from then
        rgb = settings[reference.from][reference.byCategory and category or milestone]
    end
    local packed = Colour.Opaque(assert(rgb))
    if reference.towards then
        return Colour.Blend(packed, Colour.Opaque(reference.towards), reference.amount)
    end
    return packed
end

---@param style Style
---@param look MilestoneLook
---@param setting string the animation setting
---@param milestone MilestoneId
---@return AnimationKind|nil animation the style's animation when the setting lets this milestone move, never a flow on a solid border
local function animationFor(style, look, setting, milestone)
    local moves = setting == EVERY_MILESTONE
        or (setting == ONLY_200M and milestone == MILESTONE_200M)
    if not moves or (style.animation == FLOW and look.fill ~= GRADIENT) then
        return nil
    end
    return style.animation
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
    local colours = {}
    for index, reference in ipairs(look.colours) do
        colours[index] = resolve(settings, milestone, category, reference)
    end
    return {
        fill = look.fill,
        colours = colours,
        glow = look.glow and {
            colour = resolve(settings, milestone, category, look.glow.colour),
            strength = look.glow.strength,
        },
        inset = settings.borderInset,
        thickness = settings.borderThickness,
        animation = animationFor(style, look, settings.animation, milestone),
    }
end

return Paint
