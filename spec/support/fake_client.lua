--[[
Stand ins for the client's Player, Event and PersistentDB, so specs run outside the game.
]]

local FakeClient = {}

---@class FakePlayer
---@field available boolean whether a player is logged in
---@field experienceBySkillId table<integer, any> what GetXPUncapped gives for each skill id

---@param experienceBySkillId table<integer, any>
---@param available boolean
---@return FakePlayer player change its fields to change what the client reports
function FakeClient.InstallPlayer(experienceBySkillId, available)
    local player = { available = available, experienceBySkillId = experienceBySkillId }
    _G.Player = {
        IsAvailable = function()
            return player.available
        end,
        GetXPUncapped = function(skillId)
            if type(skillId) ~= "number" then
                error("expected a number, received " .. type(skillId))
            end
            return player.experienceBySkillId[skillId]
        end,
    }
    return player
end

---@param records table<string, any>|nil what the database holds at the start, by key
---@return table<string, any> records the same table, updated as specs save
function FakeClient.InstallDatabase(records)
    local held = records or {}
    _G.PersistentDB = {
        GetStructuredData = function(_, key)
            return held[key]
        end,
        SetStructuredData = function(_, key, value)
            held[key] = value
        end,
    }
    return held
end

---@return table<string, function> handlers each subscribed handler, by event name
function FakeClient.InstallEvents()
    local handlers = {}
    _G.Event = setmetatable({}, {
        __index = function(_, eventName)
            return {
                Subscribe = function(_, handler)
                    handlers[eventName] = handler
                end,
                Unsubscribe = function()
                    handlers[eventName] = nil
                end,
            }
        end,
    })
    return handlers
end

function FakeClient.RemoveAll()
    _G.Player = nil
    _G.PersistentDB = nil
    _G.Event = nil
end

return FakeClient
