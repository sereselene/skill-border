--[[
Draws each skill's card and border in the Skills tab's card layer, under the icons and numbers: cards then still borders on one canvas, redrawn only on a change, and animated borders on one in front.
]]

local BorderAnimation = require("src/ui/border_animation")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local SkillXp = require("src/core/skill_xp")
local Skills = require("src/data/skills")
local SkillsTab = require("src/ui/skills_tab")
local TileDrawing = require("src/ui/tile_drawing")

local BorderLayer = {}

local CANVAS_IDS = { categoryID = "auto" }
local CHECK_TICKS = 25

---@class LayerCanvas
---@field component any
---@field staticId integer
---@field categoryId integer
---@field dynamicId integer

---@class BorderLayerState
---@field mainCanvas LayerCanvas|nil nil until the Skills tab is loaded
---@field animationCanvas LayerCanvas|nil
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
    layer = { changed = true, boostedBySkillId = {}, ticks = 0 }
end

local function exists(canvas)
    return canvas ~= nil
        and SkillsTab.Find(canvas.staticId, canvas.categoryId, canvas.dynamicId) ~= nil
end

local function destroy(canvas)
    if exists(canvas) then
        canvas.component:Destroy()
    end
end

---@return LayerCanvas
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

local function draw(grid, milestoneBySkillId, settings)
    local canvas, animationCanvas = layer.mainCanvas.component, layer.animationCanvas.component
    place(canvas, grid)
    place(animationCanvas, grid)
    canvas:Clear()
    local origin = grid.xyGlobal
    local stillTiles, animatedTiles = {}, {}
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local paint = Paint.ForMilestone(
            milestoneBySkillId[skillId],
            settings,
            skill.category,
            layer.boostedBySkillId[skillId]
        )
        local tile = paint and SkillsTab.FindTilePart(SkillsTab.TILE_GRID, skill.tileId)
        if paint and tile then
            local card = paint.card and SkillsTab.FindTilePart(SkillsTab.CARD_LAYER, skill.tileId)
            if card then
                local left, top = placeOf(card, origin)
                TileDrawing.DrawCard(canvas, left, top, card, paint.card)
            end
            local left, top = placeOf(tile, origin)
            table.insert(paint.animation and animatedTiles or stillTiles, {
                left = left,
                top = top,
                width = tile.width,
                height = tile.height,
                paint = paint,
            })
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
    checkBoosts()
end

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
