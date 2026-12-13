--[[
Draws each skill's card and border in the Skills tab's card layer, under the game's icons and numbers, and places its level icon in front.
Cards then still borders go on one canvas, redrawn only on a change, card effects on one in front, animated borders on one in front of that.
]]

local BorderAnimation = require("src/ui/border_animation")
local LevelIconSprites = require("src/ui/level_icon_sprites")
local Paint = require("src/core/paint")
local Safe = require("src/core/safe")
local SkillXp = require("src/core/skill_xp")
local Skills = require("src/data/skills")
local SkillsTab = require("src/ui/skills_tab")
local TileDrawing = require("src/ui/tile_drawing")

local BorderLayer = {}

local CHECK_TICKS = 25
local MAIN = 1
local CARD_EFFECTS = 2
local ANIMATION = 3
local CANVAS_COUNT = 3
local GRID_FIELDS = { "x", "y", "width", "height", "scrollX", "scrollY" }

---@class BorderLayerState
---@field canvases LayerPart[] main, card effects and animation, back to front, none until the Skills tab is loaded
---@field grid table<string, number> the tile grid's GRID_FIELDS at the last check
---@field changed boolean since the last draw
---@field boostedBySkillId table<integer, boolean> at the last check
---@field ticks integer Logic ticks since the last check

---@type BorderLayerState
local layer

local function resetLayer()
    layer = { changed = true, boostedBySkillId = {}, canvases = {}, grid = {}, ticks = 0 }
    LevelIconSprites.ForgetAll()
end

local function destroyParts()
    SkillsTab.DestroyAll(layer.canvases)
    LevelIconSprites.DestroyAll()
end

local function canvasesExist()
    for index = 1, CANVAS_COUNT do
        if not SkillsTab.Exists(layer.canvases[index]) then
            return false
        end
    end
    return true
end

local function gridChanged(grid)
    local changed = false
    for _, field in ipairs(GRID_FIELDS) do
        local value = grid[field]
        changed = changed or value ~= layer.grid[field]
        layer.grid[field] = value
    end
    return changed
end

---@param cards AnimatedTile[] added to when the card animates
local function drawCard(canvas, origin, card, paint, cards)
    local left, top = SkillsTab.PlaceOf(card, origin)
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
    LevelIconSprites.Place(grid, tileId, card, paint and paint.icon)
    local tile = paint and SkillsTab.FindTilePart(SkillsTab.TILE_GRID, tileId)
    if not (paint and tile) then
        return nil
    end
    local origin = grid.xyGlobal
    if card then
        drawCard(canvas, origin, card, paint, cards)
    end
    local left, top = SkillsTab.PlaceOf(tile, origin)
    return { left = left, top = top, width = tile.width, height = tile.height, paint = paint }
end

local function draw(grid, milestoneBySkillId, settings)
    local canvases = layer.canvases
    for _, part in ipairs(canvases) do
        part.component:SetPos(grid.x, grid.y)
        part.component:SetSize(grid.width, grid.height)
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

local function check()
    layer.ticks = layer.ticks + 1
    if layer.ticks < CHECK_TICKS then
        return
    end
    layer.ticks = 0
    for _, canvas in ipairs(layer.canvases) do
        canvas.component:MoveToFront()
    end
    LevelIconSprites.MoveToFront()
    for skillId in pairs(Skills.BY_SKILL_ID) do
        local boosted = SkillXp.BoostedOrDrained(skillId)
        if boosted ~= (layer.boostedBySkillId[skillId] == true) then
            layer.boostedBySkillId[skillId] = boosted
            layer.changed = true
        end
    end
end

local function update(milestoneBySkillId, settings)
    local grid = SkillsTab.FindGrid()
    if grid == nil then
        SkillsTab.Forget(layer.canvases)
        LevelIconSprites.ForgetAll()
        return
    end
    if not grid.visibleGlobal then
        return
    end
    if not canvasesExist() then
        destroyParts()
        for index = 1, CANVAS_COUNT do
            layer.canvases[index] = SkillsTab.NewPart(ui.Canvas)
        end
        layer.changed = true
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
