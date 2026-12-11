--[[
Looks up each card sprite's id from its name once at load, and keeps only the sprites the client knows.
]]

local CardLooks = require("src/data/card_looks")
local Safe = require("src/core/safe")

local CardSpriteIds = {}

---@type table<string, integer> each known card sprite's id, by its name in the game
local idByName = {}

---@param name string
---@return integer|nil spriteId nil when the client doesn't know the name
local function lookUp(name)
    local spriteId = id.Sprite[name]
    local whole = type(spriteId) == "number" and math.tointeger(spriteId)
    if whole and whole >= 0 then
        return whole
    end
    return nil
end

function CardSpriteIds.Load()
    idByName = {}
    for _, choice in ipairs(CardLooks.SPRITE_CHOICES) do
        if choice.value ~= CardLooks.GAME_SPRITE then
            idByName[choice.value] = Safe.Call(lookUp, choice.value)
        end
    end
end

---@param name string a card sprite's name, or the game's own
---@return integer|nil spriteId nil for the game's own sprite, or one the client doesn't know
function CardSpriteIds.IdFor(name)
    return idByName[name]
end

---@param choices Choice[] card sprite choices, valued by name
---@return Choice[] known the game's own and each the client knows, in the same order
function CardSpriteIds.Known(choices)
    local known = {}
    for _, choice in ipairs(choices) do
        if choice.value == CardLooks.GAME_SPRITE or idByName[choice.value] ~= nil then
            table.insert(known, choice)
        end
    end
    return known
end

return CardSpriteIds
