--[[
Wires Skill Border together: the settings, each skill's milestone, the borders, the card backgrounds and the settings page.
]]

local BorderLayer = require("src/ui/border_layer")
local CardBackgrounds = require("src/ui/card_backgrounds")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Milestones = require("src/core/milestones")
local Safe = require("src/core/safe")
local SavedSettings = require("src/core/saved_settings")
local SettingsPage = require("src/ui/settings_page")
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
    if skillId == nil or skill == nil or experience == nil then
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
    CardBackgrounds.Update(state.milestoneBySkillId, state.settings)
    SettingsPage.Update()
end

---@param event table a SkillTransmit event
local function onSkillTransmit(event)
    remember(SkillXp.FromTransmit(event))
end

---@param event table a SettingsLayerReady event
local function onSettingsLayerReady(event)
    SettingsPage.Open(event.component, state.settings)
end

local HANDLERS = {
    Logic = onLogic,
    SettingsLayerReady = onSettingsLayerReady,
    SkillTransmit = onSkillTransmit,
}

---@param eventName string
---@param handler function
local function subscribe(eventName, handler)
    Event[eventName].Subscribe(SUBSCRIPTION_NAME, function(event)
        Safe.Call(handler, event)
    end)
end

---@param eventName string
local function unsubscribe(eventName)
    Event[eventName].Unsubscribe(SUBSCRIPTION_NAME)
end

function App.Setup()
    resetState()
    CardSpriteIds.Load()
    state.settings = SavedSettings.Load()
    onLogic()
    for eventName, handler in pairs(HANDLERS) do
        Safe.Call(subscribe, eventName, handler)
    end
end

function App.Shutdown()
    for eventName in pairs(HANDLERS) do
        Safe.Call(unsubscribe, eventName)
    end
    BorderLayer.Remove()
    CardBackgrounds.Remove()
    SettingsPage.Close()
    resetState()
end

---@param skillId integer
---@return MilestoneId|nil milestone the highest milestone the skill has reached
function App.Milestone(skillId)
    return state.milestoneBySkillId[skillId]
end

resetState()

return App
