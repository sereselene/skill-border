--[[
Draws one tile's border and glow, each as four strips that never overlap, a lit stretch of its border, and one card's fill and edge glow, on a canvas.
]]

local Colour = require("src/core/colour")

local TileDrawing = {}

local GLOW_LINE_THICKNESS = 1
local GLOW_FIRST_ALPHA = 153
local GLOW_LAST_ALPHA = 38
local EDGES_TWICE_ROUND = 8

local glowLineColours = { 0 }

---@param line integer 1 beside the border
---@param glow GlowPaint
local function glowAlpha(line, glow)
    local first = glow.firstAlpha or GLOW_FIRST_ALPHA
    if glow.strength == 1 then
        return first
    end
    local fade = (first - (glow.lastAlpha or GLOW_LAST_ALPHA)) * (line - 1) / (glow.strength - 1)
    return math.floor(first - fade + 0.5)
end

---@param colours integer[] none for nothing, one for a solid strip, left to right for a gradient
local function addStrip(canvas, x, y, width, height, colours)
    local segments = #colours - 1
    if segments == 0 then
        canvas:AddRectangle(x, y, width, height, colours[1])
    end
    for segment = 1, segments do
        local from = x + width * (segment - 1) // segments
        local to = x + width * segment // segments
        canvas:AddGradientH(from, y, to - from, height, colours[segment], colours[segment + 1])
    end
end

---@param thickness integer inward from the outer edge
local function addFrame(canvas, x, y, width, height, thickness, colours)
    addStrip(canvas, x, y, width, thickness, colours)
    addStrip(canvas, x, y + height - thickness, width, thickness, colours)
    local sideTop, sideHeight = y + thickness, height - thickness * 2
    canvas:AddRectangle(x, sideTop, thickness, sideHeight, colours[1])
    canvas:AddRectangle(x + width - thickness, sideTop, thickness, sideHeight, colours[#colours])
end

---@param offset integer pixels from the tile's edge to the frame's outer edge
---@return integer|nil lap pixels clockwise round the frame, the top and bottom taking the corners, nil with no room for it
---@return integer width
---@return integer height
local function frameOf(tile, offset, thickness)
    local width, height = tile.width - offset * 2, tile.height - offset * 2
    if math.min(width, height) < thickness * 2 then
        return nil, width, height
    end
    return (width + height - thickness * 2) * 2, width, height
end

local function addTileFrame(canvas, left, top, tile, offset, thickness, colours)
    local lap, width, height = frameOf(tile, offset, thickness)
    if lap then
        addFrame(canvas, left + offset, top + offset, width, height, thickness, colours)
    end
end

---@param edge integer pixels from the tile's edge to the line just outside the glow
---@param glow GlowPaint|nil
local function addGlow(canvas, left, top, tile, edge, glow)
    if glow == nil then
        return
    end
    for line = 1, glow.strength do
        glowLineColours[1] = Colour.WithAlpha(glow.colour, glowAlpha(line, glow))
        addTileFrame(canvas, left, top, tile, edge + line, GLOW_LINE_THICKNESS, glowLineColours)
    end
end

---@param canvas any
---@param left integer on the canvas
---@param top integer on the canvas
---@param tile any anything with a width and height
---@param paint Paint
function TileDrawing.Draw(canvas, left, top, tile, paint)
    addTileFrame(canvas, left, top, tile, paint.inset, paint.thickness, paint.colours)
    addGlow(canvas, left, top, tile, paint.inset + paint.thickness - 1, paint.glow)
end

---@param tile any anything with a width and height
---@param paint Paint
---@return integer|nil lap pixels clockwise round the border, nil with no room for it
---@return integer width the border's outer width
---@return integer height the border's outer height
function TileDrawing.Lap(tile, paint)
    return frameOf(tile, paint.inset, paint.thickness)
end

---Draws a stretch of the border, clockwise from its top left corner, as up to five rectangles split at the corners.
---@param canvas any
---@param left integer on the canvas
---@param top integer on the canvas
---@param tile any anything with a width and height
---@param paint Paint
---@param start integer pixels round from the top left corner, wrapping either way
---@param length integer pixels, at most a lap
---@param colour integer 0xRRGGBBAA
function TileDrawing.AddStretch(canvas, left, top, tile, paint, start, length, colour)
    local thickness = paint.thickness
    local lap, width, height = frameOf(tile, paint.inset, thickness)
    if lap == nil then
        return
    end
    local x, y, side = left + paint.inset, top + paint.inset, height - thickness * 2
    local right, bottom = x + width - thickness, y + height - thickness
    start = start % lap
    local edgeStart = 0
    for edge = 0, EDGES_TWICE_ROUND - 1 do
        local edgeLength = edge % 2 == 0 and width or side
        local from = math.max(start, edgeStart) - edgeStart
        local pixels = math.min(start + length, edgeStart + edgeLength) - edgeStart - from
        if pixels > 0 then
            local corner = edge % 4
            if corner == 0 then
                canvas:AddRectangle(x + from, y, pixels, thickness, colour)
            elseif corner == 1 then
                canvas:AddRectangle(right, y + thickness + from, thickness, pixels, colour)
            elseif corner == 2 then
                canvas:AddRectangle(x + width - from - pixels, bottom, pixels, thickness, colour)
            else
                canvas:AddRectangle(x, bottom - from - pixels, thickness, pixels, colour)
            end
        end
        edgeStart = edgeStart + edgeLength
    end
end

---@param canvas any
---@param left integer on the canvas
---@param top integer on the canvas
---@param card any anything with a width and height
---@param paint CardPaint
function TileDrawing.DrawCard(canvas, left, top, card, paint)
    addStrip(canvas, left, top, card.width, card.height, paint.colours)
    addGlow(canvas, left, top, card, -1, paint.glow)
end

return TileDrawing
