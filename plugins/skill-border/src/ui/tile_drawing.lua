--[[
Draws one tile's border on a canvas from its paint: a solid outline or gradient strips, then any glow.
]]

local Colour = require("src/core/colour")

local TileDrawing = {}

local GLOW_LINE_THICKNESS = 1
local GLOW_DIRECTION = 1
local GLOW_FIRST_ALPHA = 153
local GLOW_LAST_ALPHA = 38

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
---@param tile any anything with the tile's width and height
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
---@param tile any anything with the tile's width and height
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
---@param left integer the tile's left edge on the canvas
---@param top integer the tile's top edge on the canvas
---@param tile any anything with the tile's width and height
---@param paint Paint
function TileDrawing.Draw(canvas, left, top, tile, paint)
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

return TileDrawing
