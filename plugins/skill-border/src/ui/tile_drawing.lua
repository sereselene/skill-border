--[[
Draws one tile's border on a canvas from its paint, then any glow, each as four strips that never overlap.
]]

local Colour = require("src/core/colour")

local TileDrawing = {}

local GLOW_LINE_THICKNESS = 1
local GLOW_DIRECTION = 1
local GLOW_FIRST_ALPHA = 153
local GLOW_LAST_ALPHA = 38

---@type integer[] one glow line's colour, reused so drawing a glow allocates nothing
local glowLineColours = { 0 }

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
---@param x integer the frame's left edge on the canvas
---@param y integer the frame's top edge on the canvas
---@param width integer
---@param height integer
---@param thickness integer how far each strip reaches inward from the frame's outer edge
---@param colours integer[] packed 0xRRGGBBAA, one for a solid frame, left to right for a gradient
local function addFrame(canvas, x, y, width, height, thickness, colours)
    local bottom = y + height - thickness
    local segments = #colours - 1
    if segments == 0 then
        canvas:AddRectangle(x, y, width, thickness, colours[1])
        canvas:AddRectangle(x, bottom, width, thickness, colours[1])
    end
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
---@param left integer the tile's left edge on the canvas
---@param top integer the tile's top edge on the canvas
---@param tile any anything with the tile's width and height
---@param offset integer how far inside the tile's edge the frame's outer edge sits
---@param thickness integer
---@param colours integer[]
local function addTileFrame(canvas, left, top, tile, offset, thickness, colours)
    local width, height = tile.width - offset * 2, tile.height - offset * 2
    addFrame(canvas, left + offset, top + offset, width, height, thickness, colours)
end

---@param canvas any
---@param left integer the tile's left edge on the canvas
---@param top integer the tile's top edge on the canvas
---@param tile any anything with the tile's width and height
---@param paint Paint
function TileDrawing.Draw(canvas, left, top, tile, paint)
    addTileFrame(canvas, left, top, tile, paint.inset, paint.thickness, paint.colours)
    local glow = paint.glow
    if glow == nil then
        return
    end
    local glowEdge = GLOW_DIRECTION > 0 and paint.inset + paint.thickness - 1 or paint.inset
    for line = 1, glow.strength do
        glowLineColours[1] = Colour.WithAlpha(glow.colour, glowAlpha(line, glow.strength))
        local offset = glowEdge + GLOW_DIRECTION * line
        addTileFrame(canvas, left, top, tile, offset, GLOW_LINE_THICKNESS, glowLineColours)
    end
end

return TileDrawing
