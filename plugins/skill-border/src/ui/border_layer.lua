--[[
Draws each skill's border on one canvas over the Skills tab's tiles, redrawing only when something changes.
]]

local Colour = require("src/core/colour")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local Skills = require("src/data/skills")

local BorderLayer = {}

local SKILLS_TAB = 1466
local TAB_PARENT = 1
local TILE_GRID = 7
local TILE_CATEGORY = 0
local GLOW_LINE_THICKNESS = 1
local GLOW_DIRECTION = 1
local GLOW_FIRST_ALPHA = 153
local GLOW_LAST_ALPHA = 38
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

---@param line integer which glow line, 1 beside the border
---@param strength integer how many glow lines there are
---@return integer alpha fading from the first line to the last
local function glowAlpha(line, strength)
    if strength == 1 then
        return GLOW_FIRST_ALPHA
    end
    local fade = (GLOW_FIRST_ALPHA - GLOW_LAST_ALPHA) * (line - 1) / (strength - 1)
    return math.floor(GLOW_FIRST_ALPHA - fade + 0.5)
end

---@param canvas any
---@param left integer the tile's left edge on the canvas
---@param top integer the tile's top edge on the canvas
---@param tile any
---@param offset integer how far inside the tile's edge the outline's outer edge sits
---@param thickness integer how far the outline reaches inward from its outer edge
---@param colour integer packed 0xRRGGBBAA
local function addOutline(canvas, left, top, tile, offset, thickness, colour)
    canvas:AddOutline(
        left + offset,
        top + offset,
        tile.width - offset * 2,
        tile.height - offset * 2,
        thickness,
        colour
    )
end

---@param canvas any
---@param left integer the tile's left edge on the canvas
---@param top integer the tile's top edge on the canvas
---@param tile any
---@param paint Paint
local function addGradientBorder(canvas, left, top, tile, paint)
    local colours, thickness = paint.colours, paint.thickness
    local x, y = left + paint.inset, top + paint.inset
    local width, height = tile.width - paint.inset * 2, tile.height - paint.inset * 2
    local bottom = y + height - thickness
    local segments = #colours - 1
    for segment = 1, segments do
        local from = x + width * (segment - 1) // segments
        local to = x + width * segment // segments
        local first, last = colours[segment], colours[segment + 1]
        canvas:AddGradientH(from, y, to - from, thickness, first, last)
        canvas:AddGradientH(from, bottom, to - from, thickness, first, last)
    end
    local sideTop, sideHeight = y + thickness, height - thickness * 2
    canvas:AddRectangle(x, sideTop, thickness, sideHeight, colours[1])
    canvas:AddRectangle(x + width - thickness, sideTop, thickness, sideHeight, colours[#colours])
end

---@param canvas any
---@param tile any
---@param origin any the tile grid's global position
---@param paint Paint
local function drawTile(canvas, tile, origin, paint)
    local position = tile.xyGlobal
    local left, top = position.x - origin.x, position.y - origin.y
    if paint.fill == "gradient" then
        addGradientBorder(canvas, left, top, tile, paint)
    else
        addOutline(canvas, left, top, tile, paint.inset, paint.thickness, paint.colours[1])
    end
    local glow = paint.glow
    if glow == nil then
        return
    end
    local glowEdge = GLOW_DIRECTION > 0 and paint.inset + paint.thickness - 1 or paint.inset
    for line = 1, glow.strength do
        local offset = glowEdge + GLOW_DIRECTION * line
        local colour = Colour.WithAlpha(glow.colour, glowAlpha(line, glow.strength))
        addOutline(canvas, left, top, tile, offset, GLOW_LINE_THICKNESS, colour)
    end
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
            drawTile(canvas, tile, origin, paint)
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
    Safe.Call(update, milestoneBySkillId, settings)
end

function BorderLayer.MarkChanged()
    layer.changed = true
end

function BorderLayer.Remove()
    Safe.Call(remove)
    resetLayer()
end

resetLayer()

return BorderLayer
