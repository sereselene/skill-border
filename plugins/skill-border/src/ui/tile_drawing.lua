--[[
Draws one tile's border and glow, each as four strips that never overlap, and one card's fill and edge glow, on a canvas.
]]

local Colour = require("src/core/colour")

local TileDrawing = {}

local GLOW_LINE_THICKNESS = 1
local GLOW_FIRST_ALPHA = 153
local GLOW_LAST_ALPHA = 38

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
local function addTileFrame(canvas, left, top, tile, offset, thickness, colours)
    local width, height = tile.width - offset * 2, tile.height - offset * 2
    addFrame(canvas, left + offset, top + offset, width, height, thickness, colours)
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

---@param canvas any
---@param left integer on the canvas
---@param top integer on the canvas
---@param card any anything with a width and height
---@param paint Paint one with a card, whose edge glow starts just inside its border and any border glow
function TileDrawing.DrawCard(canvas, left, top, card, paint)
    local cardPaint = assert(paint.card)
    local edge = paint.inset + paint.thickness - 1 + (paint.glow and paint.glow.strength or 0)
    addStrip(canvas, left, top, card.width, card.height, cardPaint.colours)
    addGlow(canvas, left, top, card, edge, cardPaint.glow)
end

return TileDrawing
