--[[
Wires Skill Border together: loads the settings, tracks each skill's milestone and draws the borders.
]]

local BorderLayer = require("src/ui/border_layer")
local Milestones = require("src/core/milestones")
local SavedSettings = require("src/core/saved_settings")
local SkillXp = require("src/core/skill_xp")
local Skills = require("src/data/skills")

local App = {}

local SUBSCRIPTION_NAME = "skill-border"

---@class AppState
---@field settings Settings|nil
---@field playerAvailable boolean whether the player was logged in at the last check
---@field milestoneBySkillId table<integer, MilestoneId>

---@type AppState
local state

local function resetState()
    state = { settings = nil, playerAvailable = false, milestoneBySkillId = {} }
end

---@param skillId integer|nil
---@param experience integer|nil
local function remember(skillId, experience)
    local skill = Skills.BY_SKILL_ID[skillId]
    if skill == nil or experience == nil then
        return
    end
    local milestone = Milestones.Reached(skill, experience)
    if milestone ~= state.milestoneBySkillId[skillId] then
        state.milestoneBySkillId[skillId] = milestone
        BorderLayer.MarkChanged()
    end
end

local function onLogic()
    local available = SkillXp.PlayerAvailable()
    if available and not state.playerAvailable then
        state.milestoneBySkillId = {}
        BorderLayer.MarkChanged()
        for skillId in pairs(Skills.BY_SKILL_ID) do
            remember(skillId, SkillXp.Read(skillId))
        end
    end
    state.playerAvailable = available
    BorderLayer.Update(state.milestoneBySkillId, state.settings)
end

---@param event table a SkillTransmit event
local function onSkillTransmit(event)
    remember(SkillXp.FromTransmit(event))
end

local HANDLERS = { Logic = onLogic, SkillTransmit = onSkillTransmit }

function App.Setup()
    resetState()
    state.settings = SavedSettings.Load()
    onLogic()
    for eventName, handler in pairs(HANDLERS) do
        pcall(function()
            Event[eventName].Subscribe(SUBSCRIPTION_NAME, function(event)
                pcall(handler, event)
            end)
        end)
    end
end

function App.Shutdown()
    for eventName in pairs(HANDLERS) do
        pcall(function()
            Event[eventName].Unsubscribe(SUBSCRIPTION_NAME)
        end)
    end
    BorderLayer.Remove()
    resetState()
end

---@param skillId integer
---@return MilestoneId|nil milestone the highest milestone the skill has reached
function App.Milestone(skillId)
    return state.milestoneBySkillId[skillId]
end

resetState()

return App
