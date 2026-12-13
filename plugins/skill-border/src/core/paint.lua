--[[
Turns a skill's milestone and category and the settings into the border, light, card and icon to draw, using only the style data.
]]

local CardStyles = require("src/data/card_styles")
local ClientIds = require("src/core/client_ids")
local Colour = require("src/core/colour")
local LevelIcons = require("src/data/level_icons")
local Milestones = require("src/core/milestones")
local Styles = require("src/data/styles")

---@class GlowPaint
---@field colour integer 0xRRGGBBAA
---@field strength integer lines
---@field firstAlpha integer|nil
---@field lastAlpha integer|nil

---@class Paint
---@field fill FillKind
---@field colours integer[] 0xRRGGBBAA, one for a solid fill, left to right for a gradient
---@field glow GlowPaint|nil
---@field inset integer pixels from the tile's edge
---@field thickness integer pixels
---@field animation AnimationKind|nil nil when the border stays still
---@field cycle integer[]|nil 0xRRGGBBAA, the colours a cycle blends through, ending on the first
---@field light integer|nil 0xRRGGBBAA, colour 2 for a running light
---@field card CardPaint|nil nil for Off, or while boosted or drained
---@field cardAnimation CardAnimationKind|nil nil when the card stays still, whatever its style
---@field icon integer|nil the virtual level icon's sprite id

---@class CardPaint
---@field colours integer[] 0xRRGGBBAA, none for no fill, one for a solid fill, two for a gradient
---@field glow GlowPaint|nil drawn inward from the card's edge, under the border

local Paint = {}

local FLOW = "flow"
local CYCLE = "cycle"
local DEFAULT = "default"
local COLOUR_PULSE = "colourPulse"
local SOLID = "solid"
local GRADIENT = "gradient"
local CHARGE = "charge"
local BREATHE = "breathe"
local NONE = "none"
local COLOUR_1 = { { from = "milestoneColours" } }
local BREATHING_GLOW = { colour = COLOUR_1[1], strength = 1, firstAlpha = 255, lastAlpha = 64 }
local LIGHT_SOURCE = "milestoneColours2"
local BY_CATEGORY = "category"
local CATEGORY_SOURCES = {
    milestoneColours = "categoryColours",
    milestoneColours2 = "categoryColours2",
    milestoneColours3 = "categoryColours3",
    cardColours = "categoryCardColours",
    cardColours2 = "categoryCardColours2",
}
local ICON_SETTING_BY_MILESTONE =
    { ["120"] = "maxLevelIcon", ["150"] = "maxLevelIcon", ["200m"] = "maxXpIcon" }

---@type table<string, table<LevelIconId, integer>> by icon setting, each sprite id the client has
local SPRITE_IDS = { maxLevelIcon = {}, maxXpIcon = {} }
for _, icon in ipairs(LevelIcons.ICONS) do
    for setting, spriteIds in pairs(SPRITE_IDS) do
        spriteIds[icon.id] = ClientIds.Find("Sprite", icon[setting])
    end
end

---@param source string a milestone or card colour setting's name
---@return integer rgb 0xRRGGBB, the category's when colouring by category
local function savedColour(settings, source, milestone, category)
    if settings.colourBy == BY_CATEGORY then
        return settings[CATEGORY_SOURCES[source]][category]
    end
    return settings[source][milestone]
end

---@param reference ColourRef
local function resolve(settings, milestone, category, reference)
    return Colour.Opaque(
        reference.rgb or savedColour(settings, reference.from, milestone, category)
    )
end

---@param style Style
---@param look MilestoneLook
---@return AnimationKind|nil animation nil when the border stays still
local function animationFor(style, look, settings, milestone)
    if not settings.milestonesAnimated[milestone] then
        return nil
    end
    if settings.animation == COLOUR_PULSE then
        return CYCLE
    end
    if settings.animation ~= DEFAULT then
        return settings.animation
    end
    if style.animation == FLOW and look.fill ~= GRADIENT then
        return nil
    end
    return style.animation
end

---@return integer|nil light nil unless a light runs round
local function lightFor(settings, milestone, category, animation)
    return Styles.LIGHTS[animation]
        and Colour.Opaque(savedColour(settings, LIGHT_SOURCE, milestone, category))
end

---@param look MilestoneLook
---@param animation AnimationKind|nil
---@return FillKind fill
---@return ColourRef[] references only colour 1 for a cycle or Charge
---@return GlowLook|nil glow the breathing one for Breathe, none for Charge
---@return ColourRef|nil glowReference colour 1 for a cycle, nil for the glow's own colour
local function fillFor(look, animation)
    if animation == BREATHE then
        return look.fill, look.colours, BREATHING_GLOW
    elseif animation == CHARGE then
        return SOLID, COLOUR_1
    elseif Styles.CYCLES[animation] then
        return SOLID, COLOUR_1, look.glow, COLOUR_1[1]
    end
    return look.fill, look.colours, look.glow
end

---@param references ColourRef[]
---@return integer[]
local function coloursFor(settings, milestone, category, references)
    local colours = {}
    for index, reference in ipairs(references) do
        colours[index] = resolve(settings, milestone, category, reference)
    end
    return colours
end

---@return integer[]|nil cycle 0xRRGGBBAA, nil unless cycling
local function cycleFor(settings, milestone, category, animation)
    local cycle = Styles.CYCLES[animation]
    return cycle and coloursFor(settings, milestone, category, cycle.colours)
end

---@param glow GlowLook|nil
---@param reference ColourRef|nil nil for the glow's own colour
---@return GlowPaint|nil
local function glowFor(settings, milestone, category, glow, reference)
    return glow
        and {
            colour = resolve(settings, milestone, category, reference or glow.colour),
            strength = glow.strength,
            firstAlpha = glow.firstAlpha,
            lastAlpha = glow.lastAlpha,
        }
end

---@return CardPaint|nil
local function cardFor(settings, milestone, category, boostedOrDrained)
    local look = CardStyles.BY_ID[settings.cardStyle]
    if look == nil or boostedOrDrained then
        return nil
    end
    return {
        colours = coloursFor(settings, milestone, category, look.colours),
        glow = glowFor(settings, milestone, category, look.glow),
    }
end

---@return CardAnimationKind|nil
local function cardAnimationFor(settings, milestone, boostedOrDrained)
    local kind = settings.cardAnimation
    if kind == NONE or boostedOrDrained or not settings.milestonesAnimated[milestone] then
        return nil
    end
    return kind
end

---@param milestone MilestoneId the shown one
---@return integer|nil spriteId nil for no icon, Invention's 120 not being its max level
local function iconFor(settings, milestone, category)
    local setting = ICON_SETTING_BY_MILESTONE[milestone]
    if setting == nil or (milestone == "120" and category == "elite") then
        return nil
    end
    return SPRITE_IDS[setting][settings[setting]]
end

---@param milestone MilestoneId|nil the highest reached, painted as the highest ticked at or below it
---@param settings Settings
---@param category CategoryId
---@param boostedOrDrained boolean|nil
---@return Paint|nil paint nil when the skill gets no border
function Paint.ForMilestone(milestone, settings, category, boostedOrDrained)
    milestone = Milestones.Shown(milestone, category, settings.milestonesShown)
    if milestone == nil then
        return nil
    end
    local style = Styles.BY_ID[settings.style]
    local look = style.milestones[milestone]
    local animation = animationFor(style, look, settings, milestone)
    local fill, references, glow, glowReference = fillFor(look, animation)
    return {
        fill = fill,
        colours = coloursFor(settings, milestone, category, references),
        glow = glowFor(settings, milestone, category, glow, glowReference),
        inset = settings.borderInset,
        thickness = settings.borderThickness,
        animation = animation,
        cycle = cycleFor(settings, milestone, category, animation),
        light = lightFor(settings, milestone, category, animation),
        card = cardFor(settings, milestone, category, boostedOrDrained),
        cardAnimation = cardAnimationFor(settings, milestone, boostedOrDrained),
        icon = iconFor(settings, milestone, category),
    }
end

return Paint
