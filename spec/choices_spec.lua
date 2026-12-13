local Choices = require("src/core/choices")
local SettingsOptions = require("src/data/settings_options")

describe("choices", function()
    it("lists choices alphabetically, each id its position, mapping back to its value", function()
        local choices = {
            { label = "Banana", value = 2 },
            { label = "Apple", value = 1 },
            { label = "Cherry", value = 3 },
        }
        local entries, valueById = Choices.Sorted(choices)
        assert.are.same({
            { label = "Apple", id = 1 },
            { label = "Banana", id = 2 },
            { label = "Cherry", id = 3 },
        }, entries)
        assert.are.same({ 1, 2, 3 }, valueById)
        assert.are.equal("Banana", choices[1].label)
    end)

    it("finds the entry standing for each named colour and inset, and none for others", function()
        local lists = { SettingsOptions.COLOUR_CHOICES }
        for _, tab in ipairs(SettingsOptions.TABS) do
            for _, section in ipairs(tab.sections) do
                for _, row in ipairs(section.rows) do
                    if row.kind == "choice" then
                        table.insert(lists, row.choices)
                    end
                end
            end
        end
        for _, list in ipairs(lists) do
            local entries, valueById = Choices.Sorted(list)
            for _, choice in ipairs(list) do
                assert.are.equal(
                    choice.label,
                    entries[Choices.IdFor(valueById, choice.value)].label
                )
            end
            assert.is_nil(Choices.IdFor(valueById, 0x123abc))
        end
    end)
end)
