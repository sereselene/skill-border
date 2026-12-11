--[[
The card sprites a milestone can show, by the name players see and the game's sprite name, and the tint that leaves a card as it is.
]]

local CardLooks = {}

CardLooks.GAME_SPRITE = "game"
CardLooks.NO_TINT = 0x000000

---@type Choice[] the game's own sprite, then each card sprite by its name in the game
CardLooks.SPRITE_CHOICES = {
    { label = "Game default", value = CardLooks.GAME_SPRITE },
    { label = "Gold", value = "STATS_BACKGROUND_MEMBERS_BUTTON_0" },
    { label = "Gold light", value = "STATS_BACKGROUND_MEMBERS_BUTTON_1" },
    { label = "Gold edge", value = "STATS_BACKGROUND_BUTTON_4" },
    { label = "Gold edge bright", value = "STATS_BACKGROUND_BUTTON_5" },
    { label = "Elite gold edge", value = "STATS_BACKGROUND_BUTTON_ELITE_3" },
}

return CardLooks
