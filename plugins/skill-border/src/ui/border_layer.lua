--[[
Draws each skill's border in the Skills tab's card layer, under the icons and numbers: still borders on one canvas, redrawn only on a change, and animated ones on a second canvas in front.
]]

local BorderAnimation = require("src/ui/border_animation")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local Skills = require("src/data/skills")
local SkillsTab = require("src/ui/skills_tab")
local TileDrawing = require("src/ui/tile_drawing")

local BorderLayer = {}

local CANVAS_IDS = { categoryID = "auto" }

---@class LayerCanvas
---@field component any
---@field staticId integer the canvas's ids, to check it still exists
---@field categoryId integer
---@field dynamicId integer

---@class BorderLayerState
---@field mainCanvas LayerCanvas|nil nil until the Skills tab is loaded
---@field animationCanvas LayerCanvas|nil in front of the main canvas
---@field gridX integer|nil the tile grid's place, size and scroll at the last draw
---@field gridY integer|nil
---@field gridWidth integer|nil
---@field gridHeight integer|nil
---@field gridScrollX number|nil
---@field gridScrollY number|nil
---@field changed boolean whether a milestone changed since the last draw

---@type BorderLayerState
local layer

local function resetLayer()
    layer = { changed = true }
end

---@param canvas LayerCanvas|nil
---@return boolean exists whether the canvas is still in the tab
local function exists(canvas)
    return canvas ~= nil
        and SkillsTab.Find(canvas.staticId, canvas.categoryId, canvas.dynamicId) ~= nil
end

---@param canvas LayerCanvas|nil
local function destroy(canvas)
    if canvas ~= nil and exists(canvas) then
        canvas.component:Destroy()
    end
end

---@param cardLayer any
---@return LayerCanvas canvas in front of the card sprites
local function newCanvas(cardLayer)
    local component = prettyui.NewComponent(ui.Canvas, cardLayer, CANVAS_IDS)
    component.clickthrough = true
    component:MoveToFront()
    return {
        component = component,
        staticId = component.staticID,
        categoryId = component.categoryID,
        dynamicId = component.dynamicID,
    }
end

local function createCanvases()
    destroy(layer.mainCanvas)
    destroy(layer.animationCanvas)
    local cardLayer = SkillsTab.Find(SkillsTab.CARD_LAYER)
    layer.mainCanvas = newCanvas(cardLayer)
    layer.animationCanvas = newCanvas(cardLayer)
    layer.changed = true
end

---@param grid any
---@return boolean changed whether the tile grid moved inside the tab, resized or scrolled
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

---@param component any
---@param grid any
local function place(component, grid)
    component:SetPos(grid.x, grid.y)
    component:SetSize(grid.width, grid.height)
end

---@param grid any
---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
local function draw(grid, milestoneBySkillId, settings)
    local canvas, animationCanvas = layer.mainCanvas.component, layer.animationCanvas.component
    place(canvas, grid)
    place(animationCanvas, grid)
    canvas:Clear()
    local origin = grid.xyGlobal
    local animatedTiles = {}
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local paint = Paint.ForMilestone(milestoneBySkillId[skillId], settings, skill.category)
        local tile = paint and SkillsTab.FindTilePart(SkillsTab.TILE_GRID, skill.tileId)
        if paint and tile then
            local position = tile.xyGlobal
            local left, top = position.x - origin.x, position.y - origin.y
            if paint.animation then
                table.insert(animatedTiles, {
                    left = left,
                    top = top,
                    width = tile.width,
                    height = tile.height,
                    paint = paint,
                })
            else
                TileDrawing.Draw(canvas, left, top, tile, paint)
            end
        end
    end
    BorderAnimation.Draw(animationCanvas, animatedTiles)
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
local function update(milestoneBySkillId, settings)
    local grid = SkillsTab.FindGrid()
    if grid == nil then
        layer.mainCanvas, layer.animationCanvas = nil, nil
        return
    end
    if not grid.visibleGlobal then
        return
    end
    if not (exists(layer.mainCanvas) and exists(layer.animationCanvas)) then
        createCanvases()
    end
    if gridChanged(grid) or layer.changed then
        draw(grid, milestoneBySkillId, settings)
        layer.changed = false
    else
        BorderAnimation.Tick()
    end
end

local function remove()
    if SkillsTab.FindGrid() ~= nil then
        destroy(layer.mainCanvas)
        destroy(layer.animationCanvas)
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
function BorderLayer.Update(milestoneBySkillId, settings)
    Safe.Call(update, milestoneBySkillId, settings)
end

local function bringToFront()
    if exists(layer.mainCanvas) and exists(layer.animationCanvas) then
        layer.mainCanvas.component:MoveToFront()
        layer.animationCanvas.component:MoveToFront()
    end
end

function BorderLayer.BringToFront()
    Safe.Call(bringToFront)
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
