--[[
Animates the borders on their own canvas each Logic tick: a pulse fades the canvas, a flow moves each gradient along and a cycle steps through colours.
Charge draws the border round, Breathe grows and shrinks the glow, and a light runs round over the still look.
]]

local Colour = require("src/core/colour")
local Styles = require("src/data/styles")
local TileDrawing = require("src/ui/tile_drawing")

local BorderAnimation = {}

local PULSE = "pulse"
local FLOW = "flow"
local CHARGE = "charge"
local BREATHE = "breathe"
local PULSE_TICKS = 100
local PULSE_LOWEST_OPACITY = 0.4
local FLOW_TICKS = 150
local FLOW_SEGMENTS = 12
local CHARGE_TICKS = 150
local CHARGE_FRAME_ALPHA = 64
local CHARGE_FULL_AT = 82
local CHARGE_FADE_FROM = 120
local CHARGE_FADE_TO = 149
local BREATHE_TICKS = 120
local BREATHE_FEWEST_LINES = 1
local BREATHE_MOST_LINES = 6
local FULLY_OPAQUE = 1
local OPAQUE_ALPHA = 255

---@class AnimatedTile
---@field left integer on the canvas
---@field top integer on the canvas
---@field width integer
---@field height integer
---@field paint Paint its colours rewritten on each flow and cycle tick, and its glow's strength on each Breathe tick
---@field loop integer[]|nil 0xRRGGBBAA, a flow's colours ending on the first

---@class BorderAnimationState
---@field canvas any|nil
---@field tiles AnimatedTile[]
---@field kind AnimationKind|nil nil when no tile moves
---@field tick integer Logic ticks

---@type BorderAnimationState
local animation

---@param ticks integer a lap
---@return number wave 1 at the lap's start and end, 0 halfway, along a cosine
local function wave(ticks)
    return 0.5 + 0.5 * math.cos(2 * math.pi * (animation.tick % ticks) / ticks)
end

---@return number opacity 0 to 1
local function opacity()
    if animation.kind ~= PULSE then
        return FULLY_OPAQUE
    end
    return PULSE_LOWEST_OPACITY + (1 - PULSE_LOWEST_OPACITY) * wave(PULSE_TICKS)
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

---@param ticks integer to go round the cycle once
local function fillCycleColour(tile, ticks)
    local paint = tile.paint
    local colour = loopColour(assert(paint.cycle), animation.tick % ticks / ticks)
    paint.colours[1] = colour
    if paint.glow ~= nil then
        paint.glow.colour = colour
    end
end

local function fillBreathingGlow(tile)
    local lines = BREATHE_MOST_LINES
        - (BREATHE_MOST_LINES - BREATHE_FEWEST_LINES) * wave(BREATHE_TICKS)
    assert(tile.paint.glow).strength = math.floor(lines + 0.5)
end

local function drawCharge(canvas, tile)
    local paint = tile.paint
    local lap = TileDrawing.Lap(tile, paint)
    if lap == nil then
        return
    end
    local left, top, colour = tile.left, tile.top, paint.colours[1]
    local tick, fadeTicks = animation.tick % CHARGE_TICKS, CHARGE_FADE_TO - CHARGE_FADE_FROM
    local length = math.min(lap * tick // CHARGE_FULL_AT, lap)
    local alpha = OPAQUE_ALPHA * math.min(CHARGE_FADE_TO - tick, fadeTicks) // fadeTicks
    local frame = Colour.WithAlpha(colour, CHARGE_FRAME_ALPHA)
    local stretch = Colour.WithAlpha(colour, alpha)
    TileDrawing.AddStretch(canvas, left, top, tile, paint, 0, lap, frame)
    TileDrawing.AddStretch(canvas, left, top, tile, paint, 0, length, stretch)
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
    local canvas, tiles, kind = animation.canvas, animation.tiles, animation.kind
    local cycle, light = Styles.CYCLES[kind], Styles.LIGHTS[kind]
    canvas:Clear()
    for index = 1, #tiles do
        local tile = tiles[index]
        if kind == FLOW then
            fillFlowColours(tile)
        elseif cycle then
            fillCycleColour(tile, cycle.ticks)
        elseif kind == BREATHE then
            fillBreathingGlow(tile)
        end
        if kind == CHARGE then
            drawCharge(canvas, tile)
        else
            TileDrawing.Draw(canvas, tile.left, tile.top, tile, tile.paint)
        end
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
