--[[
Draws each skill's border on one canvas over the Skills tab's tiles, redrawing only when something changes.
]]

local Paint = require("src/core/paint")
local Skills = require("src/data/skills")

local BorderLayer = {}

local SKILLS_TAB = 1466
local TAB_PARENT = 1
local TILE_GRID = 7
local TILE_CATEGORY = 0
local BORDER_THICKNESS = 1
local CANVAS_IDS = { categoryID = "auto" }

---@class BorderLayerState
---@field canvas any|nil nil until the Skills tab is loaded
---@field staticId integer|nil the canvas's ids, to check it still exists
---@field categoryId integer|nil
---@field dynamicId integer|nil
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

---@return boolean exists whether the canvas is still in the tab
local function canvasExists()
    return layer.canvas ~= nil
        and ui.Interfaces:GetComponent(
                SKILLS_TAB,
                layer.staticId,
                layer.categoryId,
                layer.dynamicId
            )
            ~= nil
end

local function createCanvas()
    local tabParent = ui.Interfaces:GetComponent(SKILLS_TAB, TAB_PARENT)
    local canvas = prettyui.NewComponent(ui.Canvas, tabParent, CANVAS_IDS)
    canvas.clickthrough = true
    canvas:MoveToFront()
    layer.canvas = canvas
    layer.staticId, layer.categoryId, layer.dynamicId =
        canvas.staticID, canvas.categoryID, canvas.dynamicID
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

---@param grid any
---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
local function draw(grid, milestoneBySkillId, settings)
    local canvas = layer.canvas
    canvas:SetPos(grid.x, grid.y)
    canvas:SetSize(grid.width, grid.height)
    canvas:Clear()
    local origin = grid.xyGlobal
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local paint = Paint.ForMilestone(milestoneBySkillId[skillId], settings)
        local tile = paint
            and ui.Interfaces:GetComponent(SKILLS_TAB, TILE_GRID, TILE_CATEGORY, skill.tileId)
        if tile then
            local position = tile.xyGlobal
            canvas:AddOutline(
                position.x - origin.x + paint.inset,
                position.y - origin.y + paint.inset,
                tile.width - paint.inset * 2,
                tile.height - paint.inset * 2,
                BORDER_THICKNESS,
                paint.colours[1]
            )
        end
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
local function update(milestoneBySkillId, settings)
    local grid = findGrid()
    if grid == nil then
        layer.canvas = nil
        return
    end
    if not grid.visibleGlobal then
        return
    end
    if not canvasExists() then
        createCanvas()
    end
    if gridChanged(grid) or layer.changed then
        draw(grid, milestoneBySkillId, settings)
        layer.changed = false
    end
end

local function remove()
    if findGrid() ~= nil and canvasExists() then
        layer.canvas:Destroy()
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
function BorderLayer.Update(milestoneBySkillId, settings)
    pcall(update, milestoneBySkillId, settings)
end

function BorderLayer.MarkChanged()
    layer.changed = true
end

function BorderLayer.Remove()
    pcall(remove)
    resetLayer()
end

resetLayer()

return BorderLayer
