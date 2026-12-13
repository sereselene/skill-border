local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")
local match = require("luassert.match")

describe("saved settings", function()
    after_each(FakeClient.RemoveAll)

    it("starts with Original, every milestone shown and the border on the tile edge", function()
        FakeClient.InstallDatabase()
        local settings = SavedSettings.Load()
        assert.are.equal("solid", settings.style)
        assert.is_true(settings.milestonesShown["200m"])
        assert.are.equal(0, settings.borderInset)
        assert.are.equal("default", settings.animation)
        assert.are.same(
            { ["99"] = false, ["110"] = false, ["120"] = false, ["150"] = false, ["200m"] = true },
            settings.milestonesAnimated
        )
    end)

    it("loads milestone colours 2 and 3 under their own keys, with their defaults", function()
        FakeClient.InstallDatabase({
            skill_border_milestone_colour_2_110 = { value = 0x123456 },
            skill_border_milestone_colour_3_150 = { value = 0x654321 },
        })
        local settings = SavedSettings.Load()
        assert.are.equal(0x123456, settings.milestoneColours2["110"])
        assert.are.equal(0x654321, settings.milestoneColours3["150"])
        assert.are.equal(0xc27a3f, settings.milestoneColours["110"])
        assert.are.equal(0xd3d8dd, settings.milestoneColours2["99"])
        assert.are.equal(0x245586, settings.milestoneColours3["200m"])
    end)

    it("keeps valid saved values, with 1 and 0 for switches", function()
        FakeClient.InstallDatabase({
            skill_border_milestone_colour_99 = { value = 0x123456 },
            skill_border_milestone_shown_110 = { value = 0 },
            skill_border_milestone_shown_120 = { value = 1 },
            skill_border_border_inset = { value = 2.0 },
            skill_border_border_thickness = { value = 3 },
            skill_border_milestone_colour_2_200m = { value = 0x654321 },
            skill_border_animation = { value = "colourPulse" },
            skill_border_milestone_animated_99 = { value = 1 },
            skill_border_milestone_animated_200m = { value = 0 },
        })
        local settings = SavedSettings.Load()
        assert.are.equal("colourPulse", settings.animation)
        assert.is_true(settings.milestonesAnimated["99"])
        assert.is_false(settings.milestonesAnimated["200m"])
        assert.are.equal(0x123456, settings.milestoneColours["99"])
        assert.is_false(settings.milestonesShown["110"])
        assert.is_true(settings.milestonesShown["120"])
        assert.are.equal("integer", math.type(settings.borderInset))
        assert.are.equal(2, settings.borderInset)
        assert.are.equal(3, settings.borderThickness)
        assert.are.equal(0x654321, settings.milestoneColours2["200m"])
    end)

    it("loads each animation after Colour pulse saved as the Animation", function()
        ---@type AnimationChoice[]
        local animations =
            { "comet", "chase", "twin", "rainbow", "charge", "breathe", "twinkle", "shimmer" }
        for _, animation in ipairs(animations) do
            FakeClient.InstallDatabase({ skill_border_animation = { value = animation } })
            assert.are.equal(animation, SavedSettings.Load().animation)
        end
    end)

    it("loads each Card animation saved, None by default and for a bad value", function()
        FakeClient.InstallDatabase({})
        assert.are.equal("none", SavedSettings.Load().cardAnimation)
        for _, animation in ipairs({ "none", "twinkle", "shimmer", "sparkle" }) do
            FakeClient.InstallDatabase({ skill_border_card_animation = { value = animation } })
            local loaded = animation == "sparkle" and "none" or animation
            assert.are.equal(loaded, SavedSettings.Load().cardAnimation)
        end
    end)

    it("puts back the default for each bad value on its own", function()
        FakeClient.InstallDatabase({
            skill_border_style = { value = "sparkly" },
            skill_border_milestone_colour_99 = { value = 0x1000000 },
            skill_border_milestone_colour_110 = { value = -1 },
            skill_border_milestone_colour_120 = { value = 0xabcdef },
            skill_border_milestone_shown_99 = { value = 2 },
            skill_border_milestone_shown_110 = { value = "yes" },
            skill_border_border_inset = { value = 0.5 },
            skill_border_animation = { value = "off" },
            skill_border_milestone_animated_200m = { value = 2 },
        })
        local settings = SavedSettings.Load()
        assert.are.equal("solid", settings.style)
        assert.are.equal(0xa7b0ba, settings.milestoneColours["99"])
        assert.are.equal(0xc27a3f, settings.milestoneColours["110"])
        assert.are.equal(0xabcdef, settings.milestoneColours["120"])
        assert.is_true(settings.milestonesShown["99"])
        assert.is_true(settings.milestonesShown["110"])
        assert.are.equal(0, settings.borderInset)
        assert.are.equal("default", settings.animation)
        assert.is_true(settings.milestonesAnimated["200m"])
    end)

    it("falls back to Original for the style saved as category before Mastery", function()
        FakeClient.InstallDatabase({ skill_border_style = { value = "category" } })
        assert.are.equal("solid", SavedSettings.Load().style)
        FakeClient.InstallDatabase({ skill_border_style = { value = "mastery" } })
        assert.are.equal("mastery", SavedSettings.Load().style)
    end)

    it("refuses an inset outside 0 to 2", function()
        FakeClient.InstallDatabase({ skill_border_border_inset = { value = 3 } })
        assert.are.equal(0, SavedSettings.Load().borderInset)
    end)

    it("refuses a thickness outside 1 to 3", function()
        for _, thickness in ipairs({ 0, 4 }) do
            FakeClient.InstallDatabase({ skill_border_border_thickness = { value = thickness } })
            assert.are.equal(1, SavedSettings.Load().borderThickness)
        end
    end)

    it("starts from the defaults when the database fails", function()
        stub(_G, "print")
        finally(function()
            _G.print:revert()
        end)
        assert.are.equal("solid", SavedSettings.Load().style)
        assert.stub(_G.print).was_called_with(match.matches("global .PersistentDB."))
    end)

    it("still changes a setting when the database can't save, printing once", function()
        stub(_G, "print")
        finally(function()
            _G.print:revert()
        end)
        local settings = SavedSettings.Load()
        _G.print:clear()
        assert.is_true(SavedSettings.Set(settings, "borderInset", 2))
        assert.is_true(SavedSettings.Set(settings, "borderInset", 1))
        assert.are.equal(1, settings.borderInset)
        assert.stub(_G.print).was_called(1)
        assert.stub(_G.print).was_called_with(match.matches("global .PersistentDB."))
    end)

    it("saves an accepted value under its own key, with switches as 1 or 0", function()
        local held = FakeClient.InstallDatabase()
        local settings = SavedSettings.Load()
        assert.is_true(SavedSettings.Set(settings, "borderInset", 2))
        assert.is_true(SavedSettings.Set(settings, "milestonesShown", false, "200m"))
        assert.are.equal(2, settings.borderInset)
        assert.is_false(settings.milestonesShown["200m"])
        assert.are.same({
            skill_border_border_inset = { value = 2 },
            skill_border_milestone_shown_200m = { value = 0 },
        }, held)
    end)

    it(
        "refuses an unknown setting or entry, a missing entry or a bad value, and saves nothing",
        function()
            local held = FakeClient.InstallDatabase()
            local settings = SavedSettings.Load()
            assert.is_false(SavedSettings.Set(settings, "sparkle", true))
            assert.is_false(SavedSettings.Set(settings, "style", "sparkly"))
            assert.is_false(SavedSettings.Set(settings, "borderInset", 0, "99"))
            assert.is_false(SavedSettings.Set(settings, "milestoneColours", 0x123456))
            assert.is_false(SavedSettings.Set(settings, "milestoneColours", 0x123456, "300"))
            assert.is_false(SavedSettings.Set(settings, "milestoneColours", 0x1000000, "99"))
            assert.are.same({}, held)
            assert.are.equal("table", type(settings.milestoneColours))
        end
    )
end)
