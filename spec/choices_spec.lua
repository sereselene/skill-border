local Choices = require("src/core/choices")
local Colour = require("src/core/colour")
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
        for _, row in ipairs(SettingsOptions.BORDER_ROWS) do
            table.insert(lists, row.choices)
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

describe("hex colours", function()
    it("writes a colour as six capital hex digits with no #", function()
        assert.are.equal("A7B0BA", Colour.Hex(0xa7b0ba))
        assert.are.equal("00000F", Colour.Hex(0x00000f))
    end)

    it("reads six hex digits, with or without #, in either case", function()
        assert.are.equal(0xa7b0ba, Colour.FromHex("a7b0ba"))
        assert.are.equal(0xa7b0ba, Colour.FromHex("#A7B0BA"))
    end)

    it("refuses anything else", function()
        for _, text in ipairs({ "a7b0b", "#a7b0bab", "g7b0ba", "", "# a7b0ba", "##a7b0ba" }) do
            assert.is_nil(Colour.FromHex(text), text)
        end
        assert.is_nil(Colour.FromHex(nil))
        assert.is_nil(Colour.FromHex(0xa7b0ba))
    end)
end)
