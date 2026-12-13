--[[
Reads from the client whether a player is logged in, each skill's XP and whether it's boosted or drained.
]]

local Safe = require("src/core/safe")
local Whole = require("src/core/whole")

local SkillXp = {}

local function isAvailable()
    return Player.IsAvailable()
end

local function readExperience(skillId)
    return Player.GetXPUncapped(skillId)
end

---@return any current with boosts and drains
---@return any capped from XP
local function readLevels(skillId)
    return Player.GetLevelGameplay(skillId), Player.GetLevelCapped(skillId)
end

---@return boolean available logged in and in a game world
function SkillXp.PlayerAvailable()
    return Safe.Call(isAvailable) == true
end

---@param skillId integer
---@return integer|nil experience nil when the client gives no valid value
function SkillXp.Read(skillId)
    return Whole.Between(Safe.Call(readExperience, skillId), 0, math.maxinteger)
end

---@param skillId integer
---@return boolean changed false when the client gives no levels
function SkillXp.BoostedOrDrained(skillId)
    local current, capped = Safe.Call(readLevels, skillId)
    return type(current) == "number" and type(capped) == "number" and current ~= capped
end

---@param event table a SkillTransmit event
---@return integer|nil skillId
---@return integer|nil experience nil when the event gives no valid value
function SkillXp.FromTransmit(event)
    return event.skill, Whole.Between(event.newXP, 0, math.maxinteger)
end

return SkillXp
