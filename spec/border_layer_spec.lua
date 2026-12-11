local BorderLayer = require("src/ui/border_layer")
local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")

describe("border layer", function()
    local tab
    local settings
    local milestones

    ---@return table[] outlines the newest canvas's outlines, left to right
    local function outlines()
        local drawn = tab.canvases[#tab.canvases].outlines
        table.sort(drawn, function(first, second)
            return first[1] < second[1]
        end)
        return drawn
    end

    ---@return table[] rectangles the newest canvas's filled rectangles, left to right
    local function rectangles()
        local drawn = tab.canvases[#tab.canvases].rectangles
        table.sort(drawn, function(first, second)
            return first[1] < second[1]
        end)
        return drawn
    end

    ---@return table[] gradients the newest canvas's gradients, the top edge first, each left to right
    local function gradients()
        local drawn = tab.canvases[#tab.canvases].gradients
        table.sort(drawn, function(first, second)
            return first[2] < second[2] or (first[2] == second[2] and first[1] < second[1])
        end)
        return drawn
    end

    ---@return integer draws how many times the newest canvas was drawn
    local function draws()
        return tab.canvases[#tab.canvases].draws
    end

    before_each(function()
        FakeClient.InstallDatabase()
        settings = SavedSettings.Load()
        tab = FakeClient.InstallSkillsTab()
        milestones = { [0] = "99", [14] = "200m" }
    end)

    after_each(function()
        BorderLayer.Remove()
        FakeClient.RemoveAll()
    end)

    it(
        "draws a border on each skill at 99 or above, in its milestone colour, and none below",
        function()
            BorderLayer.Update(milestones, settings)
            assert.are.same({
                { 0, 0, 60, 27, 1, 0xa7b0baff },
                { 120, 0, 60, 27, 1, 0x3c8de0ff },
            }, outlines())
        end
    )

    it("draws no border for a switched off milestone or a tile it can't find", function()
        settings.milestonesShown["99"] = false
        BorderLayer.Update(milestones, settings)
        assert.are.equal(1, #outlines())
        tab.tiles[2] = nil
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same({}, outlines())
    end)

    it("draws Glow as the border plus one fading outline a unit further in per strength", function()
        settings.style = "glow"
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 0, 0, 60, 27, 1, 0x3c8de0ff },
            { 1, 1, 58, 25, 1, 0x3c8de099 },
            { 2, 2, 56, 23, 1, 0x3c8de07c },
            { 3, 3, 54, 21, 1, 0x3c8de060 },
            { 4, 4, 52, 19, 1, 0x3c8de043 },
            { 5, 5, 50, 17, 1, 0x3c8de026 },
        }, outlines())
    end)

    it("starts Glow's outlines inside the border at inset 2", function()
        settings.style = "glow"
        settings.borderInset = 2
        milestones = { [0] = "110" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 2, 2, 56, 23, 1, 0xc27a3fff },
            { 3, 3, 54, 21, 1, 0xc27a3f99 },
            { 4, 4, 52, 19, 1, 0xc27a3f26 },
        }, outlines())
    end)

    it(
        "draws Ombre as side strips in its start and end colours, with gradient edges between",
        function()
            settings.style = "ombre"
            settings.ombreStartColours["120"] = 0x112233
            settings.ombreEndColours["120"] = 0x445566
            milestones = { [0] = "120" }
            BorderLayer.Update(milestones, settings)
            assert.are.same({}, outlines())
            assert.are.same({
                { 0, 1, 1, 25, 0x112233ff },
                { 59, 1, 1, 25, 0x445566ff },
            }, rectangles())
            assert.are.same({
                { 0, 0, 60, 1, 0x112233ff, 0x445566ff },
                { 0, 26, 60, 1, 0x112233ff, 0x445566ff },
            }, gradients())
        end
    )

    it("splits each edge into two meeting segments for 200m's start, end and start", function()
        settings.style = "ombre"
        settings.ombreStartColours["200m"] = 0x112233
        settings.ombreEndColours["200m"] = 0x445566
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 0, 1, 1, 25, 0x112233ff },
            { 59, 1, 1, 25, 0x112233ff },
        }, rectangles())
        assert.are.same({
            { 0, 0, 30, 1, 0x112233ff, 0x445566ff },
            { 30, 0, 30, 1, 0x445566ff, 0x112233ff },
            { 0, 26, 30, 1, 0x112233ff, 0x445566ff },
            { 30, 26, 30, 1, 0x445566ff, 0x112233ff },
        }, gradients())
    end)

    it("moves Ombre's strips and edges in at inset 2", function()
        settings.style = "ombre"
        settings.borderInset = 2
        settings.ombreStartColours["120"] = 0x112233
        settings.ombreEndColours["120"] = 0x445566
        milestones = { [0] = "120" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 2, 3, 1, 21, 0x112233ff },
            { 57, 3, 1, 21, 0x445566ff },
        }, rectangles())
        assert.are.same({
            { 2, 2, 56, 1, 0x112233ff, 0x445566ff },
            { 2, 24, 56, 1, 0x112233ff, 0x445566ff },
        }, gradients())
    end)

    it("draws Original 3 thick, growing inward from a 1 pixel border's outer edge", function()
        settings.borderThickness = 3
        milestones = { [0] = "99" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({ { 0, 0, 60, 27, 3, 0xa7b0baff } }, outlines())
    end)

    it("draws Ombre's strips 3 thick, still meeting with no gap or overlap", function()
        settings.style = "ombre"
        settings.borderThickness = 3
        settings.ombreStartColours["200m"] = 0x112233
        settings.ombreEndColours["200m"] = 0x445566
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 0, 3, 3, 21, 0x112233ff },
            { 57, 3, 3, 21, 0x112233ff },
        }, rectangles())
        assert.are.same({
            { 0, 0, 30, 3, 0x112233ff, 0x445566ff },
            { 30, 0, 30, 3, 0x445566ff, 0x112233ff },
            { 0, 24, 30, 3, 0x112233ff, 0x445566ff },
            { 30, 24, 30, 3, 0x445566ff, 0x112233ff },
        }, gradients())
    end)

    it("starts Glow's lines just inside a 3 thick border", function()
        settings.style = "glow"
        settings.borderThickness = 3
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 0, 0, 60, 27, 3, 0x3c8de0ff },
            { 3, 3, 54, 21, 1, 0x3c8de099 },
            { 4, 4, 52, 19, 1, 0x3c8de07c },
            { 5, 5, 50, 17, 1, 0x3c8de060 },
            { 6, 6, 48, 15, 1, 0x3c8de043 },
            { 7, 7, 46, 13, 1, 0x3c8de026 },
        }, outlines())
    end)

    it("moves every style in at inset 2 with thickness 3", function()
        settings.borderInset = 2
        settings.borderThickness = 3
        settings.ombreStartColours["110"] = 0x112233
        settings.ombreEndColours["110"] = 0x445566
        milestones = { [0] = "110" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({ { 2, 2, 56, 23, 3, 0xc27a3fff } }, outlines())
        settings.style = "glow"
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 2, 2, 56, 23, 3, 0xc27a3fff },
            { 5, 5, 50, 17, 1, 0xc27a3f99 },
            { 6, 6, 48, 15, 1, 0xc27a3f26 },
        }, outlines())
        settings.style = "ombre"
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 2, 5, 3, 17, 0x112233ff },
            { 55, 5, 3, 17, 0x445566ff },
        }, rectangles())
        assert.are.same({
            { 2, 2, 56, 3, 0x112233ff, 0x445566ff },
            { 2, 22, 56, 3, 0x112233ff, 0x445566ff },
        }, gradients())
    end)

    it("moves the border in from the tile edge by the inset on each side", function()
        milestones = { [0] = "99" }
        for _, inset in ipairs({ 1, 2 }) do
            settings.borderInset = inset
            BorderLayer.MarkChanged()
            BorderLayer.Update(milestones, settings)
            assert.are.same(
                { { inset, inset, 60 - inset * 2, 27 - inset * 2, 1, 0xa7b0baff } },
                outlines()
            )
        end
    end)

    it("doesn't draw again when nothing changed", function()
        BorderLayer.Update(milestones, settings)
        BorderLayer.Update(milestones, settings)
        assert.are.equal(1, draws())
    end)

    it("draws again after a milestone change", function()
        BorderLayer.Update(milestones, settings)
        milestones[8] = "99"
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.equal(2, draws())
        assert.are.equal(3, #outlines())
    end)

    it("doesn't draw again when the tab moves, but does when it resizes or scrolls", function()
        BorderLayer.Update(milestones, settings)
        tab.grid.xyGlobal = { x = 400, y = 500 }
        BorderLayer.Update(milestones, settings)
        assert.are.equal(1, draws())
        tab.grid.width = 240
        BorderLayer.Update(milestones, settings)
        assert.are.equal(2, draws())
        assert.are.same({ 240, 270 }, tab.canvases[1].size)
        tab.grid.scrollY = 27
        BorderLayer.Update(milestones, settings)
        assert.are.equal(3, draws())
    end)

    it("doesn't draw while the tab is hidden, and catches up when it shows", function()
        BorderLayer.Update(milestones, settings)
        tab.grid.visibleGlobal = false
        tab.grid.width = 240
        BorderLayer.Update(milestones, settings)
        assert.are.equal(1, draws())
        tab.grid.visibleGlobal = true
        BorderLayer.Update(milestones, settings)
        assert.are.equal(2, draws())
    end)

    it("draws on a new canvas when the tab interface unloads and loads again", function()
        BorderLayer.Update(milestones, settings)
        tab.loaded = false
        BorderLayer.Update(milestones, settings)
        tab.loaded = true
        BorderLayer.Update(milestones, settings)
        assert.are.equal(2, #tab.canvases)
        assert.are.equal(2, #outlines())
    end)

    it("destroys the canvas on shutdown, but not once the tab interface has gone", function()
        BorderLayer.Update(milestones, settings)
        BorderLayer.Remove()
        assert.is_true(tab.canvases[1].destroyed)
        BorderLayer.Update(milestones, settings)
        tab.loaded = false
        BorderLayer.Remove()
        assert.is_false(tab.canvases[2].destroyed)
    end)
end)
