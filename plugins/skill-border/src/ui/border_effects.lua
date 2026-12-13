--[[
What each animation draws on a tile at a Logic tick, besides the still look: Charge's border drawn round, a running light, Twinkle's glints and Shimmer's sheen.
Twinkle and Shimmer on a card share the glints' timing and places and the sheen's sweep, drawn inside the border.
]]

local Colour = require("src/core/colour")
local Styles = require("src/data/styles")
local TileDrawing = require("src/ui/tile_drawing")

local CHARGE = Styles.CHARGE
local TWINKLE = Styles.TWINKLE
local SHIMMER = Styles.SHIMMER
local OPAQUE_ALPHA = 255
local WHITE = 0xffffffff
local GLINT_REACH = TWINKLE.pixels // 2
local PLUS = { { 0, 0 }, { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local GLINT_HASH_MULTIPLIERS = { 73856093, 19349663, 83492791, 2654435761 }
local GLINT_HASH_MIX = 0x9E3779B97F4A7C15
local GLINT_HASH_SHIFT = 32
local SHEEN_HALF_WIDTH = SHIMMER.width // 2

---@alias TileEffect fun(canvas: any, tile: AnimatedTile, tick: integer)

---@type TileEffect
local function drawCharge(canvas, tile, tick)
    local paint = tile.paint
    local lap = TileDrawing.Lap(tile, paint)
    if lap == nil then
        return
    end
    local left, top, colour = tile.left, tile.top, paint.colours[1]
    local fadeTicks = CHARGE.fadeTo - CHARGE.fadeFrom
    tick = tick % CHARGE.ticks
    local length = math.min(lap * tick // CHARGE.fullAt, lap)
    local alpha = OPAQUE_ALPHA * math.min(CHARGE.fadeTo - tick, fadeTicks) // fadeTicks
    local frame = Colour.WithAlpha(colour, CHARGE.frameAlpha)
    local stretch = Colour.WithAlpha(colour, alpha)
    TileDrawing.AddStretch(canvas, left, top, tile, paint, 0, lap, frame)
    TileDrawing.AddStretch(canvas, left, top, tile, paint, 0, length, stretch)
end

---@type TileEffect
local function drawLight(canvas, tile, tick)
    local paint = tile.paint
    local lap = TileDrawing.Lap(tile, paint)
    if lap == nil then
        return
    end
    local look = Styles.LIGHTS[paint.animation]
    local left, top, light = tile.left, tile.top, assert(paint.light)
    local spacing = look.spacing or lap / assert(look.copies)
    local place = tick % look.ticks * (look.spacing or lap) // look.ticks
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

---@param from integer where the rise starts
---@param peak integer where it reaches peakAlpha
---@param to integer where the fall ends
---@return integer alpha rising and falling in whole steps, 0 outside from to to
local function rampAlpha(at, from, peak, to, peakAlpha)
    local rising = peakAlpha * (at - from) // (peak - from)
    local falling = peakAlpha * (to - at) // (to - peak)
    return math.max(0, math.min(rising, falling))
end

---@param life integer how many lives the glint has had before this one
---@return integer hash 0 or more, the same for the same tile, glint and life
local function glintHash(tile, glint, life)
    local by = GLINT_HASH_MULTIPLIERS
    local hash = tile.left * by[1] ~ tile.top * by[2] ~ glint * by[3] ~ life * by[4]
    return hash * GLINT_HASH_MIX >> GLINT_HASH_SHIFT
end

---@alias AddGlint fun(canvas: any, tile: AnimatedTile, hash: integer, alpha: integer)

---@param addGlint AddGlint draws one glint where its hash puts it, the middle at alpha
local function drawGlints(canvas, tile, tick, addGlint)
    local life = TWINKLE.life
    for glint = 0, TWINKLE.glints - 1 do
        local age = tick + glint * life // TWINKLE.glints
        local alpha =
            rampAlpha(age % life, TWINKLE.risesFrom, TWINKLE.peaksAt, TWINKLE.goneBy, OPAQUE_ALPHA)
        if alpha > 0 then
            addGlint(canvas, tile, glintHash(tile, glint, age // life), alpha)
        end
    end
end

---@type AddGlint
local function addBorderGlint(canvas, tile, hash, alpha)
    local left, top, paint = tile.left, tile.top, tile.paint
    local start = hash % assert(TileDrawing.Lap(tile, paint))
    for pixel = 0, TWINKLE.pixels - 1 do
        local colour = Colour.WithAlpha(WHITE, pixel == GLINT_REACH and alpha or alpha // 2)
        TileDrawing.AddStretch(canvas, left, top, tile, paint, start + pixel, 1, colour)
    end
end

---@type TileEffect
local function drawTwinkle(canvas, tile, tick)
    if TileDrawing.Lap(tile, tile.paint) then
        drawGlints(canvas, tile, tick, addBorderGlint)
    end
end

---@return integer x the card's inside, within its border
---@return integer y
---@return integer width
---@return integer height
local function insideOf(card)
    local edge = card.paint.inset + card.paint.thickness
    return card.left + edge, card.top + edge, card.width - edge * 2, card.height - edge * 2
end

---@type AddGlint
local function addCardGlint(canvas, card, hash, alpha)
    local x, y, width, height = insideOf(card)
    local across, down = width - GLINT_REACH * 2, height - GLINT_REACH * 2
    x, y = x + GLINT_REACH + hash % across, y + GLINT_REACH + hash // across % down
    for index = 1, #PLUS do
        local colour = Colour.WithAlpha(WHITE, index == 1 and alpha or alpha // 2)
        canvas:AddRectangle(x + PLUS[index][1], y + PLUS[index][2], 1, 1, colour)
    end
end

---@type TileEffect
local function drawCardTwinkle(canvas, card, tick)
    local _, _, width, height = insideOf(card)
    if math.min(width, height) >= TWINKLE.pixels then
        drawGlints(canvas, card, tick, addCardGlint)
    end
end

---@param sheenLeft integer the sheen's left edge on x's row
---@return integer alpha of the sheen at x
local function sheenAlpha(x, sheenLeft)
    local peak = sheenLeft + SHEEN_HALF_WIDTH
    return rampAlpha(x, sheenLeft, peak, peak + SHEEN_HALF_WIDTH, SHIMMER.peakAlpha)
end

---@param place integer the sheen's left edge on the tile's top row
---@return integer sheenLeft its left edge on the row
local function sheenLeftOn(row, tile, place)
    return place + (row - tile.top) // SHIMMER.rowsPerPixel
end

---@return integer place the sheen's left edge on the tile's top row, off the tile at the sweep's start and end
local function sheenPlace(tile, tick)
    local slant = (tile.height - 1) // SHIMMER.rowsPerPixel
    local first, last = tile.left - SHIMMER.width - slant, tile.left + tile.width
    return first + (last - first) * (tick % SHIMMER.ticks) // SHIMMER.sweepTicks
end

---@param height integer rows, all on one step of the slant
local function addSheenAcross(canvas, tile, place, x, y, width, height)
    local sheenLeft = sheenLeftOn(y + height // 2, tile, place)
    for half = 0, 1 do
        local from = math.max(x, sheenLeft + half * SHEEN_HALF_WIDTH)
        local to = math.min(x + width, sheenLeft + (half + 1) * SHEEN_HALF_WIDTH)
        if from < to then
            local fromColour = Colour.WithAlpha(WHITE, sheenAlpha(from, sheenLeft))
            local toColour = Colour.WithAlpha(WHITE, sheenAlpha(to, sheenLeft))
            canvas:AddGradientH(from, y, to - from, height, fromColour, toColour)
        end
    end
end

local function addSheenDown(canvas, tile, place, x, y, thickness, height)
    local column = x + thickness // 2
    local from = tile.top + (column - SHIMMER.width + 1 - place) * SHIMMER.rowsPerPixel
    local to = tile.top + (column - place + 1) * SHIMMER.rowsPerPixel
    from, to = math.max(y, from), math.min(y + height, to)
    local alpha = sheenAlpha(column, sheenLeftOn(y + height // 2, tile, place))
    if from < to and alpha > 0 then
        canvas:AddRectangle(x, from, thickness, to - from, Colour.WithAlpha(WHITE, alpha))
    end
end

---@type TileEffect
local function drawShimmer(canvas, tile, tick)
    local paint = tile.paint
    local lap, width, height = TileDrawing.Lap(tile, paint)
    if lap == nil then
        return
    end
    local place, thickness = sheenPlace(tile, tick), paint.thickness
    local x, y = tile.left + paint.inset, tile.top + paint.inset
    local sideTop, side = y + thickness, height - thickness * 2
    addSheenAcross(canvas, tile, place, x, y, width, thickness)
    addSheenAcross(canvas, tile, place, x, y + height - thickness, width, thickness)
    addSheenDown(canvas, tile, place, x, sideTop, thickness, side)
    addSheenDown(canvas, tile, place, x + width - thickness, sideTop, thickness, side)
end

---@type TileEffect
local function drawCardShimmer(canvas, card, tick)
    local x, y, width, height = insideOf(card)
    local place, bottom = sheenPlace(card, tick), y + height
    local rows = SHIMMER.rowsPerPixel
    for row = y - (y - card.top) % rows, bottom - 1, rows do
        local top, below = math.max(row, y), math.min(row + rows, bottom)
        addSheenAcross(canvas, card, place, x, top, width, below - top)
    end
end

---@class BorderEffects
---@field ON_BORDER table<AnimationKind, TileEffect>
---@field ON_CARD table<CardAnimationKind, TileEffect> each drawn inside the border
local BorderEffects = {
    ON_BORDER = { charge = drawCharge, twinkle = drawTwinkle, shimmer = drawShimmer },
    ON_CARD = { twinkle = drawCardTwinkle, shimmer = drawCardShimmer },
}
for kind in pairs(Styles.LIGHTS) do
    BorderEffects.ON_BORDER[kind] = drawLight
end

return BorderEffects
