local App = require("src/app")
local FakeClient = require("spec/support/fake_client")
local Find = require("spec/support/settings_page_find")
local match = require("luassert.match")

describe("app", function()
    local player
    local handlers

    before_each(function()
        player =
            FakeClient.InstallPlayer({ [0] = 200000000, [14] = 13034431, [26] = 194927409 }, true)
        FakeClient.InstallDatabase()
        handlers = FakeClient.InstallEvents()
        stub(_G, "print")
    end)

    after_each(function()
        App.Shutdown()
        FakeClient.RemoveAll()
        _G.print:revert()
    end)

    it("reads every skill's milestone on setup, with the Skills tab left out", function()
        App.Setup()
        assert.stub(_G.print).was_called_with(match.matches("global .ui."))
        assert.are.equal("200m", App.Milestone(0))
        assert.are.equal("99", App.Milestone(14))
        assert.are.equal("150", App.Milestone(26))
        assert.is_nil(App.Milestone(8))
    end)

    it("updates a skill's milestone when SkillTransmit reports new XP", function()
        App.Setup()
        handlers.SkillTransmit({ skill = 8, newXP = 13034431 })
        assert.are.equal("99", App.Milestone(8))
    end)

    it("ignores a SkillTransmit event it can't use", function()
        App.Setup()
        handlers.SkillTransmit({ skill = 99, newXP = 200000000 })
        handlers.SkillTransmit({ skill = 0, newXP = -1 })
        handlers.SkillTransmit(nil)
        assert.are.equal("200m", App.Milestone(0))
        assert.stub(_G.print).was_called_with(match.matches("local .event."))
    end)

    it("reads every skill once the player logs in, when loaded with no player", function()
        player.available = false
        App.Setup()
        handlers.Logic()
        assert.is_nil(App.Milestone(0))
        player.available = true
        handlers.Logic()
        assert.are.equal("200m", App.Milestone(0))
    end)

    it("reads every skill again after logging out and back in", function()
        App.Setup()
        player.available = false
        handlers.Logic()
        player.experienceBySkillId = { [8] = 13034431 }
        player.available = true
        handlers.Logic()
        assert.are.equal("99", App.Milestone(8))
        assert.is_nil(App.Milestone(0))
    end)

    it(
        "draws a border on the tick after SkillTransmit reaches 99, and removes it on shutdown",
        function()
            local tab = FakeClient.InstallSkillsTab()
            App.Setup()
            handlers.SkillTransmit({ skill = 8, newXP = 13034431 })
            handlers.Logic()
            local woodcutting = nil
            for _, strip in ipairs(tab.canvases[1].rectangles) do
                if strip[1] == 120 and strip[2] == 135 then
                    woodcutting = strip
                end
            end
            assert.are.same({ 120, 135, 60, 1, 0xa7b0baff }, woodcutting)
            App.Shutdown()
            assert.is_true(tab.canvases[1].destroyed)
        end
    )

    it(
        "opens the settings page with the app's settings, so a colour picked draws next tick",
        function()
            local tab = FakeClient.InstallSkillsTab()
            local views = FakeClient.InstallSettingsView()
            App.Setup()
            handlers.SettingsLayerReady({ component = { width = 400, height = 300 } })
            local dropdown = Find.Under(Find.Tab(views[1], "Style"), "200m XP").dropdowns[1]
            for _, entry in ipairs(dropdown.options.entries) do
                if entry.label == "Gold" then
                    dropdown.options.onChange(
                        dropdown,
                        entry.id,
                        "Gold",
                        ui.SelectionChangeEvent.SELECTED
                    )
                end
            end
            handlers.Logic()
            assert.are.equal(0xd4a93cff, tab.canvases[1].rectangles[1][5])
            App.Shutdown()
            assert.is_true(views[1].destroyed)
        end
    )

    it("builds the settings page again from the Logic handler after Colour by changes", function()
        FakeClient.InstallSkillsTab()
        local views = FakeClient.InstallSettingsView()
        App.Setup()
        handlers.SettingsLayerReady({ component = { width = 400, height = 300 } })
        local radio = Find.Under(Find.Tab(views[1], "Style"), "Colour by").radio
        radio.options.onChange(radio, "category")
        assert.are.equal(1, #views)
        handlers.Logic()
        assert.are.equal(2, #views)
        assert.is_true(views[1].destroyed)
        handlers.Logic()
        assert.are.equal(2, #views)
        App.Shutdown()
    end)

    it("draws a saved card before its border, and none 25 ticks after a boost", function()
        player = FakeClient.InstallPlayer({ [0] = 200000000 }, true)
        FakeClient.InstallDatabase({ skill_border_card_style = { value = "solid" } })
        local tab = FakeClient.InstallSkillsTab()
        local attackCard = { 0, 0, 60, 27, 0x13345aff }
        App.Setup()
        assert.are.same(attackCard, tab.canvases[1].rectangles[1])
        player.boostBySkillId[0] = 3
        for _ = 1, 23 do
            handlers.Logic()
        end
        assert.are.same(attackCard, tab.canvases[1].rectangles[1])
        handlers.Logic()
        assert.are.same({ 0, 0, 60, 1, 0x3c8de0ff }, tab.canvases[1].rectangles[1])
        assert.are.equal(4, #tab.canvases[1].rectangles)
    end)

    it("unsubscribes and forgets every milestone on shutdown", function()
        App.Setup()
        App.Shutdown()
        assert.are.same({}, handlers)
        assert.is_nil(App.Milestone(0))
    end)
end)
