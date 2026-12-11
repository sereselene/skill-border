--[[
Animates the borders on the animation canvas each Logic tick: a pulse fades the whole canvas, and a flow redraws its tiles with the gradient moved along.
]]

local Colour = require("src/core/colour")
local TileDrawing = require("src/ui/tile_drawing")

local BorderAnimation = {}

local PULSE = "pulse"
local FLOW = "flow"
local PULSE_TICKS = 100
local PULSE_LOWEST_OPACITY = 0.4
local FLOW_TICKS = 150
local FLOW_SEGMENTS = 12
local FULLY_OPAQUE = 1

---@class AnimatedTile
---@field left integer the tile's left edge on the canvas
---@field top integer the tile's top edge on the canvas
---@field width integer
---@field height integer
---@field paint Paint its colours rewritten on each flow tick
---@field start integer packed 0xRRGGBBAA, where a flow's loop starts and ends
---@field finish integer|nil packed 0xRRGGBBAA, halfway round a flow's loop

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

---@param tile AnimatedTile
local function fillFlowColours(tile)
    local colours = tile.paint.colours
    local phase = animation.tick % FLOW_TICKS / FLOW_TICKS
    for edge = 0, FLOW_SEGMENTS do
        local position = (edge / FLOW_SEGMENTS - phase) % 1
        colours[edge + 1] = Colour.Blend(tile.start, tile.finish, 1 - math.abs(1 - 2 * position))
    end
end

local function drawTiles()
    local canvas, tiles = animation.canvas, animation.tiles
    canvas:Clear()
    for index = 1, #tiles do
        local tile = tiles[index]
        if animation.kind == FLOW then
            fillFlowColours(tile)
        end
        TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
    end
end

---@param canvas any the animation canvas, placed over the tile grid
---@param tiles AnimatedTile[] every tile to animate, all moving the same way
function BorderAnimation.Draw(canvas, tiles)
    animation.canvas, animation.tiles = canvas, tiles
    animation.kind = tiles[1] and tiles[1].paint.animation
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
