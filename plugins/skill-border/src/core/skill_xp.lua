--[[
Reads from the client whether the player is logged in, each skill's XP, and what a SkillTransmit event reports.
]]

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

---@return boolean available whether a player is logged in and in a game world
function SkillXp.PlayerAvailable()
    local read, available = pcall(function()
        return Player.IsAvailable()
    end)
    return read and available == true
end

---@param skillId integer
---@return integer|nil experience nil when the client gives no valid value
function SkillXp.Read(skillId)
    local read, experience = pcall(function()
        return Player.GetXPUncapped(skillId)
    end)
    return read and wholeExperience(experience) or nil
end

---@param event table a SkillTransmit event
---@return integer|nil skillId
---@return integer|nil experience the skill's new XP
function SkillXp.FromTransmit(event)
    return event.skill, wholeExperience(event.newXP)
end

return SkillXp
