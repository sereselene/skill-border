--[[
Finds the Skills tab's parts by their ids, looking each up afresh so nothing is held after the tab unloads.
Makes the plugin's own parts in the card layer, and checks, destroys and forgets them by their ids.
]]

---@class LayerPart
---@field component any
---@field staticId integer
---@field categoryId integer
---@field dynamicId integer

local SkillsTab = {}

local INTERFACE_ID = 1466
local TILE_CATEGORY = 0
local PART_IDS = { categoryID = "auto" }

SkillsTab.CARD_LAYER = 2
SkillsTab.TOP_LEVEL = 4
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

---@param staticId integer a layer, such as TILE_GRID or CARD_LAYER
---@param tileId integer
---@return any|nil component nil when the tab doesn't have it
function SkillsTab.FindTilePart(staticId, tileId)
    return SkillsTab.Find(staticId, TILE_CATEGORY, tileId)
end

---@param part any a tab part
---@param origin table<string, number> a global place, such as the grid's xyGlobal
---@return integer left
---@return integer top
function SkillsTab.PlaceOf(part, origin)
    local position = part.xyGlobal
    return position.x - origin.x, position.y - origin.y
end

---@param componentType any ui.Canvas or ui.Sprite
---@return LayerPart part clickthrough, in front of the rest of the card layer
function SkillsTab.NewPart(componentType)
    local component =
        prettyui.NewComponent(componentType, SkillsTab.Find(SkillsTab.CARD_LAYER), PART_IDS)
    component.clickthrough = true
    component:MoveToFront()
    return {
        component = component,
        staticId = component.staticID,
        categoryId = component.categoryID,
        dynamicId = component.dynamicID,
    }
end

---@param part LayerPart|nil
---@return boolean exists
function SkillsTab.Exists(part)
    return part ~= nil and SkillsTab.Find(part.staticId, part.categoryId, part.dynamicId) ~= nil
end

---@param part LayerPart|nil destroyed if the tab still has it
function SkillsTab.Destroy(part)
    if SkillsTab.Exists(part) then
        ---@cast part LayerPart
        part.component:Destroy()
    end
end

---@param parts table<any, LayerPart> emptied
function SkillsTab.Forget(parts)
    for key in pairs(parts) do
        parts[key] = nil
    end
end

---@param parts table<any, LayerPart> each destroyed if the tab still has it, then emptied
function SkillsTab.DestroyAll(parts)
    for _, part in pairs(parts) do
        SkillsTab.Destroy(part)
    end
    SkillsTab.Forget(parts)
end

return SkillsTab
