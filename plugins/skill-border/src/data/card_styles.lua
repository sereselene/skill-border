--[[
Every card style as data: what fills the card, and what glows in from its edges. Off has no entry.
Then the Card style and Card animation choices, each card style with the highest card colour it uses.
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

---@type Choice[]
CardStyles.CHOICES = {
    { value = "off", label = "Off", description = "The game's own card.", colours = 0 },
    { value = "solid", label = "Solid", description = "One flat colour.", colours = 1 },
    {
        value = "ombre",
        label = "Ombre",
        description = "A smooth blend of two colours.",
        colours = 2,
    },
    {
        value = "edge",
        label = "Edge",
        description = "The game's card, glowing in from its edges.",
        colours = 1,
    },
}

---@type Choice[]
CardStyles.ANIMATIONS = {
    { value = "none", label = "None", description = "The card stays still." },
    {
        value = "twinkle",
        label = "Twinkle",
        description = "Little white glints sparkle across the card.",
    },
    {
        value = "shimmer",
        label = "Shimmer",
        description = "A bright sheen sweeps across the card every few seconds.",
    },
}

return CardStyles
