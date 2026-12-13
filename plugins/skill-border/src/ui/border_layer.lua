--[[
Draws each skill's card, border and virtual level icon in the Skills tab's card layer, under the game's icons and numbers.
Cards then still borders go on one canvas, redrawn only on a change, card effects on one in front, animated borders on one in front of that,
and each level icon is a sprite in front of all three.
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
local MAIN = 1
local CARD_EFFECTS = 2
local ANIMATION = 3
local CANVAS_COUNT = 3

---@class LayerPart
---@field component any
---@field staticId integer
---@field categoryId integer
---@field dynamicId integer

---@class BorderLayerState
---@field canvases LayerPart[] main, card effects and animation, back to front, none until the Skills tab is loaded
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
    layer = { changed = true, boostedBySkillId = {}, canvases = {}, iconByTileId = {}, ticks = 0 }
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

---@param parts table<any, LayerPart>
local function forget(parts)
    for key in pairs(parts) do
        parts[key] = nil
    end
end

local function forgetParts()
    forget(layer.canvases)
    forget(layer.iconByTileId)
end

---@param parts table<any, LayerPart>
local function destroyAll(parts)
    for _, part in pairs(parts) do
        destroy(part)
    end
end

local function destroyParts()
    destroyAll(layer.canvases)
    destroyAll(layer.iconByTileId)
    forgetParts()
end

local function canvasesExist()
    for index = 1, CANVAS_COUNT do
        if not exists(layer.canvases[index]) then
            return false
        end
    end
    return true
end

local function createCanvases()
    destroyParts()
    for index = 1, CANVAS_COUNT do
        layer.canvases[index] = newPart(ui.Canvas)
    end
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
    icon.component.sprite = spriteId
    icon.component:SetPos(grid.x + cardLeft + left, grid.y + cardTop + top)
end

---@param paint Paint
---@param cards AnimatedTile[] added to when the card animates
local function drawCard(canvas, origin, card, paint, cards)
    local left, top = placeOf(card, origin)
    if paint.card then
        TileDrawing.DrawCard(canvas, left, top, card, paint.card)
    end
    if paint.cardAnimation then
        local width, height = card.width, card.height
        cards[#cards + 1] =
            { left = left, top = top, width = width, height = height, paint = paint }
    end
end

---@param paint Paint|nil
---@param cards AnimatedTile[] added to when the card animates
---@return AnimatedTile|nil tile where the skill's border goes, nil for none
local function drawSkill(canvas, grid, tileId, paint, cards)
    local card = paint and SkillsTab.FindTilePart(SkillsTab.CARD_LAYER, tileId)
    placeIcon(grid, tileId, card, paint and paint.icon)
    local tile = paint and SkillsTab.FindTilePart(SkillsTab.TILE_GRID, tileId)
    if not (paint and tile) then
        return nil
    end
    local origin = grid.xyGlobal
    if card then
        drawCard(canvas, origin, card, paint, cards)
    end
    local left, top = placeOf(tile, origin)
    return { left = left, top = top, width = tile.width, height = tile.height, paint = paint }
end

local function draw(grid, milestoneBySkillId, settings)
    local canvases = layer.canvases
    for _, part in ipairs(canvases) do
        place(part.component, grid)
    end
    local canvas = canvases[MAIN].component
    canvas:Clear()
    local stillTiles, animatedTiles, animatedCards = {}, {}, {}
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local paint = Paint.ForMilestone(
            milestoneBySkillId[skillId],
            settings,
            skill.category,
            layer.boostedBySkillId[skillId]
        )
        local tile = drawSkill(canvas, grid, skill.tileId, paint, animatedCards)
        if tile then
            table.insert(tile.paint.animation and animatedTiles or stillTiles, tile)
        end
    end
    for _, tile in ipairs(stillTiles) do
        TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
    end
    BorderAnimation.Draw(
        canvases[ANIMATION].component,
        animatedTiles,
        canvases[CARD_EFFECTS].component,
        animatedCards
    )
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
    for _, canvas in ipairs(layer.canvases) do
        canvas.component:MoveToFront()
    end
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
    if not canvasesExist() then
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
