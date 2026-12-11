--[[
Finds the Skills tab's parts by their ids, looking each up afresh so nothing is held after the tab unloads.
]]

local SkillsTab = {}

local INTERFACE_ID = 1466
local TILE_CATEGORY = 0

SkillsTab.TAB_PARENT = 1
SkillsTab.CARD_LAYER = 2
SkillsTab.TILE_GRID = 7

---@return any|nil grid the tile grid, nil while the Skills tab isn't loaded
function SkillsTab.FindGrid()
    if ui.Interfaces:GetInterface(INTERFACE_ID) == nil then
        return nil
    end
    return ui.Interfaces:GetComponent(INTERFACE_ID, SkillsTab.TILE_GRID)
end

---@param staticId integer
---@param categoryId integer|nil nil for a static component
---@param dynamicId integer|nil
---@return any|nil component nil when the tab doesn't have it
function SkillsTab.Find(staticId, categoryId, dynamicId)
    if categoryId == nil then
        return ui.Interfaces:GetComponent(INTERFACE_ID, staticId)
    end
    return ui.Interfaces:GetComponent(INTERFACE_ID, staticId, categoryId, dynamicId)
end

---@param staticId integer the layer, such as the tile grid or the card layer
---@param tileId integer the skill's tile
---@return any|nil component the skill's part in that layer
function SkillsTab.FindTilePart(staticId, tileId)
    return SkillsTab.Find(staticId, TILE_CATEGORY, tileId)
end

return SkillsTab
