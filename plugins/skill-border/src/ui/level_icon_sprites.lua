--[[
Each skill's virtual level icon: a sprite in the Skills tab's card layer, right of the tile's top level number and in front of the canvases.
]]

local SkillsTab = require("src/ui/skills_tab")

local LevelIconSprites = {}

local WIDTH = 14
local HEIGHT = 13
local LEFT = 42
local TOP = 2

---@type table<integer, LayerPart> by tile id
local spriteByTileId = {}

---@return integer left from the card's left, right of the top level number and inside the card
---@return integer top from the card's top
local function placeOnCard(card, tileId)
    local left, top = LEFT, TOP
    local number = SkillsTab.FindTilePart(SkillsTab.TOP_LEVEL, tileId)
    if number then
        left, top = SkillsTab.PlaceOf(number, card.xyGlobal)
        left = left + number.width
    end
    return math.min(left, card.width - WIDTH), top
end

---@param grid any the tile grid
---@param tileId integer
---@param card any|nil the tile's card
---@param spriteId integer|nil nil, or a nil card, to remove the tile's icon
function LevelIconSprites.Place(grid, tileId, card, spriteId)
    local icon = spriteByTileId[tileId]
    if spriteId == nil or card == nil then
        SkillsTab.Destroy(icon)
        spriteByTileId[tileId] = nil
        return
    end
    if icon == nil then
        icon = SkillsTab.NewPart(ui.Sprite)
        icon.component:SetSize(WIDTH, HEIGHT)
        spriteByTileId[tileId] = icon
    end
    local cardLeft, cardTop = SkillsTab.PlaceOf(card, grid.xyGlobal)
    local left, top = placeOnCard(card, tileId)
    icon.component.sprite = spriteId
    icon.component:SetPos(grid.x + cardLeft + left, grid.y + cardTop + top)
end

function LevelIconSprites.MoveToFront()
    for _, icon in pairs(spriteByTileId) do
        icon.component:MoveToFront()
    end
end

function LevelIconSprites.DestroyAll()
    SkillsTab.DestroyAll(spriteByTileId)
end

function LevelIconSprites.ForgetAll()
    SkillsTab.Forget(spriteByTileId)
end

return LevelIconSprites
