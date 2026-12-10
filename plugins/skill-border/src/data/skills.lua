--[[
The 29 skills by the id Player calls and SkillTransmit use, with their names and categories.
]]

---@alias CategoryId "combat"|"gathering"|"artisan"|"support"|"elite"

---@class Skill
---@field name string
---@field category CategoryId

local Skills = {}

---@type table<integer, Skill> by skill id
Skills.BY_SKILL_ID = {
    [0] = { name = "Attack", category = "combat" },
    [1] = { name = "Defence", category = "combat" },
    [2] = { name = "Strength", category = "combat" },
    [3] = { name = "Constitution", category = "combat" },
    [4] = { name = "Ranged", category = "combat" },
    [5] = { name = "Prayer", category = "combat" },
    [6] = { name = "Magic", category = "combat" },
    [7] = { name = "Cooking", category = "artisan" },
    [8] = { name = "Woodcutting", category = "gathering" },
    [9] = { name = "Fletching", category = "artisan" },
    [10] = { name = "Fishing", category = "gathering" },
    [11] = { name = "Firemaking", category = "artisan" },
    [12] = { name = "Crafting", category = "artisan" },
    [13] = { name = "Smithing", category = "artisan" },
    [14] = { name = "Mining", category = "gathering" },
    [15] = { name = "Herblore", category = "artisan" },
    [16] = { name = "Agility", category = "support" },
    [17] = { name = "Thieving", category = "support" },
    [18] = { name = "Slayer", category = "support" },
    [19] = { name = "Farming", category = "gathering" },
    [20] = { name = "Runecrafting", category = "artisan" },
    [21] = { name = "Hunter", category = "gathering" },
    [22] = { name = "Construction", category = "artisan" },
    [23] = { name = "Summoning", category = "combat" },
    [24] = { name = "Dungeoneering", category = "support" },
    [25] = { name = "Divination", category = "gathering" },
    [26] = { name = "Invention", category = "elite" },
    [27] = { name = "Archaeology", category = "gathering" },
    [28] = { name = "Necromancy", category = "combat" },
}

return Skills
