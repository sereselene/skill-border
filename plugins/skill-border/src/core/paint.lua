--[[
Turns a milestone and the settings into what to draw, using only the style data.
]]

local Colour = require("src/core/colour")
local Styles = require("src/data/styles")

---@class Paint
---@field fill FillKind
---@field colours integer[] packed 0xRRGGBBAA, in order along the border
---@field icon string|nil the icon to show with the border, nil for none
---@field inset integer pixels between the tile's edge and the border

local Paint = {}

local ICONS_FROM_STYLE = "style"

---@param milestone MilestoneId|nil the highest milestone the skill has reached
---@param settings Settings
---@return Paint|nil paint nil when the skill gets no border
function Paint.ForMilestone(milestone, settings)
    if milestone == nil or not settings.milestonesShown[milestone] then
        return nil
    end
    local look = Styles.BY_ID[settings.style].milestones[milestone]
    local colours = {}
    for index in ipairs(look.colours) do
        colours[index] = Colour.Opaque(settings.milestoneColours[milestone])
    end
    return {
        fill = look.fill,
        colours = colours,
        icon = settings.iconSet == ICONS_FROM_STYLE and look.icon or nil,
        inset = settings.borderInset,
    }
end

return Paint
