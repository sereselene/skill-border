--[[
Turns a milestone and the settings into what to draw, using only the style data.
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
---@field icon string|nil the icon to show with the border, nil for none
---@field inset integer pixels between the tile's edge and the border

local Paint = {}

local ICONS_FROM_STYLE = "style"

---@param milestoneColour integer packed 0xRRGGBBAA
---@param reference ColourRef
---@return integer packed the reference's colour, tinted as it asks
local function resolve(milestoneColour, reference)
    return Colour.Tint(milestoneColour, reference.tint or 0)
end

---@param milestone MilestoneId|nil the highest milestone the skill has reached
---@param settings Settings
---@return Paint|nil paint nil when the skill gets no border
function Paint.ForMilestone(milestone, settings)
    if milestone == nil or not settings.milestonesShown[milestone] then
        return nil
    end
    local look = Styles.BY_ID[settings.style].milestones[milestone]
    local milestoneColour = Colour.Opaque(settings.milestoneColours[milestone])
    local colours = {}
    for index, reference in ipairs(look.colours) do
        colours[index] = resolve(milestoneColour, reference)
    end
    return {
        fill = look.fill,
        colours = colours,
        glow = look.glow and {
            colour = resolve(milestoneColour, look.glow.colour),
            strength = look.glow.strength,
        },
        icon = settings.iconSet == ICONS_FROM_STYLE and look.icon or nil,
        inset = settings.borderInset,
    }
end

return Paint
