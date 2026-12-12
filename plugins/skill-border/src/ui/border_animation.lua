--[[
Animates the borders on the animation canvas each Logic tick: a pulse fades the whole canvas, a flow redraws its tiles with the gradient moved along, and a cycle redraws them in the next colour.
]]

local Colour = require("src/core/colour")
local TileDrawing = require("src/ui/tile_drawing")

local BorderAnimation = {}

local PULSE = "pulse"
local FLOW = "flow"
local CYCLE = "cycle"
local PULSE_TICKS = 100
local PULSE_LOWEST_OPACITY = 0.4
local FLOW_TICKS = 150
local FLOW_SEGMENTS = 12
local CYCLE_TICKS = 200
local FULLY_OPAQUE = 1

---@class AnimatedTile
---@field left integer the tile's left edge on the canvas
---@field top integer the tile's top edge on the canvas
---@field width integer
---@field height integer
---@field paint Paint its colours rewritten on each flow tick
---@field loop integer[]|nil packed 0xRRGGBBAA, a flow's colours in order, ending on the first

---@class BorderAnimationState
---@field canvas any|nil the animation canvas at the last draw
---@field tiles AnimatedTile[]
---@field kind AnimationKind|nil how the tiles move, nil when none do
---@field tick integer Logic ticks animated so far

---@type BorderAnimationState
local animation

---@return number opacity the canvas's opacity at this tick, a smooth wave while pulsing
local function opacity()
    if animation.kind ~= PULSE then
        return FULLY_OPAQUE
    end
    local wave = 0.5 + 0.5 * math.cos(2 * math.pi * (animation.tick % PULSE_TICKS) / PULSE_TICKS)
    return PULSE_LOWEST_OPACITY + (1 - PULSE_LOWEST_OPACITY) * wave
end

---@param colours integer[] a gradient's colours, left to right
---@return integer[] loop the same colours, then back to the first unless they already end on it
local function closedLoop(colours)
    local loop = table.move(colours, 1, #colours, 1, {})
    if loop[#loop] ~= loop[1] then
        loop[#loop + 1] = loop[1]
    end
    return loop
end

---@param loop integer[] packed 0xRRGGBBAA colours in order, ending on the first
---@param phase number how far round the loop, where each whole number is the start
---@return integer packed the colour that far round, blended between its neighbours
local function loopColour(loop, phase)
    local steps = #loop - 1
    local position = phase % 1 * steps
    local step = math.min(math.floor(position), steps - 1)
    return Colour.Blend(loop[step + 1], loop[step + 2], position - step)
end

---@param tile AnimatedTile
local function fillFlowColours(tile)
    local colours, loop = tile.paint.colours, assert(tile.loop)
    local phase = animation.tick % FLOW_TICKS / FLOW_TICKS
    for edge = 0, FLOW_SEGMENTS do
        colours[edge + 1] = loopColour(loop, edge / FLOW_SEGMENTS - phase)
    end
end

---@param tile AnimatedTile
local function fillCycleColour(tile)
    local paint = tile.paint
    local colour = loopColour(assert(paint.cycle), animation.tick % CYCLE_TICKS / CYCLE_TICKS)
    paint.colours[1] = colour
    if paint.glow ~= nil then
        paint.glow.colour = colour
    end
end

local function drawTiles()
    local canvas, tiles = animation.canvas, animation.tiles
    canvas:Clear()
    for index = 1, #tiles do
        local tile = tiles[index]
        if animation.kind == FLOW then
            fillFlowColours(tile)
        elseif animation.kind == CYCLE then
            fillCycleColour(tile)
        end
        TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
    end
end

---@param canvas any the animation canvas, placed over the tile grid
---@param tiles AnimatedTile[] every tile to animate, all moving the same way
function BorderAnimation.Draw(canvas, tiles)
    animation.canvas, animation.tiles = canvas, tiles
    animation.kind = tiles[1] and tiles[1].paint.animation
    if animation.kind == FLOW then
        for _, tile in ipairs(tiles) do
            tile.loop = closedLoop(tile.paint.colours)
        end
    end
    drawTiles()
    canvas.alpha = opacity()
end

function BorderAnimation.Tick()
    if animation.kind == nil then
        return
    end
    animation.tick = animation.tick + 1
    if animation.kind == PULSE then
        animation.canvas.alpha = opacity()
    else
        drawTiles()
    end
end

function BorderAnimation.Reset()
    animation = { tiles = {}, tick = 0 }
end

BorderAnimation.Reset()

return BorderAnimation
