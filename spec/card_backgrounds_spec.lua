local BorderLayer = require("src/ui/border_layer")
local CardBackgrounds = require("src/ui/card_backgrounds")
local CardSpriteIds = require("src/core/card_sprite_ids")
local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")

describe("card backgrounds", function()
    local GOLD = 16606
    local GOLD_LIGHT = 16607
    local GAME_SPRITE = 14833
    local GAME_RGBA = 0x000000FF
    local BOOSTED_RGBA = 0x00FF00FF
    local DRAINED_RGBA = 0xFF0000FF
    local MILESTONES = { [0] = "200m", [14] = "99", [26] = "150" }

    local player
    local tab
    local settings
    local attack
    local mining
    local invention

    local function check()
        for _ = 1, 25 do
            CardBackgrounds.Update(MILESTONES, settings)
        end
    end

    local function forgetWrites()
        for _, card in pairs(tab.cards) do
            card.writes = {}
        end
    end

    ---@param card FakeCard
    ---@param field string
    ---@return integer count how often the plugin wrote the field
    local function writesTo(card, field)
        local count = 0
        for _, write in ipairs(card.writes) do
            count = count + (write[1] == field and 1 or 0)
        end
        return count
    end

    ---@param value any
    ---@return any copied the value, with every table in it copied
    local function deepCopy(value)
        if type(value) ~= "table" then
            return value
        end
        local copied = {}
        for key, inner in pairs(value) do
            copied[key] = deepCopy(inner)
        end
        return copied
    end

    before_each(function()
        player = FakeClient.InstallPlayer({}, true)
        FakeClient.InstallSpriteIds({
            STATS_BACKGROUND_MEMBERS_BUTTON_0 = GOLD,
            STATS_BACKGROUND_MEMBERS_BUTTON_1 = GOLD_LIGHT,
        })
        CardSpriteIds.Load()
        FakeClient.InstallDatabase({
            skill_border_card_backgrounds = { value = 1 },
            skill_border_card_sprite_200m = { value = "STATS_BACKGROUND_MEMBERS_BUTTON_0" },
            skill_border_card_tint_200m = { value = 0x123456 },
            skill_border_card_tint_99 = { value = 0xabcdef },
            skill_border_card_sprite_150 = { value = "STATS_BACKGROUND_MEMBERS_BUTTON_1" },
        })
        settings = SavedSettings.Load()
        tab = FakeClient.InstallSkillsTab()
        attack, mining, invention = tab.cards[0], tab.cards[2], tab.cards[26]
        stub(_G, "print")
    end)

    after_each(function()
        BorderLayer.Remove()
        CardBackgrounds.Remove()
        FakeClient.RemoveAll()
        _G.print:revert()
    end)

    it(
        "shows the chosen sprite and tint, keeps the game's sprite for Game default, and leaves None untinted",
        function()
            check()
            assert.are.same({ { "sprite", GOLD }, { "rgba", 0x123456FF } }, attack.writes)
            assert.are.same({ { "rgba", 0xABCDEFFF } }, mining.writes)
            assert.are.same({ { "sprite", GOLD_LIGHT } }, invention.writes)
            assert.are.same({}, tab.cards[6].writes)
            assert.stub(_G.print).was_not_called()
        end
    )

    it("gives a card at a hidden milestone the look of the one its border falls back to", function()
        settings.milestonesShown["200m"] = false
        for _ = 1, 25 do
            CardBackgrounds.Update({ [0] = "200m", [26] = "200m" }, settings)
        end
        assert.are.same({ { "sprite", GOLD_LIGHT } }, invention.writes)
        assert.are.same({}, attack.writes)
    end)

    it(
        "gives a boosted or drained card the game's sprite without writing its rgba, then the look returns",
        function()
            check()
            player.boostBySkillId = { [0] = 5, [14] = -3 }
            attack.rgba, mining.rgba = BOOSTED_RGBA, DRAINED_RGBA
            forgetWrites()
            check()
            check()
            assert.are.same({ { "sprite", GAME_SPRITE } }, attack.writes)
            assert.are.same({}, mining.writes)
            assert.are.equal(BOOSTED_RGBA, attack.rgba)
            assert.are.equal(DRAINED_RGBA, mining.rgba)
            player.boostBySkillId = {}
            attack.rgba, mining.rgba = GAME_RGBA, GAME_RGBA
            check()
            assert.are.equal(GOLD, attack.spriteID)
            assert.are.equal(0x123456FF, attack.rgba)
            assert.are.equal(0xABCDEFFF, mining.rgba)
        end
    )

    it(
        "puts the look back when the game reverts it, unless the skill is boosted or drained",
        function()
            check()
            attack.spriteID, attack.rgba = GAME_SPRITE, GAME_RGBA
            check()
            assert.are.equal(GOLD, attack.spriteID)
            assert.are.equal(0x123456FF, attack.rgba)
            player.boostBySkillId = { [0] = 5 }
            attack.spriteID, attack.rgba = 14835, BOOSTED_RGBA
            forgetWrites()
            check()
            assert.are.same({}, attack.writes)
        end
    )

    it(
        "remembers each card's own sprite, including one the game changes, and restores it exactly",
        function()
            attack.spriteID, invention.spriteID = 14835, 26552
            check()
            attack.spriteID = GAME_SPRITE
            check()
            assert.are.equal(GOLD, attack.spriteID)
            CardBackgrounds.Remove()
            assert.are.equal(GAME_SPRITE, attack.spriteID)
            assert.are.equal(26552, invention.spriteID)
            assert.are.equal(GAME_RGBA, attack.rgba)
            assert.are.equal(GAME_RGBA, mining.rgba)
        end
    )

    it(
        "restores a card when its milestone is switched off, and every card when switched off",
        function()
            check()
            SavedSettings.Set(settings, "milestonesShown", false, "99")
            check()
            assert.are.equal(GAME_RGBA, mining.rgba)
            assert.are.equal(0x123456FF, attack.rgba)
            SavedSettings.Set(settings, "cardBackgrounds", false)
            check()
            assert.are.equal(GAME_SPRITE, attack.spriteID)
            assert.are.equal(GAME_RGBA, attack.rgba)
            assert.are.equal(GAME_SPRITE, invention.spriteID)
            forgetWrites()
            check()
            assert.are.same({}, attack.writes)
        end
    )

    it("restores on shutdown, leaving a boosted card's rgba to the game", function()
        check()
        player.boostBySkillId = { [0] = 5 }
        attack.rgba = BOOSTED_RGBA
        CardBackgrounds.Remove()
        assert.are.equal(GAME_SPRITE, attack.spriteID)
        assert.are.equal(BOOSTED_RGBA, attack.rgba)
        assert.are.equal(GAME_RGBA, mining.rgba)
    end)

    it("touches no card on shutdown once the Skills tab is gone", function()
        check()
        forgetWrites()
        tab.loaded = false
        CardBackgrounds.Remove()
        tab.loaded = true
        assert.are.same({}, attack.writes)
        assert.are.same({}, mining.writes)
    end)

    it("checks once every 25 ticks, and only while the tab is shown", function()
        tab.grid.visibleGlobal = false
        check()
        assert.are.same({}, attack.writes)
        tab.grid.visibleGlobal = true
        for _ = 1, 24 do
            CardBackgrounds.Update(MILESTONES, settings)
        end
        assert.are.same({}, attack.writes)
        CardBackgrounds.Update(MILESTONES, settings)
        assert.are.equal(GOLD, attack.spriteID)
    end)

    it(
        "brings both border canvases back to the front every 25 ticks while shown, with cards off",
        function()
            SavedSettings.Set(settings, "cardBackgrounds", false)
            BorderLayer.Update(MILESTONES, settings)
            tab.grid.visibleGlobal = false
            check()
            assert.are.same({ "canvas 1", "canvas 2" }, tab.moves)
            tab.grid.visibleGlobal = true
            for _ = 1, 24 do
                CardBackgrounds.Update(MILESTONES, settings)
            end
            assert.are.same({ "canvas 1", "canvas 2" }, tab.moves)
            CardBackgrounds.Update(MILESTONES, settings)
            assert.are.same({ "canvas 1", "canvas 2", "canvas 1", "canvas 2" }, tab.moves)
        end
    )

    it("never reads or writes the border canvases in the card layer as cards", function()
        for _ = 1, 50 do
            BorderLayer.Update(MILESTONES, settings)
            CardBackgrounds.Update(MILESTONES, settings)
        end
        assert.are.equal(GOLD, attack.spriteID)
        for _, canvas in ipairs(tab.canvases) do
            assert.are.same({}, canvas.unknownReads)
            assert.is_nil(rawget(canvas, "sprite"))
            assert.is_nil(rawget(canvas, "rgba"))
        end
    end)

    it(
        "moves and writes no game layer, grid or tile, and writes no card while switched off",
        function()
            SavedSettings.Set(settings, "cardBackgrounds", false)
            local layers, tiles = deepCopy(tab.layers), deepCopy(tab.tiles)
            for _ = 1, 50 do
                BorderLayer.Update(MILESTONES, settings)
                CardBackgrounds.Update(MILESTONES, settings)
            end
            BorderLayer.Remove()
            assert.are.same(layers, tab.layers)
            assert.are.same(tiles, tab.tiles)
            for _, move in ipairs(tab.moves) do
                assert.are.equal("string", type(move))
            end
            for _, card in pairs(tab.cards) do
                assert.are.same({}, card.writes)
            end
        end
    )

    it(
        "shows the game's sprite, with the tint, for a sprite name the client doesn't know",
        function()
            SavedSettings.Set(settings, "cardSprites", "STATS_BACKGROUND_BUTTON_ELITE_3", "200m")
            check()
            assert.are.equal(0, writesTo(attack, "sprite"))
            assert.are.equal(0x123456FF, attack.rgba)
            assert.is_nil(CardSpriteIds.IdFor("STATS_BACKGROUND_BUTTON_ELITE_3"))
        end
    )
end)
