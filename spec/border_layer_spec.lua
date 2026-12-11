local BorderLayer = require("src/ui/border_layer")
local FakeClient = require("spec/support/fake_client")
local Paint = require("src/core/paint")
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

    it("draws Ombre as side strips in its end shades and gradient edges that meet", function()
        settings.style = "ombre"
        milestones = { [0] = "120" }
        BorderLayer.Update(milestones, settings)
        local colours = Paint.ForMilestone("120", settings).colours
        assert.are.same({}, outlines())
        assert.are.same({
            { 0, 1, 1, 25, colours[1] },
            { 59, 1, 1, 25, colours[3] },
        }, rectangles())
        assert.are.same({
            { 0, 0, 30, 1, colours[1], colours[2] },
            { 30, 0, 30, 1, colours[2], colours[3] },
            { 0, 26, 30, 1, colours[1], colours[2] },
            { 30, 26, 30, 1, colours[2], colours[3] },
        }, gradients())
    end)

    it("splits each edge into four meeting segments for Ombre's five shades at 200m", function()
        settings.style = "ombre"
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        local colours = Paint.ForMilestone("200m", settings).colours
        local drawn = gradients()
        assert.are.equal(8, #drawn)
        for index, gradient in ipairs(drawn) do
            local segment = (index - 1) % 4 + 1
            local edge = index <= 4 and 0 or 26
            assert.are.same(
                { (segment - 1) * 15, edge, 15, 1, colours[segment], colours[segment + 1] },
                gradient
            )
        end
    end)

    it("moves Ombre's strips and edges in at inset 2", function()
        settings.style = "ombre"
        settings.borderInset = 2
        milestones = { [0] = "120" }
        BorderLayer.Update(milestones, settings)
        local colours = Paint.ForMilestone("120", settings).colours
        assert.are.same({
            { 2, 3, 1, 21, colours[1] },
            { 57, 3, 1, 21, colours[3] },
        }, rectangles())
        assert.are.same({
            { 2, 2, 28, 1, colours[1], colours[2] },
            { 30, 2, 28, 1, colours[2], colours[3] },
            { 2, 24, 28, 1, colours[1], colours[2] },
            { 30, 24, 28, 1, colours[2], colours[3] },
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
