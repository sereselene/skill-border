--[[
Reads from the client whether the player is logged in, each skill's XP, whether it's boosted or drained, and what a SkillTransmit event reports.
]]

local Safe = require("src/core/safe")

local SkillXp = {}

---@param value any
---@return integer|nil experience the value when it's a whole number of 0 or more
local function wholeExperience(value)
    local experience = type(value) == "number" and math.tointeger(value)
    if experience and experience >= 0 then
        return experience
    end
    return nil
end

---@return boolean available
local function isAvailable()
    return Player.IsAvailable()
end

---@param skillId integer
---@return any experience what the client reports
local function readExperience(skillId)
    return Player.GetXPUncapped(skillId)
end

---@param skillId integer
---@return any current the level with boosts and drains
---@return any capped the level from XP
local function readLevels(skillId)
    return Player.GetLevelGameplay(skillId), Player.GetLevelCapped(skillId)
end

---@return boolean available whether a player is logged in and in a game world
function SkillXp.PlayerAvailable()
    return Safe.Call(isAvailable) == true
end

---@param skillId integer
---@return integer|nil experience nil when the client gives no valid value
function SkillXp.Read(skillId)
    return wholeExperience(Safe.Call(readExperience, skillId))
end

---@param skillId integer
---@return boolean changed whether the skill is boosted or drained, false when the client gives no levels
function SkillXp.BoostedOrDrained(skillId)
    local current, capped = Safe.Call(readLevels, skillId)
    return type(current) == "number" and type(capped) == "number" and current ~= capped
end

---@param event table a SkillTransmit event
---@return integer|nil skillId
---@return integer|nil experience the skill's new XP
function SkillXp.FromTransmit(event)
    return event.skill, wholeExperience(event.newXP)
end

return SkillXp
