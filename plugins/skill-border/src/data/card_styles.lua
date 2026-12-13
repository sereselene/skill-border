--[[
Every card style as data: what fills the card, and what glows in from its edges. Off has no entry.
]]

---@alias CardStyleId "off"|"solid"|"ombre"|"edge"
---@alias CardAnimationKind "twinkle"|"shimmer"

---@class CardLook
---@field colours ColourRef[] none for no fill, one for a solid fill, two for a gradient
---@field glow GlowLook|nil drawn inward from the card's edge, under the border

local CardStyles = {}

local CARD_COLOUR = { from = "cardColours" }
local CARD_COLOUR_2 = { from = "cardColours2" }

---@type table<CardStyleId, CardLook>
CardStyles.BY_ID = {
    solid = { colours = { CARD_COLOUR } },
    ombre = { colours = { CARD_COLOUR, CARD_COLOUR_2 } },
    edge = {
        colours = {},
        glow = { colour = CARD_COLOUR, strength = 8, firstAlpha = 255, lastAlpha = 64 },
    },
}

return CardStyles
