--[[
Loads and saves the settings in PersistentDB, using the default for any saved value that is missing or invalid.
]]

local Safe = require("src/core/safe")
local SettingDefinitions = require("src/data/setting_definitions")
local Whole = require("src/core/whole")

---@alias ColourBy "milestone"|"category"
---@alias AnimationChoice "default"|"colourPulse"|"rainbow"|"charge"|"breathe"|"twinkle"|"shimmer"|LightKind

---@class Settings
---@field style string a key of Styles.BY_ID
---@field milestoneColours table<MilestoneId, integer> 0xRRGGBB
---@field milestoneColours2 table<MilestoneId, integer> 0xRRGGBB
---@field milestoneColours3 table<MilestoneId, integer> 0xRRGGBB
---@field categoryColours table<CategoryId, integer> 0xRRGGBB, used in place of the milestone colours by category
---@field categoryColours2 table<CategoryId, integer> 0xRRGGBB
---@field categoryColours3 table<CategoryId, integer> 0xRRGGBB
---@field colourBy ColourBy
---@field milestonesShown table<MilestoneId, boolean>
---@field borderInset integer pixels
---@field borderThickness integer pixels
---@field maxLevelIcon LevelIconId
---@field maxXpIcon LevelIconId
---@field animation AnimationChoice
---@field milestonesAnimated table<MilestoneId, boolean>
---@field cardStyle CardStyleId
---@field cardAnimation "none"|CardAnimationKind
---@field cardColours table<MilestoneId, integer> 0xRRGGBB
---@field cardColours2 table<MilestoneId, integer> 0xRRGGBB
---@field categoryCardColours table<CategoryId, integer> 0xRRGGBB, used in place of the card colours by category
---@field categoryCardColours2 table<CategoryId, integer> 0xRRGGBB

local SavedSettings = {}

local KEY_PREFIX = "skill_border_"
local SWITCH_BY_SAVED_VALUE = { [true] = true, [false] = false, [1] = true, [0] = false }
local SAVED_VALUE_BY_SWITCH = { [true] = 1, [false] = 0 }

---@type table<SettingKind, fun(definition: SettingDefinition, value: any): any>
local checkers = {
    choice = function(definition, value)
        return definition.choices[value] ~= nil and value or nil
    end,
    whole = function(definition, value)
        return Whole.Between(value, definition.minimum, definition.maximum)
    end,
    colour = function(_, value)
        return Whole.Between(value, 0, 0xFFFFFF)
    end,
    switch = function(_, value)
        return SWITCH_BY_SAVED_VALUE[value]
    end,
}

---@param definition SettingDefinition
---@param entry string|nil
local function keyFor(definition, entry)
    return KEY_PREFIX .. definition.key .. (entry and "_" .. entry or "")
end

---@return any record nil when nothing was saved
local function readRecord(key)
    return PersistentDB:GetStructuredData(key)
end

local function saveRecord(key, record)
    PersistentDB:SetStructuredData(key, record)
end

---@param definition SettingDefinition
---@param entry string|nil
---@return any value the default when the saved value is missing or invalid
local function loadValue(definition, entry, default)
    local record = Safe.Call(readRecord, keyFor(definition, entry))
    if type(record) ~= "table" then
        return default
    end
    local checked = checkers[definition.kind](definition, record.value)
    if checked == nil then
        return default
    end
    return checked
end

---@return Settings
function SavedSettings.Load()
    local settings = {}
    for name, definition in pairs(SettingDefinitions.SETTINGS) do
        if type(definition.default) == "table" then
            settings[name] = {}
            for entry, default in pairs(definition.default) do
                settings[name][entry] = loadValue(definition, entry, default)
            end
        else
            settings[name] = loadValue(definition, nil, definition.default)
        end
    end
    return settings
end

---@param settings Settings changed in place when the value is accepted
---@param name string such as "style"
---@param value any
---@param entry string|nil such as "99", for a setting with a value per entry
---@return boolean accepted false for an unknown setting or entry, or an invalid value
function SavedSettings.Set(settings, name, value, entry)
    local definition = SettingDefinitions.SETTINGS[name]
    if definition == nil or (type(definition.default) == "table") ~= (entry ~= nil) then
        return false
    end
    local holder = entry and settings[name] or settings
    local field = entry or name
    local checked = checkers[definition.kind](definition, value)
    if checked == nil or holder[field] == nil then
        return false
    end
    holder[field] = checked
    Safe.Call(
        saveRecord,
        keyFor(definition, entry),
        { value = SAVED_VALUE_BY_SWITCH[checked] or checked }
    )
    return true
end

return SavedSettings
