local SettingsOptions = require("src/data/settings_options")
local Styles = require("src/data/styles")

local DATA = { "src/data/styles", "src/data/setting_definitions", "src/data/settings_options" }

---@return table[] rows every row on the page whose field holds value
local function rowsWhere(options, field, value)
    local found = {}
    for _, tab in ipairs(options.TABS) do
        for _, section in ipairs(tab.sections) do
            for _, row in ipairs(section.rows) do
                if row[field] == value then
                    table.insert(found, row)
                end
            end
        end
    end
    return found
end

---@param conditions SettingCondition[]
---@return string[] each as setting=value, sorted
local function shown(conditions)
    local lines = {}
    for _, condition in ipairs(conditions) do
        table.insert(lines, condition.setting .. "=" .. condition.value)
    end
    table.sort(lines)
    return lines
end

describe("settings data", function()
    local held

    before_each(function()
        held = {}
        for _, name in ipairs(DATA) do
            held[name] = package.loaded[name]
        end
    end)

    after_each(function()
        for _, name in ipairs(DATA) do
            package.loaded[name] = held[name]
        end
    end)

    it("builds a choice's accepted values, dropdown and descriptions from one list", function()
        local count = #Styles.ANIMATIONS
        local animations = table.move(Styles.ANIMATIONS, 1, count, 1, {})
        table.insert(animations, { value = "added", label = "Added", description = "New." })
        package.loaded["src/data/styles"] = setmetatable({ ANIMATIONS = animations }, {
            __index = Styles,
        })
        package.loaded["src/data/setting_definitions"] = nil
        package.loaded["src/data/settings_options"] = nil
        local accepted = require("src/data/setting_definitions").SETTINGS.animation.choices
        local row = rowsWhere(require("src/data/settings_options"), "setting", "animation")[1]
        local values = {}
        for _, choice in ipairs(animations) do
            values[choice.value] = true
        end
        assert.are.same(values, accepted)
        assert.are.same(animations, row.choices)
        assert.are.same({ true, "Added", "New." }, {
            accepted.added,
            row.choices[#row.choices].label,
            row.choices[#row.choices].description,
        })
        assert.are.equal(count, #Styles.ANIMATIONS)
    end)

    it("enables each colour from the colours the chosen style and animation use", function()
        local colour2 = {
            "style=ombre",
            "style=mastery",
            "animation=colourPulse",
            "animation=comet",
            "animation=chase",
            "animation=twin",
        }
        local colour3 = { "style=mastery", "animation=colourPulse" }
        local card = { "cardStyle=solid", "cardStyle=ombre", "cardStyle=edge" }
        local card2 = { "cardStyle=ombre" }
        local expected = {
            milestoneColours2 = colour2,
            categoryColours2 = colour2,
            milestoneColours3 = colour3,
            categoryColours3 = colour3,
            cardColours = card,
            categoryCardColours = card,
            cardColours2 = card2,
            categoryCardColours2 = card2,
        }
        for _, conditions in pairs(expected) do
            table.sort(conditions)
        end
        local found = {}
        for _, row in ipairs(rowsWhere(SettingsOptions, "kind", "colour")) do
            for setting, conditions in pairs(row.enabledWhen) do
                found[setting] = shown(conditions)
            end
        end
        assert.are.same(expected, found)
    end)
end)
