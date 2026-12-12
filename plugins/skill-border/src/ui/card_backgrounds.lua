--[[
Gives each skill's card its milestone's sprite and tint, handing it back to the game while boosted or drained, and on each check brings the borders back in front of the cards.
]]

local BorderLayer = require("src/ui/border_layer")
local CardLooks = require("src/data/card_looks")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Colour = require("src/core/colour")
local Milestones = require("src/core/milestones")
local Safe = require("src/core/safe")
local SkillXp = require("src/core/skill_xp")
local Skills = require("src/data/skills")
local SkillsTab = require("src/ui/skills_tab")

local CardBackgrounds = {}

local CHECK_TICKS = 25
local GAME_RGBA = 0x000000FF

---@class CardState
---@field writtenSprites table<integer, integer> by tile id, the sprite the plugin set and the card still held at the last check
---@field writtenRgbas table<integer, integer> by tile id, the rgba the plugin set
---@field gameSprites table<integer, integer> by tile id, the game's own sprite, last seen on the card
---@field ticks integer Logic ticks since the last check

---@type CardState
local cards

local function resetCards()
    cards = { writtenSprites = {}, writtenRgbas = {}, gameSprites = {}, ticks = 0 }
end

---@param milestone MilestoneId|nil
---@param category CategoryId
---@param settings Settings
---@param boostedOrDrained boolean
---@return integer|nil sprite the card sprite to show, nil for the game's own
---@return integer|nil rgba the tint to show, nil to leave the game's
local function lookFor(milestone, category, settings, boostedOrDrained)
    milestone = Milestones.Shown(milestone, category, settings.milestonesShown)
    if boostedOrDrained or not settings.cardBackgrounds or milestone == nil then
        return nil, nil
    end
    local tint = settings.cardTints[milestone]
    local rgba = tint ~= CardLooks.NO_TINT and Colour.Opaque(tint) or nil
    return CardSpriteIds.IdFor(settings.cardSprites[milestone]), rgba
end

---@param card any the card's sprite in the card layer
---@param tileId integer
---@param sprite integer|nil
local function applySprite(card, tileId, sprite)
    local current = card.spriteID
    if current ~= cards.writtenSprites[tileId] then
        cards.gameSprites[tileId] = current
        cards.writtenSprites[tileId] = nil
    end
    if sprite ~= nil and current ~= sprite then
        card.sprite = sprite
        cards.writtenSprites[tileId] = sprite
    elseif sprite == nil and cards.writtenSprites[tileId] ~= nil then
        card.sprite = cards.gameSprites[tileId]
        cards.writtenSprites[tileId] = nil
    end
end

---@param card any the card's sprite in the card layer
---@param tileId integer
---@param rgba integer|nil
---@param boostedOrDrained boolean
local function applyRgba(card, tileId, rgba, boostedOrDrained)
    local written = cards.writtenRgbas[tileId]
    if rgba ~= nil then
        if card.rgba ~= rgba then
            card.rgba = rgba
            cards.writtenRgbas[tileId] = rgba
        end
    elseif written ~= nil then
        if not boostedOrDrained and card.rgba == written then
            card.rgba = GAME_RGBA
        end
        cards.writtenRgbas[tileId] = nil
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings|nil nil to give every card back to the game
local function applyAll(milestoneBySkillId, settings)
    for skillId, skill in pairs(Skills.BY_SKILL_ID) do
        local card = SkillsTab.FindTilePart(SkillsTab.CARD_LAYER, skill.tileId)
        if card ~= nil then
            local boostedOrDrained = SkillXp.BoostedOrDrained(skillId)
            local sprite, rgba = nil, nil
            if settings ~= nil then
                local milestone = milestoneBySkillId[skillId]
                sprite, rgba = lookFor(milestone, skill.category, settings, boostedOrDrained)
            end
            applySprite(card, skill.tileId, sprite)
            applyRgba(card, skill.tileId, rgba, boostedOrDrained)
        end
    end
end

---@return boolean changed whether any card still holds a look the plugin set
local function anyChanged()
    return next(cards.writtenSprites) ~= nil or next(cards.writtenRgbas) ~= nil
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
local function check(milestoneBySkillId, settings)
    local grid = SkillsTab.FindGrid()
    if grid == nil or not grid.visibleGlobal then
        return
    end
    BorderLayer.BringToFront()
    if settings.cardBackgrounds or anyChanged() then
        applyAll(milestoneBySkillId, settings)
    end
end

---@param milestoneBySkillId table<integer, MilestoneId>
---@param settings Settings
function CardBackgrounds.Update(milestoneBySkillId, settings)
    cards.ticks = cards.ticks + 1
    if cards.ticks < CHECK_TICKS then
        return
    end
    cards.ticks = 0
    Safe.Call(check, milestoneBySkillId, settings)
end

local function restore()
    if SkillsTab.FindGrid() ~= nil then
        applyAll({}, nil)
    end
end

function CardBackgrounds.Remove()
    if anyChanged() then
        Safe.Call(restore)
    end
    resetCards()
end

resetCards()

return CardBackgrounds
