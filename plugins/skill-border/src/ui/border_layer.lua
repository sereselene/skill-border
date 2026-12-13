--[[
Draws each skill's card, border and virtual level icon in the Skills tab's card layer, under the game's icons and numbers.
Cards then still borders go on one canvas, redrawn only on a change, animated borders on one in front, and each level icon is a sprite in front of both.
]]

local BorderAnimation = require("src/ui/border_animation")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local SkillXp = require("src/core/skill_xp")
local Skills = require("src/data/skills")
local SkillsTab = require("src/ui/skills_tab")
local TileDrawing = require("src/ui/tile_drawing")

local BorderLayer = {}

local PART_IDS = { categoryID = "auto" }
local CHECK_TICKS = 25
local ICON_WIDTH = 14
local ICON_HEIGHT = 13
local ICON_LEFT = 42
local ICON_TOP = 2

---@class LayerPart
---@field component any
---@field staticId integer
---@field categoryId integer
---@field dynamicId integer

---@class BorderLayerState
---@field mainCanvas LayerPart|nil nil until the Skills tab is loaded
---@field animationCanvas LayerPart|nil
---@field iconByTileId table<integer, LayerPart> each level icon's sprite
---@field gridX integer|nil the tile grid's place, size and scroll at the last draw
---@field gridY integer|nil
---@field gridWidth integer|nil
---@field gridHeight integer|nil
---@field gridScrollX number|nil
---@field gridScrollY number|nil
---@field changed boolean since the last draw
---@field boostedBySkillId table<integer, boolean> at the last check
---@field ticks integer Logic ticks since the last check

---@type BorderLayerState
local layer

local function resetLayer()
    layer = { changed = true, boostedBySkillId = {}, iconByTileId = {}, ticks = 0 }
end

local function exists(part)
    return part ~= nil and SkillsTab.Find(part.staticId, part.categoryId, part.dynamicId) ~= nil
end

local function destroy(part)
    if exists(part) then
        part.component:Destroy()
    end
end

---@return LayerPart
local function newPart(componentType)
    local cardLayer = SkillsTab.Find(SkillsTab.CARD_LAYER)
    local component = prettyui.NewComponent(componentType, cardLayer, PART_IDS)
    component.clickthrough = true
    component:MoveToFront()
    return {
        component = component,
        staticId = component.staticID,
        categoryId = component.categoryID,
        dynamicId = component.dynamicID,
    }
end

local function forgetParts()
    layer.mainCanvas, layer.animationCanvas = nil, nil
    for tileId in pairs(layer.iconByTileId) do
        layer.iconByTileId[tileId] = nil
    end
end

local function destroyParts()
    destroy(layer.mainCanvas)
    destroy(layer.animationCanvas)
    for _, icon in pairs(layer.iconByTileId) do
        destroy(icon)
    end
    forgetParts()
end

local function createCanvases()
    destroyParts()
    layer.mainCanvas = newPart(ui.Canvas)
    layer.animationCanvas = newPart(ui.Canvas)
    layer.changed = true
end

local function gridChanged(grid)
    local x, y, width, height = grid.x, grid.y, grid.width, grid.height
    local scrollX, scrollY = grid.scrollX, grid.scrollY
    if
        x == layer.gridX
        and y == layer.gridY
        and width == layer.gridWidth
        and height == layer.gridHeight
        and scrollX == layer.gridScrollX
        and scrollY == layer.gridScrollY
    then
        return false
    end
    layer.gridX, layer.gridY, layer.gridWidth, layer.gridHeight = x, y, width, height
    layer.gridScrollX, layer.gridScrollY = scrollX, scrollY
    return true
end

local function place(component, grid)
    component:SetPos(grid.x, grid.y)
    component:SetSize(grid.width, grid.height)
end

---@return integer left
---@return integer top
local function placeOf(part, origin)
    local position = part.xyGlobal
    return position.x - origin.x, position.y - origin.y
end

---@return integer left from the card's left, right of the top level number and inside the card
---@return integer top from the card's top
local function iconPlace(card, tileId)
    local left, top = ICON_LEFT, ICON_TOP
    local number = SkillsTab.FindTilePart(SkillsTab.TOP_LEVEL, tileId)
    if number then
        left, top = placeOf(number, card.xyGlobal)
        left = left + number.width
    end
    return math.min(left, card.width - ICON_WIDTH), top
end

---@param spriteId integer|nil nil to remove the tile's icon
local function placeIcon(grid, tileId, card, spriteId)
    local icon = layer.iconByTileId[tileId]
    if spriteId == nil or card == nil then
        destroy(icon)
        layer.iconByTileId[tileId] = nil
        return
    end
    if icon == nil then
        icon = newPart(ui.Sprite)
        icon.component:SetSize(ICON_WIDTH, ICON_HEIGHT)
        layer.iconByTileId[tileId] = icon
    end
    local cardLeft, cardTop = placeOf(card, grid.xyGlobal)
    local left, top = iconPlace(card, tileId)
    icon.component.spriteID = spriteId
    icon.component:SetPos(grid.x + cardLeft + left, grid.y + cardTop + top)
end

---@param paint Paint|nil
---@return AnimatedTile|nil tile where the skill's border goes, nil for none
local function drawSkill(canvas, grid, tileId, paint)
    local card = paint and SkillsTab.FindTilePart(SkillsTab.CARD_LAYER, tileId)
    placeIcon(grid, tileId, card, paint and paint.icon)
    local tile = paint and SkillsTab.FindTilePart(SkillsTab.TILE_GRID, tileId)
    if not (paint and tile) then
        return nil
    end
    local origin = grid.xyGlobal
    if paint.card and card then
        local left, top = placeOf(card, origin)
        TileDrawing.DrawCard(canvas, left, top, card, paint.card)
    end
    local left, top = placeOf(tile, origin)
    return { left = left, top = top, width = tile.width, height = tile.height, paint = paint }
end

local function draw(grid, milestoneBySkillId, settings)
    local canvas, animationCanvas = layer.mainCanvas.component, layer.animationCanvas.component
    place(canvas, grid)
    place(animationCanvas, grid)
    canvas:Clear()
    local stillTiles, animatedTiles = {}, {}
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local paint = Paint.ForMilestone(
            milestoneBySkillId[skillId],
            settings,
            skill.category,
            layer.boostedBySkillId[skillId]
        )
        local tile = drawSkill(canvas, grid, skill.tileId, paint)
        if tile then
            table.insert(tile.paint.animation and animatedTiles or stillTiles, tile)
        end
    end
    for _, tile in ipairs(stillTiles) do
        TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
    end
    BorderAnimation.Draw(animationCanvas, animatedTiles)
end

local function checkBoosts()
    for skillId in pairs(Skills.BY_SKILL_ID) do
        local boosted = SkillXp.BoostedOrDrained(skillId)
        if boosted ~= (layer.boostedBySkillId[skillId] == true) then
            layer.boostedBySkillId[skillId] = boosted
            layer.changed = true
        end
    end
end

local function check()
    layer.ticks = layer.ticks + 1
    if layer.ticks < CHECK_TICKS then
        return
    end
    layer.ticks = 0
    layer.mainCanvas.component:MoveToFront()
    layer.animationCanvas.component:MoveToFront()
    for _, icon in pairs(layer.iconByTileId) do
        icon.component:MoveToFront()
    end
    checkBoosts()
end

local function update(milestoneBySkillId, settings)
    local grid = SkillsTab.FindGrid()
    if grid == nil then
        forgetParts()
        return
    end
    if not grid.visibleGlobal then
        return
    end
    if not (exists(layer.mainCanvas) and exists(layer.animationCanvas)) then
        createCanvases()
    end
    check()
    if gridChanged(grid) or layer.changed then
        draw(grid, milestoneBySkillId, settings)
        layer.changed = false
    else
        BorderAnimation.Tick()
    end
end

local function remove()
    if SkillsTab.FindGrid() ~= nil then
        destroyParts()
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
function BorderLayer.Update(milestoneBySkillId, settings)
    Safe.Call(update, milestoneBySkillId, settings)
end

function BorderLayer.MarkChanged()
    layer.changed = true
end

function BorderLayer.Remove()
    Safe.Call(remove)
    resetLayer()
    BorderAnimation.Reset()
end

resetLayer()

return BorderLayer
