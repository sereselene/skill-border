--[[
Draws each skill's border over the Skills tab's tiles: still borders on one canvas, redrawn only when something changes, and animated ones on a second canvas in front.
]]

local BorderAnimation = require("src/ui/border_animation")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local Skills = require("src/data/skills")
local TileDrawing = require("src/ui/tile_drawing")

local BorderLayer = {}

local SKILLS_TAB = 1466
local TAB_PARENT = 1
local TILE_GRID = 7
local TILE_CATEGORY = 0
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

---@return any|nil grid the tile grid, nil while the Skills tab isn't loaded
local function findGrid()
    if ui.Interfaces:GetInterface(SKILLS_TAB) == nil then
        return nil
    end
    return ui.Interfaces:GetComponent(SKILLS_TAB, TILE_GRID)
end

---@param canvas LayerCanvas|nil
---@return boolean exists whether the canvas is still in the tab
local function exists(canvas)
    return canvas ~= nil
        and ui.Interfaces:GetComponent(
                SKILLS_TAB,
                canvas.staticId,
                canvas.categoryId,
                canvas.dynamicId
            )
            ~= nil
end

---@param canvas LayerCanvas|nil
local function destroy(canvas)
    if exists(canvas) then
        canvas.component:Destroy()
    end
end

---@param tabParent any
---@return LayerCanvas canvas in front of everything else in the tab
local function newCanvas(tabParent)
    local component = prettyui.NewComponent(ui.Canvas, tabParent, CANVAS_IDS)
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
    local tabParent = ui.Interfaces:GetComponent(SKILLS_TAB, TAB_PARENT)
    layer.mainCanvas = newCanvas(tabParent)
    layer.animationCanvas = newCanvas(tabParent)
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
        local paint = Paint.ForMilestone(milestoneBySkillId[skillId], settings)
        local tile = paint
            and ui.Interfaces:GetComponent(SKILLS_TAB, TILE_GRID, TILE_CATEGORY, skill.tileId)
        if tile then
            local position = tile.xyGlobal
            local left, top = position.x - origin.x, position.y - origin.y
            if paint.animation then
                table.insert(animatedTiles, {
                    left = left,
                    top = top,
                    width = tile.width,
                    height = tile.height,
                    paint = paint,
                    start = paint.colours[1],
                    finish = paint.colours[2],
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
    local grid = findGrid()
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
    if findGrid() ~= nil then
        destroy(layer.mainCanvas)
        destroy(layer.animationCanvas)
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
