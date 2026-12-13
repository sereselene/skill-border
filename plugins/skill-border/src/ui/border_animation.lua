--[[
Animates the borders on their own canvas each Logic tick: a pulse fades the canvas, a flow moves each gradient along, a cycle steps through colours and a light runs round over the still look.
]]

local Colour = require("src/core/colour")
local Styles = require("src/data/styles")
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
---@field left integer on the canvas
---@field top integer on the canvas
---@field width integer
---@field height integer
---@field paint Paint its colours rewritten on each flow and cycle tick
---@field loop integer[]|nil 0xRRGGBBAA, a flow's colours ending on the first

---@class BorderAnimationState
---@field canvas any|nil
---@field tiles AnimatedTile[]
---@field kind AnimationKind|nil nil when no tile moves
---@field tick integer Logic ticks

---@type BorderAnimationState
local animation

---@return number opacity 0 to 1
local function opacity()
    if animation.kind ~= PULSE then
        return FULLY_OPAQUE
    end
    local wave = 0.5 + 0.5 * math.cos(2 * math.pi * (animation.tick % PULSE_TICKS) / PULSE_TICKS)
    return PULSE_LOWEST_OPACITY + (1 - PULSE_LOWEST_OPACITY) * wave
end

---@param colours integer[]
---@return integer[] loop a copy ending on the first colour
local function closedLoop(colours)
    local loop = table.move(colours, 1, #colours, 1, {})
    if loop[#loop] ~= loop[1] then
        loop[#loop + 1] = loop[1]
    end
    return loop
end

---@param loop integer[] 0xRRGGBBAA, ending on the first
---@param phase number turns round the loop
---@return integer packed
local function loopColour(loop, phase)
    local steps = #loop - 1
    local position = phase % 1 * steps
    local step = math.min(math.floor(position), steps - 1)
    return Colour.Blend(loop[step + 1], loop[step + 2], position - step)
end

local function fillFlowColours(tile)
    local colours, loop = tile.paint.colours, assert(tile.loop)
    local phase = animation.tick % FLOW_TICKS / FLOW_TICKS
    for edge = 0, FLOW_SEGMENTS do
        colours[edge + 1] = loopColour(loop, edge / FLOW_SEGMENTS - phase)
    end
end

local function fillCycleColour(tile)
    local paint = tile.paint
    local colour = loopColour(assert(paint.cycle), animation.tick % CYCLE_TICKS / CYCLE_TICKS)
    paint.colours[1] = colour
    if paint.glow ~= nil then
        paint.glow.colour = colour
    end
end

---@param look LightLook
local function drawLight(canvas, tile, look)
    local paint = tile.paint
    local lap = TileDrawing.Lap(tile, paint)
    if lap == nil then
        return
    end
    local left, top, light = tile.left, tile.top, assert(paint.light)
    local spacing = look.spacing or lap / assert(look.copies)
    local place = animation.tick % look.ticks * (look.spacing or lap) // look.ticks
    for copy = 0, math.ceil(lap / spacing) - 1 do
        local start = place + math.floor(copy * spacing)
        for index = 1, #look.parts do
            local part = look.parts[index]
            local colour = Colour.WithAlpha(light, part.alpha)
            TileDrawing.AddStretch(canvas, left, top, tile, paint, start, part.length, colour)
            start = start + part.length
        end
    end
end

local function drawTiles()
    local canvas, tiles = animation.canvas, animation.tiles
    local light = Styles.LIGHTS[animation.kind]
    canvas:Clear()
    for index = 1, #tiles do
        local tile = tiles[index]
        if animation.kind == FLOW then
            fillFlowColours(tile)
        elseif animation.kind == CYCLE then
            fillCycleColour(tile)
        end
        TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
        if light then
            drawLight(canvas, tile, light)
        end
    end
end

---@param canvas any placed over the tile grid
---@param tiles AnimatedTile[] all moving the same way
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
