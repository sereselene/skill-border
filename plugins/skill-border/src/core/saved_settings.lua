--[[
Loads and saves the settings in PersistentDB, using the default for any saved value that is missing or invalid.
]]

local Safe = require("src/core/safe")
local SettingDefinitions = require("src/data/setting_definitions")

---@class Settings
---@field style string
---@field milestoneColours table<MilestoneId, integer> 0xRRGGBB
---@field milestoneColours2 table<MilestoneId, integer> 0xRRGGBB, Ombre's right end and the colour pulse's second colour
---@field milestoneColours3 table<MilestoneId, integer> 0xRRGGBB, the colour pulse's third colour
---@field categoryColours table<CategoryId, integer> 0xRRGGBB, colour 1 when colouring by category
---@field categoryColours2 table<CategoryId, integer> 0xRRGGBB, colour 2 when colouring by category
---@field categoryColours3 table<CategoryId, integer> 0xRRGGBB, colour 3 when colouring by category
---@field colourBy string "milestone" or "category", which colours 1, 2 and 3 the borders use
---@field milestonesShown table<MilestoneId, boolean>
---@field borderInset integer pixels
---@field borderThickness integer pixels
---@field animation string "default" or "colourPulse", how the ticked milestones move
---@field milestonesAnimated table<MilestoneId, boolean> which milestones move
---@field cardBackgrounds boolean
---@field cardSprites table<MilestoneId, string> a card sprite's name in the game, or "game" for the game's own
---@field cardTints table<MilestoneId, integer> 0xRRGGBB added over the card, 0x000000 for none

local SavedSettings = {}

local KEY_PREFIX = "skill_border_"
local SWITCH_BY_SAVED_VALUE = { [true] = true, [false] = false, [1] = true, [0] = false }
local SAVED_VALUE_BY_SWITCH = { [true] = 1, [false] = 0 }

---@param value any
---@param minimum integer
---@param maximum integer
---@return integer|nil whole the value when it's a whole number in range
local function wholeBetween(value, minimum, maximum)
    local whole = type(value) == "number" and math.tointeger(value)
    if whole and whole >= minimum and whole <= maximum then
        return whole
    end
    return nil
end

---@type table<SettingKind, fun(definition: SettingDefinition, value: any): any>
local checkers = {
    choice = function(definition, value)
        return definition.choices[value] ~= nil and value or nil
    end,
    whole = function(definition, value)
        return wholeBetween(value, definition.minimum, definition.maximum)
    end,
    colour = function(_, value)
        return wholeBetween(value, 0, 0xFFFFFF)
    end,
    switch = function(_, value)
        return SWITCH_BY_SAVED_VALUE[value]
    end,
}

---@param definition SettingDefinition
---@param entry string|nil
---@return string key
local function keyFor(definition, entry)
    return KEY_PREFIX .. definition.key .. (entry and "_" .. entry or "")
end

---@param key string
---@return any record what was saved under the key, nil when nothing was
local function readRecord(key)
    return PersistentDB:GetStructuredData(key)
end

---@param key string
---@param record table
local function saveRecord(key, record)
    PersistentDB:SetStructuredData(key, record)
end

---@param definition SettingDefinition
---@param entry string|nil
---@param default any
---@return any value the saved value when it's valid, otherwise the default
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

---@return Settings settings every setting, each one valid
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

---@param settings Settings the loaded settings, updated when the value is accepted
---@param name string the setting, such as "style"
---@param value any
---@param entry string|nil the entry, such as "99", for a setting with one value per entry
---@return boolean accepted false when the setting or entry doesn't exist or the value isn't valid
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
