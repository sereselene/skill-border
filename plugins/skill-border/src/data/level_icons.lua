--[[
The old virtual level icons in the game's sprite order: each shape's gold sprite for max level and ice blue one for 200m XP.
]]

---@alias LevelIconId "none"|"dragon"|"gem"|"star"|"skull"|"sparkle"|"sword"|"flame"|"triskelion"

---@class LevelIcon
---@field id LevelIconId
---@field label string
---@field maxLevelIcon string the gold sprite's name
---@field maxXpIcon string the ice blue sprite's name

local LevelIcons = {}

LevelIcons.NONE = "none"

---@param iconId LevelIconId
---@param label string
---@param index integer in both sprite sets
---@return LevelIcon
local function icon(iconId, label, index)
    return {
        id = iconId,
        label = label,
        maxLevelIcon = "VTLVL_STATMAX_ICONS_" .. index,
        maxXpIcon = "VTLVL_STATMAX_ICONS2_" .. index,
    }
end

---@type LevelIcon[]
LevelIcons.ICONS = {
    icon("dragon", "Dragon", 0),
    icon("gem", "Gem", 1),
    icon("star", "Star", 2),
    icon("skull", "Skull", 3),
    icon("sparkle", "Sparkle", 4),
    icon("sword", "Sword", 5),
    icon("flame", "Flame", 6),
    icon("triskelion", "Triskelion", 7),
}

return LevelIcons
