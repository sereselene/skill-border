--[[
The 29 skills by the id Player calls and SkillTransmit use, with their names, Skills tab tiles and categories.
]]

---@alias CategoryId "combat"|"gathering"|"artisan"|"support"|"elite"

---@class Skill
---@field name string
---@field tileId integer in the Skills tab
---@field category CategoryId

---@class Category
---@field category CategoryId
---@field label string

local Skills = {}

---@type Category[] in the order the settings show them
Skills.CATEGORIES = {
    { category = "combat", label = "Combat" },
    { category = "gathering", label = "Gathering" },
    { category = "artisan", label = "Artisan" },
    { category = "support", label = "Support" },
    { category = "elite", label = "Elite" },
}

---@type table<integer, Skill>
Skills.BY_SKILL_ID = {
    [0] = { name = "Attack", tileId = 0, category = "combat" },
    [1] = { name = "Defence", tileId = 6, category = "combat" },
    [2] = { name = "Strength", tileId = 3, category = "combat" },
    [3] = { name = "Constitution", tileId = 1, category = "combat" },
    [4] = { name = "Ranged", tileId = 9, category = "combat" },
    [5] = { name = "Prayer", tileId = 12, category = "combat" },
    [6] = { name = "Magic", tileId = 15, category = "combat" },
    [7] = { name = "Cooking", tileId = 11, category = "artisan" },
    [8] = { name = "Woodcutting", tileId = 17, category = "gathering" },
    [9] = { name = "Fletching", tileId = 16, category = "artisan" },
    [10] = { name = "Fishing", tileId = 8, category = "gathering" },
    [11] = { name = "Firemaking", tileId = 14, category = "artisan" },
    [12] = { name = "Crafting", tileId = 13, category = "artisan" },
    [13] = { name = "Smithing", tileId = 5, category = "artisan" },
    [14] = { name = "Mining", tileId = 2, category = "gathering" },
    [15] = { name = "Herblore", tileId = 7, category = "artisan" },
    [16] = { name = "Agility", tileId = 4, category = "support" },
    [17] = { name = "Thieving", tileId = 10, category = "support" },
    [18] = { name = "Slayer", tileId = 19, category = "support" },
    [19] = { name = "Farming", tileId = 20, category = "gathering" },
    [20] = { name = "Runecrafting", tileId = 18, category = "artisan" },
    [21] = { name = "Hunter", tileId = 22, category = "gathering" },
    [22] = { name = "Construction", tileId = 21, category = "artisan" },
    [23] = { name = "Summoning", tileId = 23, category = "combat" },
    [24] = { name = "Dungeoneering", tileId = 24, category = "support" },
    [25] = { name = "Divination", tileId = 25, category = "gathering" },
    [26] = { name = "Invention", tileId = 26, category = "elite" },
    [27] = { name = "Archaeology", tileId = 27, category = "gathering" },
    [28] = { name = "Necromancy", tileId = 28, category = "combat" },
}

return Skills
