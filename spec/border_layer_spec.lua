local FakeClient = require("spec/support/fake_client")

FakeClient.InstallSprites()

local BorderLayer = require("src/ui/border_layer")
local SavedSettings = require("src/core/saved_settings")

describe("border layer", function()
    local tab
    local settings
    local milestones
    local player

    ---@return table canvas the newest main canvas
    local function mainCanvas()
        return tab.canvases[#tab.canvases - 2]
    end

    ---@return table canvas the newest card effect canvas, made just after the main one
    local function cardEffectCanvas()
        return tab.canvases[#tab.canvases - 1]
    end

    ---@return table canvas the newest animation canvas, made last
    local function animationCanvas()
        return tab.canvases[#tab.canvases]
    end

    ---@param drawn table[] rectangles, each as its AddRectangle arguments
    ---@return table[] drawn the same rectangles, left to right, then top to bottom
    local function byPlace(drawn)
        table.sort(drawn, function(first, second)
            return first[1] < second[1] or (first[1] == second[1] and first[2] < second[2])
        end)
        return drawn
    end

    ---@param canvas table|nil the newest main canvas when nil
    ---@return table[] rectangles the canvas's filled rectangles, sorted by place
    local function rectangles(canvas)
        return byPlace((canvas or mainCanvas()).rectangles)
    end

    ---@param frames table[] each as { x, y, width, height, thickness, colour }
    ---@param others table[]|nil other rectangles expected too
    ---@return table[] strips each frame's top and bottom at full width and its sides between, with the others, sorted by place
    local function strips(frames, others)
        local expected = table.move(others or {}, 1, #(others or {}), 1, {})
        for _, frame in ipairs(frames) do
            local x, y, width, height, thickness, colour = table.unpack(frame)
            local sideHeight = height - thickness * 2
            table.insert(expected, { x, y, width, thickness, colour })
            table.insert(expected, { x, y + height - thickness, width, thickness, colour })
            table.insert(expected, { x, y + thickness, thickness, sideHeight, colour })
            table.insert(
                expected,
                { x + width - thickness, y + thickness, thickness, sideHeight, colour }
            )
        end
        return byPlace(expected)
    end

    ---@param canvas table|nil the newest main canvas when nil
    ---@return table[] gradients the canvas's gradients, the top edge first, each left to right
    local function gradients(canvas)
        local drawn = (canvas or mainCanvas()).gradients
        table.sort(drawn, function(first, second)
            return first[2] < second[2] or (first[2] == second[2] and first[1] < second[1])
        end)
        return drawn
    end

    ---@return integer draws how many times the newest main canvas was drawn
    local function draws()
        return mainCanvas().draws
    end

    ---@param times integer
    local function tick(times)
        for _ = 1, times do
            BorderLayer.Update(milestones, settings)
        end
    end

    local EVERY_MILESTONE =
        { ["99"] = true, ["110"] = true, ["120"] = true, ["150"] = true, ["200m"] = true }

    ---@param ticked table<string, true> the milestones to tick in Animate at, every other one unticked
    local function animateAt(ticked)
        for milestone in pairs(settings.milestonesAnimated) do
            settings.milestonesAnimated[milestone] = ticked[milestone] == true
        end
    end

    before_each(function()
        player = FakeClient.InstallPlayer({}, true)
        FakeClient.InstallDatabase()
        settings = SavedSettings.Load()
        animateAt({})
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
            assert.are.same(
                strips({
                    { 0, 0, 60, 27, 1, 0xa7b0baff },
                    { 120, 0, 60, 27, 1, 0x3c8de0ff },
                }),
                rectangles()
            )
        end
    )

    it("draws no border for a switched off milestone or a tile it can't find", function()
        settings.milestonesShown["99"] = false
        BorderLayer.Update(milestones, settings)
        assert.are.equal(4, #rectangles())
        tab.tiles[2] = nil
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same({}, rectangles())
    end)

    it("draws Glow as the border plus one fading frame a unit further in per strength", function()
        settings.style = "glow"
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        assert.are.same(
            strips({
                { 0, 0, 60, 27, 1, 0x3c8de0ff },
                { 1, 1, 58, 25, 1, 0x3c8de099 },
                { 2, 2, 56, 23, 1, 0x3c8de07c },
                { 3, 3, 54, 21, 1, 0x3c8de060 },
                { 4, 4, 52, 19, 1, 0x3c8de043 },
                { 5, 5, 50, 17, 1, 0x3c8de026 },
            }),
            rectangles()
        )
    end)

    it("starts Glow's frames inside the border at inset 2", function()
        settings.style = "glow"
        settings.borderInset = 2
        milestones = { [0] = "110" }
        BorderLayer.Update(milestones, settings)
        assert.are.same(
            strips({
                { 2, 2, 56, 23, 1, 0xc27a3fff },
                { 3, 3, 54, 21, 1, 0xc27a3f99 },
                { 4, 4, 52, 19, 1, 0xc27a3f26 },
            }),
            rectangles()
        )
    end)

    it(
        "draws Ombre as side strips in its start and end colours, with gradient edges between",
        function()
            settings.style = "ombre"
            settings.milestoneColours["120"] = 0x112233
            settings.milestoneColours2["120"] = 0x445566
            milestones = { [0] = "120" }
            BorderLayer.Update(milestones, settings)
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
        settings.milestoneColours["200m"] = 0x112233
        settings.milestoneColours2["200m"] = 0x445566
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
        settings.milestoneColours["120"] = 0x112233
        settings.milestoneColours2["120"] = 0x445566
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
        assert.are.same(strips({ { 0, 0, 60, 27, 3, 0xa7b0baff } }), rectangles())
    end)

    it("draws Ombre's strips 3 thick, still meeting with no gap or overlap", function()
        settings.style = "ombre"
        settings.borderThickness = 3
        settings.milestoneColours["200m"] = 0x112233
        settings.milestoneColours2["200m"] = 0x445566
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
        assert.are.same(
            strips({
                { 0, 0, 60, 27, 3, 0x3c8de0ff },
                { 3, 3, 54, 21, 1, 0x3c8de099 },
                { 4, 4, 52, 19, 1, 0x3c8de07c },
                { 5, 5, 50, 17, 1, 0x3c8de060 },
                { 6, 6, 48, 15, 1, 0x3c8de043 },
                { 7, 7, 46, 13, 1, 0x3c8de026 },
            }),
            rectangles()
        )
    end)

    it("moves every style in at inset 2 with thickness 3", function()
        settings.borderInset = 2
        settings.borderThickness = 3
        settings.milestoneColours2["110"] = 0x445566
        milestones = { [0] = "110" }
        BorderLayer.Update(milestones, settings)
        assert.are.same(strips({ { 2, 2, 56, 23, 3, 0xc27a3fff } }), rectangles())
        settings.style = "glow"
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same(
            strips({
                { 2, 2, 56, 23, 3, 0xc27a3fff },
                { 5, 5, 50, 17, 1, 0xc27a3f99 },
                { 6, 6, 48, 15, 1, 0xc27a3f26 },
            }),
            rectangles()
        )
        settings.style = "ombre"
        BorderLayer.MarkChanged()
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 2, 5, 3, 17, 0xc27a3fff },
            { 55, 5, 3, 17, 0x445566ff },
        }, rectangles())
        assert.are.same({
            { 2, 2, 56, 3, 0xc27a3fff, 0x445566ff },
            { 2, 22, 56, 3, 0xc27a3fff, 0x445566ff },
        }, gradients())
    end)

    it("moves the border in from the tile edge by the inset on each side", function()
        milestones = { [0] = "99" }
        for _, inset in ipairs({ 1, 2 }) do
            settings.borderInset = inset
            BorderLayer.MarkChanged()
            BorderLayer.Update(milestones, settings)
            assert.are.same(
                strips({ { inset, inset, 60 - inset * 2, 27 - inset * 2, 1, 0xa7b0baff } }),
                rectangles()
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
        assert.are.equal(12, #rectangles())
    end)

    it("doesn't draw again when the tab moves, but does when it resizes or scrolls", function()
        BorderLayer.Update(milestones, settings)
        tab.grid.xyGlobal = { x = 400, y = 500 }
        BorderLayer.Update(milestones, settings)
        assert.are.equal(1, draws())
        tab.grid.width = 240
        BorderLayer.Update(milestones, settings)
        assert.are.equal(2, draws())
        for index = 1, 3 do
            assert.are.same({ 240, 270 }, tab.canvases[index].size)
        end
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

    local FIRST_CANVASES = { "canvas 1", "canvas 2", "canvas 3" }
    local REMADE_CANVASES = { "canvas 4", "canvas 5", "canvas 6" }

    ---@param ... table each a list of moves, in turn
    ---@return string[] moves all of them, in order
    local function movesOf(...)
        local moves = {}
        for _, each in ipairs({ ... }) do
            table.move(each, 1, #each, #moves + 1, moves)
        end
        return moves
    end

    ---@param destroyed boolean
    ---@param first integer the first of the three
    local function canvasesDestroyed(destroyed, first)
        for index = first, first + 2 do
            assert.are.equal(destroyed, tab.canvases[index].destroyed)
        end
    end

    ---@param first integer the first of the three
    local function destroyCanvases(first)
        for index = first, first + 2 do
            tab.canvases[index].destroyed = true
        end
    end

    it("makes three canvases in the card layer, main, card effects, then animation", function()
        BorderLayer.Update(milestones, settings)
        BorderLayer.Update(milestones, settings)
        assert.are.same(FIRST_CANVASES, tab.moves)
        for _, canvas in ipairs(tab.canvases) do
            assert.are.equal(2, canvas.staticID)
        end
        assert.are.equal(8, #rectangles(tab.canvases[1]))
    end)

    it("makes the canvases again when the card layer is rebuilt, and keeps animating", function()
        settings.style = "glow"
        animateAt({ ["200m"] = true })
        BorderLayer.Update(milestones, settings)
        destroyCanvases(1)
        BorderLayer.Update(milestones, settings)
        assert.are.same(movesOf(FIRST_CANVASES, REMADE_CANVASES), tab.moves)
        assert.are.same(
            strips({ { 0, 0, 60, 27, 1, 0xa7b0baff }, { 1, 1, 58, 25, 1, 0xa7b0ba99 } }),
            rectangles(tab.canvases[4])
        )
        assert.are.equal(6 * 4, #rectangles(tab.canvases[6]))
        local pulses = #tab.canvases[6].alphas
        BorderLayer.Update(milestones, settings)
        assert.are.equal(pulses + 1, #tab.canvases[6].alphas)
    end)

    it("draws on a new canvas when the tab interface unloads and loads again", function()
        BorderLayer.Update(milestones, settings)
        tab.loaded = false
        BorderLayer.Update(milestones, settings)
        tab.loaded = true
        BorderLayer.Update(milestones, settings)
        assert.are.equal(6, #tab.canvases)
        assert.are.equal(8, #rectangles())
        assert.are.same(movesOf(FIRST_CANVASES, REMADE_CANVASES), tab.moves)
    end)

    it("destroys the canvases on shutdown, but not once the tab interface has gone", function()
        BorderLayer.Update(milestones, settings)
        BorderLayer.Remove()
        canvasesDestroyed(true, 1)
        BorderLayer.Update(milestones, settings)
        local moves = #tab.moves
        tab.loaded = false
        BorderLayer.Remove()
        canvasesDestroyed(false, 4)
        assert.are.equal(moves, #tab.moves)
    end)

    it("draws Mastery as gradients, with its 200m glow inside the border", function()
        settings.style = "mastery"
        settings.colourBy = "category"
        settings.categoryColours.combat = 0x204060
        settings.categoryColours2.combat = 0x8496a8
        settings.categoryColours.gathering = 0x5cc25c
        milestones = { [0] = "110", [14] = "200m" }
        BorderLayer.Update(milestones, settings)
        local drawn = gradients()
        assert.are.same({ 0, 0, 60, 1, 0x204060ff, 0x8496a8ff }, drawn[1])
        local rainbowTop = {}
        for _, gradient in ipairs(drawn) do
            if gradient[1] >= 120 and gradient[2] == 0 then
                table.insert(rainbowTop, gradient)
            end
        end
        assert.is_true(#rainbowTop > 2)
        assert.are.equal(rainbowTop[1][5], rainbowTop[#rainbowTop][6])
        assert.are.same(
            strips({
                { 121, 1, 58, 25, 1, 0x5cc25c99 },
                { 122, 2, 56, 23, 1, 0x5cc25c60 },
                { 123, 3, 54, 21, 1, 0x5cc25c26 },
            }, {
                { 0, 1, 1, 25, 0x204060ff },
                { 59, 1, 1, 25, 0x8496a8ff },
                { 120, 1, 1, 25, 0xff3b3bff },
                { 179, 1, 1, 25, 0xff3b3bff },
            }),
            rectangles()
        )
    end)

    it("flows the rainbow round the border and back to its first colour after 150 ticks", function()
        settings.style = "mastery"
        animateAt({ ["200m"] = true })
        milestones = { [14] = "200m" }
        BorderLayer.Update(milestones, settings)
        local canvas = animationCanvas()
        local first = gradients(canvas)[1][5]
        local count = #canvas.gradients
        tick(1)
        assert.are_not.equal(first, gradients(canvas)[1][5])
        tick(149)
        assert.are.equal(first, gradients(canvas)[1][5])
        assert.are.equal(count, #canvas.gradients)
        assert.are.equal(3 * 4 + 2, #canvas.rectangles)
    end)

    it(
        "draws an animated tile on the animation canvas only, and back on the main one when off",
        function()
            settings.style = "glow"
            animateAt({ ["200m"] = true })
            BorderLayer.Update(milestones, settings)
            assert.are.same(
                strips({ { 0, 0, 60, 27, 1, 0xa7b0baff }, { 1, 1, 58, 25, 1, 0xa7b0ba99 } }),
                rectangles()
            )
            assert.are.equal(6 * 4, #rectangles(animationCanvas()))
            assert.are.equal(120, rectangles(animationCanvas())[1][1])
            animateAt({})
            BorderLayer.MarkChanged()
            BorderLayer.Update(milestones, settings)
            assert.are.equal(8 * 4, #rectangles())
            assert.are.same({}, rectangles(animationCanvas()))
        end
    )

    it(
        "pulses by fading only the animation canvas from 100% to 40% and back, then not for Ombre",
        function()
            settings.style = "glow"
            animateAt(EVERY_MILESTONE)
            BorderLayer.Update(milestones, settings)
            local canvas = animationCanvas()
            local drawn = #canvas.rectangles
            local lowest, highest = 1, 0
            for written = 2, 101 do
                tick(1)
                assert.are.equal(written, #canvas.alphas)
                lowest = math.min(lowest, canvas.alphas[written])
                highest = math.max(highest, canvas.alphas[written])
            end
            assert.are.equal(1, canvas.draws)
            assert.are.equal(drawn, #canvas.rectangles)
            assert.are.equal(1, draws())
            assert.are.near(0.4, lowest, 0.0001)
            assert.are.near(1, highest, 0.0001)
            assert.are.near(1, canvas.alphas[1], 0.0001)
            assert.are.near(1, canvas.alphas[101], 0.0001)
            tick(25)
            settings.style = "ombre"
            BorderLayer.MarkChanged()
            tick(1)
            assert.are.equal(1, canvas.alphas[#canvas.alphas])
        end
    )

    it(
        "flows by redrawing only the animated tile each tick, back to the start after 150",
        function()
            settings.style = "ombre"
            animateAt({ ["200m"] = true })
            settings.milestoneColours["200m"] = 0x112233
            settings.milestoneColours2["200m"] = 0x445566
            BorderLayer.Update(milestones, settings)
            local canvas = animationCanvas()
            local count = #canvas.gradients
            assert.are.equal(0x112233ff, gradients(canvas)[1][5])
            tick(1)
            assert.are_not.equal(0x112233ff, gradients(canvas)[1][5])
            assert.are_not.equal(0x445566ff, gradients(canvas)[1][5])
            tick(74)
            assert.are.equal(0x445566ff, gradients(canvas)[1][5])
            tick(75)
            assert.are.equal(0x112233ff, gradients(canvas)[1][5])
            assert.are.equal(151, canvas.draws)
            assert.are.equal(count, #canvas.gradients)
            for _, gradient in ipairs(canvas.gradients) do
                assert.is_true(gradient[1] >= 120)
            end
            assert.are.equal(1, draws())
            assert.are.equal(2, #gradients())
        end
    )

    it("loops Ombre from start to end and back at 99 when every milestone animates", function()
        settings.style = "ombre"
        animateAt(EVERY_MILESTONE)
        settings.milestoneColours["99"] = 0x112233
        settings.milestoneColours2["99"] = 0x445566
        milestones = { [0] = "99" }
        BorderLayer.Update(milestones, settings)
        local canvas = animationCanvas()
        assert.are.same({
            { 0, 1, 1, 25, 0x112233ff },
            { 59, 1, 1, 25, 0x112233ff },
        }, rectangles(canvas))
        local edge = gradients(canvas)
        local reachesEnd = false
        for _, gradient in ipairs(edge) do
            reachesEnd = reachesEnd or gradient[5] == 0x445566ff
        end
        assert.is_true(reachesEnd)
        assert.are.equal(0x112233ff, edge[#edge // 2][6])
    end)

    it("pulses the border and its glow lines through colours 1, 2 and 3 every 200 ticks", function()
        settings.style = "glow"
        settings.animation = "colourPulse"
        animateAt({ ["200m"] = true })
        settings.milestoneColours["200m"] = 0x102030
        settings.milestoneColours2["200m"] = 0x204060
        settings.milestoneColours3["200m"] = 0x203040
        local canvas = animationCanvas
        local function colourAt(ticks)
            tick(ticks)
            local drawn = rectangles(canvas())
            local rgb = drawn[1][5] >> 8
            for _, rectangle in ipairs(drawn) do
                assert.are.equal(rgb, rectangle[5] >> 8)
            end
            assert.are.equal(4 * 6, #drawn)
            return rgb
        end
        assert.are.equal(0x102030, colourAt(1))
        assert.are.equal(0x204060, colourAt(67))
        assert.are.equal(0x203850, colourAt(33))
        assert.are.equal(0x203040, colourAt(34))
        assert.are.equal(0x102030, colourAt(66))
        settings.milestoneColours2["200m"] = 0x406080
        settings.milestoneColours["200m"] = 0x112233
        BorderLayer.MarkChanged()
        assert.are.equal(0x112233, colourAt(1))
        assert.are.equal(0x406080, colourAt(67))
        assert.are.equal(0x203040, colourAt(67))
        assert.are.equal(0x112233, colourAt(66))
    end)

    it("draws a gradient style in one colour while it cycles", function()
        settings.animation = "colourPulse"
        animateAt(EVERY_MILESTONE)
        for _, style in ipairs({ "ombre", "mastery" }) do
            settings.style = style
            BorderLayer.MarkChanged()
            tick(2)
            assert.are.same({}, animationCanvas().gradients)
            assert.are.same({}, mainCanvas().gradients)
            assert.are.same({}, rectangles())
            local firstByTile = {}
            for _, rectangle in ipairs(rectangles(animationCanvas())) do
                local tile = rectangle[1] < 60 and 1 or 2
                firstByTile[tile] = firstByTile[tile] or rectangle[5] >> 8
                assert.are.equal(firstByTile[tile], rectangle[5] >> 8)
            end
            assert.are.equal(2, #firstByTile)
        end
    end)

    it("does no animation work when nothing animates, or while the tab is hidden", function()
        BorderLayer.Update(milestones, settings)
        local canvas = animationCanvas()
        tick(10)
        assert.are.equal(1, canvas.draws)
        assert.are.equal(1, #canvas.alphas)
        settings.style = "glow"
        animateAt(EVERY_MILESTONE)
        BorderLayer.MarkChanged()
        tick(1)
        local alphas = #canvas.alphas
        tab.grid.visibleGlobal = false
        tick(10)
        assert.are.equal(alphas, #canvas.alphas)
        tab.grid.visibleGlobal = true
        settings.style = "ombre"
        BorderLayer.MarkChanged()
        tick(1)
        local redraws = canvas.draws
        tab.grid.visibleGlobal = false
        tick(10)
        assert.are.equal(redraws, canvas.draws)
        tab.grid.visibleGlobal = true
        tick(1)
        assert.are.equal(redraws + 1, canvas.draws)
    end)

    ---@param animation string the Animation picked, at 200m on Mining only
    local function animateMining(animation)
        settings.animation = animation
        animateAt({ ["200m"] = true })
        milestones = { [14] = "200m" }
    end

    local LIGHT = 0x112233

    ---@param kind string the light picked, in colour 2
    local function runLight(kind)
        animateMining(kind)
        settings.milestoneColours2["200m"] = LIGHT
    end

    ---@param ticks integer how many more to tick first
    ---@param rgb integer|nil 0xRRGGBB, the light's when nil
    ---@return table[] lit the animation canvas's rectangles in that colour, in the order drawn
    local function litAfter(ticks, rgb)
        tick(ticks)
        local found = {}
        for _, rectangle in ipairs(animationCanvas().rectangles) do
            if rectangle[5] >> 8 == (rgb or LIGHT) then
                table.insert(found, rectangle)
            end
        end
        return found
    end

    it("runs a comet clockwise with a fainter tail behind, a lap every 120 ticks", function()
        runLight("comet")
        local start = { { 120, 0, 13, 1, 0x11223373 }, { 133, 0, 10, 1, 0x112233ff } }
        assert.are.same(start, litAfter(1))
        assert.are.same({
            { 162, 0, 13, 1, 0x11223373 },
            { 175, 0, 5, 1, 0x112233ff },
            { 179, 1, 1, 5, 0x112233ff },
        }, litAfter(30))
        assert.are.same(
            { { 167, 26, 13, 1, 0x11223373 }, { 157, 26, 10, 1, 0x112233ff } },
            litAfter(30)
        )
        assert.are.same(start, litAfter(60))
    end)

    it("runs the comet over the border at its inset and thickness", function()
        runLight("comet")
        settings.borderInset, settings.borderThickness = 2, 3
        assert.are.same(
            { { 122, 2, 13, 3, 0x11223373 }, { 135, 2, 10, 3, 0x112233ff } },
            litAfter(1)
        )
    end)

    it("chases lights 3 on and 7 off all the way round, 10 pixels every 30 ticks", function()
        runLight("chase")
        local start = litAfter(1)
        assert.are.equal(17, #start)
        assert.are.same({ 120, 0, 3, 1, 0x112233ff }, start[1])
        assert.are.same({ 130, 0, 3, 1, 0x112233ff }, start[2])
        assert.are.same({ 179, 1, 1, 3, 0x112233ff }, start[7])
        assert.are.same({ 172, 26, 3, 1, 0x112233ff }, start[10])
        assert.are.same({ 120, 8, 1, 3, 0x112233ff }, start[17])
        assert.are.same({ 125, 0, 3, 1, 0x112233ff }, litAfter(15)[1])
        assert.are.same(start, litAfter(15))
    end)

    it("runs twin comets half a lap apart, a lap every 150 ticks", function()
        runLight("twin")
        local start = { { 120, 0, 12, 1, 0x112233ff }, { 168, 26, 12, 1, 0x112233ff } }
        assert.are.same(start, litAfter(1))
        assert.are.same(
            { { 148, 0, 12, 1, 0x112233ff }, { 140, 26, 12, 1, 0x112233ff } },
            litAfter(25)
        )
        assert.are.same(start, litAfter(125))
    end)

    it("draws the still look of Original, Glow and Mastery under the light", function()
        milestones = { [14] = "200m" }
        for _, style in ipairs({ "solid", "glow", "mastery" }) do
            settings.style, settings.animation = style, "default"
            animateAt({})
            BorderLayer.MarkChanged()
            tick(1)
            local still, stillGradients = rectangles(), gradients()
            runLight("comet")
            BorderLayer.MarkChanged()
            tick(1)
            local drawn = animationCanvas().rectangles
            assert.are.same(still, byPlace({ table.unpack(drawn, 1, #still) }))
            assert.are.same(stillGradients, gradients(animationCanvas()))
            assert.is_true(#drawn > #still)
            for index = #still + 1, #drawn do
                assert.are.equal(LIGHT, drawn[index][5] >> 8)
            end
            assert.are.same({}, rectangles())
            assert.are.equal(1, animationCanvas().alphas[#animationCanvas().alphas])
        end
    end)

    it("fades Rainbow's whole border and glow through the rainbow every 150 ticks", function()
        settings.style = "glow"
        animateMining("rainbow")
        for _, step in ipairs({ { 1, 0xff3b3b }, { 25, 0xff9f1c }, { 125, 0xff3b3b } }) do
            tick(step[1])
            local drawn = rectangles(animationCanvas())
            assert.are.equal(4 * 6, #drawn)
            for _, rectangle in ipairs(drawn) do
                assert.are.equal(step[2], rectangle[5] >> 8)
            end
        end
    end)

    local MINING_EDGES =
        { { 120, 0, 60, 1 }, { 179, 1, 1, 25 }, { 120, 26, 60, 1 }, { 120, 1, 1, 25 } }

    ---@param ... integer each alpha in turn
    ---@return table[] drawn Mining's whole border in colour 1 at each alpha, clockwise from the top
    local function chargeFrames(...)
        local drawn = {}
        for _, alpha in ipairs({ ... }) do
            for _, edge in ipairs(MINING_EDGES) do
                table.insert(drawn, { edge[1], edge[2], edge[3], edge[4], 0x3c8de000 | alpha })
            end
        end
        return drawn
    end

    it("charges the border round over a faint frame, holds, then fades, every 150 ticks", function()
        settings.style = "mastery"
        animateMining("charge")
        local function drawnAfter(ticks)
            tick(ticks)
            assert.are.same({}, animationCanvas().gradients)
            return animationCanvas().rectangles
        end
        assert.are.same(chargeFrames(0x40), drawnAfter(1))
        local half = chargeFrames(0x40)
        table.insert(half, { 120, 0, 60, 1, 0x3c8de0ff })
        table.insert(half, { 179, 1, 1, 25, 0x3c8de0ff })
        assert.are.same(half, drawnAfter(41))
        for _, ticks in ipairs({ 41, 18, 20 }) do
            assert.are.same(chargeFrames(0x40, 0xff), drawnAfter(ticks))
        end
        assert.are.same(chargeFrames(0x40, 0), drawnAfter(29))
        assert.are.same(chargeFrames(0x40), drawnAfter(1))
    end)

    it("breathes a colour 1 glow from 1 line to 6 and back every 120 ticks, 255 to 64", function()
        animateMining("breathe")
        ---@param alphas integer[] each glow line's, from beside the border inward
        ---@return table[] strips Mining's border in colour 1 with those glow lines inside it
        local function glowing(alphas)
            local frames = { { 120, 0, 60, 27, 1, 0x3c8de0ff } }
            for line, alpha in ipairs(alphas) do
                local width, height = 60 - line * 2, 27 - line * 2
                table.insert(frames, { 120 + line, line, width, height, 1, 0x3c8de000 | alpha })
            end
            return strips(frames)
        end
        local oneLine, sixLines = { 0xff }, { 0xff, 0xd9, 0xb3, 0x8c, 0x66, 0x40 }
        for _, style in ipairs({ "solid", "glow" }) do
            settings.style = style
            BorderLayer.MarkChanged()
            for _, step in ipairs({ { 1, oneLine }, { 60, sixLines }, { 60, oneLine } }) do
                tick(step[1])
                assert.are.same(glowing(step[2]), rectangles(animationCanvas()))
            end
        end
        settings.animation = "default"
        animateAt({})
        BorderLayer.MarkChanged()
        tick(1)
        assert.are.same(glowing({ 0x99, 0x7c, 0x60, 0x43, 0x26 }), rectangles())
    end)

    local WHITE = 0xffffff

    ---@param lit table[] white rectangles, three to a glint
    ---@return integer[] alphas each glint's middle pixel's
    local function glintAlphas(lit)
        local alphas = {}
        for index = 2, #lit, 3 do
            table.insert(alphas, lit[index][5] & 0xff)
        end
        return alphas
    end

    it("brightens a glint from tick 77 of its 110, to full at 88, and out by 99", function()
        animateMining("twinkle")
        local glints = {
            { at = 0, alphas = { 0x73 } },
            { at = 77, alphas = {} },
            { at = 83, alphas = { 0x8b } },
            { at = 88, alphas = { 0xff } },
            { at = 94, alphas = { 0x73 } },
            { at = 99, alphas = {} },
            { at = 110, alphas = { 0x73 } },
        }
        local last = -1
        for _, glint in ipairs(glints) do
            assert.are.same(glint.alphas, glintAlphas(litAfter(glint.at - last, WHITE)))
            last = glint.at
        end
    end)

    it("staggers the 4 glints a quarter of a life apart, each in its own place", function()
        animateMining("twinkle")
        local places, count = {}, 0
        for _, ticks in ipairs({ 7, 27, 28, 27 }) do
            local lit = litAfter(ticks, WHITE)
            assert.are.same({ 0xff }, glintAlphas(lit))
            local place = lit[2][1] .. "," .. lit[2][2]
            count = count + (places[place] and 0 or 1)
            places[place] = true
        end
        assert.are.equal(4, count)
    end)

    ---@param rectangle table its AddRectangle or AddGradientH arguments
    ---@param edges table[] each edge as { x, y, width, height }
    ---@return boolean inside whether the rectangle lies within one edge
    local function inside(rectangle, edges)
        local x, y, width, height = table.unpack(rectangle)
        for _, edge in ipairs(edges) do
            local right, bottom = edge[1] + edge[3], edge[2] + edge[4]
            if x >= edge[1] and y >= edge[2] and x + width <= right and y + height <= bottom then
                return true
            end
        end
        return false
    end

    it("draws a glint as 3 pixels along the border, the ends at half the middle's alpha", function()
        animateMining("twinkle")
        local lit = litAfter(89, WHITE)
        assert.are.same({ 0x7f, 0xff, 0x7f }, {
            lit[1][5] & 0xff,
            lit[2][5] & 0xff,
            lit[3][5] & 0xff,
        })
        for index, pixel in ipairs(lit) do
            assert.are.same({ 1, 1 }, { pixel[3], pixel[4] })
            assert.is_true(inside(pixel, MINING_EDGES))
            local before = lit[index - 1] or { pixel[1] - 1, pixel[2] }
            assert.are.equal(1, math.abs(pixel[1] - before[1]) + math.abs(pixel[2] - before[2]))
        end
    end)

    it("moves each glint somewhere new each life, the same way every time", function()
        animateMining("twinkle")
        local first, second = litAfter(89, WHITE), litAfter(110, WHITE)
        assert.are.equal(3, #second)
        assert.are_not.same(first, second)
        BorderLayer.Remove()
        assert.are.same(first, litAfter(89, WHITE))
        assert.are.same(second, litAfter(110, WHITE))
    end)

    ---@param ticks integer how many more to tick first
    ---@return table[] sheen the animation canvas's gradients, then its white rectangles
    local function sheenAfter(ticks)
        local sides = litAfter(ticks, WHITE)
        return { gradients(animationCanvas()), sides }
    end

    it("sweeps a sheen slanted 1 right per 3 down across the border in 67 of 150 ticks", function()
        animateMining("shimmer")
        local none = { {}, {} }
        assert.are.same(none, sheenAfter(1))
        assert.are.same({
            { { 120, 26, 5, 1, 0xffffff8f, 0xffffff00 } },
            { { 120, 12, 1, 14, 0xffffff1c } },
        }, sheenAfter(4))
        local atTick33 = {
            {
                { 137, 0, 8, 1, 0xffffff00, 0xffffffe6 },
                { 145, 0, 8, 1, 0xffffffe6, 0xffffff00 },
                { 145, 26, 8, 1, 0xffffff00, 0xffffffe6 },
                { 153, 26, 8, 1, 0xffffffe6, 0xffffff00 },
            },
            {},
        }
        assert.are.same(atTick33, sheenAfter(29))
        assert.are.same({
            {
                { 171, 0, 8, 1, 0xffffff00, 0xffffffe6 },
                { 179, 0, 1, 1, 0xffffffe6, 0xffffffc9 },
                { 179, 26, 1, 1, 0xffffff00, 0xffffff1c },
            },
            { { 179, 1, 1, 25, 0xffffff73 } },
        }, sheenAfter(27))
        assert.are.same(none, sheenAfter(7))
        assert.are.same(none, sheenAfter(33))
        assert.are.same(atTick33, sheenAfter(83))
    end)

    it("lights only the border's pixels at any Thickness and Inset, none from tick 67", function()
        animateMining("shimmer")
        for _, sizes in ipairs({ { 0, 1 }, { 2, 3 } }) do
            local inset, thickness = sizes[1], sizes[2]
            settings.borderInset, settings.borderThickness = inset, thickness
            BorderLayer.Remove()
            local x, width, height = 120 + inset, 60 - inset * 2, 27 - inset * 2
            local side = height - thickness * 2
            local edges = {
                { x, inset, width, thickness },
                { x, inset + height - thickness, width, thickness },
                { x, inset + thickness, thickness, side },
                { x + width - thickness, inset + thickness, thickness, side },
            }
            local litTicks = 0
            for at = 0, 149 do
                local drawn = sheenAfter(1)
                table.move(drawn[2], 1, #drawn[2], #drawn[1] + 1, drawn[1])
                for _, lit in ipairs(drawn[1]) do
                    assert.is_true(inside(lit, edges) and at < 67)
                end
                litTicks = litTicks + (#drawn[1] > 0 and 1 or 0)
            end
            assert.is_true(litTicks > 50)
        end
    end)

    it("draws the still look of Original and Mastery under Twinkle and Shimmer", function()
        milestones = { [14] = "200m" }
        for _, style in ipairs({ "solid", "mastery" }) do
            for _, kind in ipairs({ "twinkle", "shimmer" }) do
                settings.style, settings.animation = style, "default"
                animateAt({})
                BorderLayer.MarkChanged()
                tick(1)
                local still, stillGradients = rectangles(), gradients()
                BorderLayer.Remove()
                animateMining(kind)
                tick(34)
                local canvas, stillCount = animationCanvas(), #stillGradients
                local drawn, drawnGradients = canvas.rectangles, canvas.gradients
                assert.are.same(still, byPlace({ table.unpack(drawn, 1, #still) }))
                local under = { gradients = { table.unpack(drawnGradients, 1, stillCount) } }
                assert.are.same(stillGradients, gradients(under))
                local effect = { table.unpack(drawn, #still + 1) }
                table.move(drawnGradients, stillCount + 1, #drawnGradients, #effect + 1, effect)
                assert.is_true(#effect > 0)
                for _, lit in ipairs(effect) do
                    assert.are.equal(WHITE, lit[#lit] >> 8)
                end
            end
        end
    end)

    ---@param kind string the Card animation picked, at 200m on Mining only
    local function animateCard(kind)
        settings.cardAnimation = kind
        animateMining("default")
    end

    ---@param drawn table[] the card effect canvas's rectangles, five to a glint
    ---@return integer[] alphas each glint's middle pixel's
    local function cardGlintAlphas(drawn)
        local alphas = {}
        for first = 1, #drawn, 5 do
            table.insert(alphas, drawn[first][5] & 0xff)
        end
        return alphas
    end

    ---@param edge integer the border's inset plus thickness
    ---@return table[] edges Mining's card inside its border, as the one edge inside can check
    local function insideMiningCard(edge)
        return { { 120 + edge, edge, 60 - edge * 2, 27 - edge * 2 } }
    end

    it("clears the card effect canvas once and leaves it while no card animates", function()
        runLight("comet")
        tick(50)
        local canvas = cardEffectCanvas()
        local function untouched(clears)
            return { clears, {}, {}, {} }
        end
        local drawn = { canvas.draws, canvas.rectangles, canvas.gradients, canvas.alphas }
        assert.are.same(untouched(1), drawn)
        settings.cardAnimation = "twinkle"
        animateAt({})
        BorderLayer.MarkChanged()
        tick(50)
        drawn = { canvas.draws, canvas.rectangles, canvas.gradients, canvas.alphas }
        assert.are.same(untouched(2), drawn)
    end)

    it("draws card glints as pluses inside the border, a quarter of a life apart", function()
        animateCard("twinkle")
        for _, sizes in ipairs({ { 0, 1 }, { 2, 3 } }) do
            settings.borderInset, settings.borderThickness = sizes[1], sizes[2]
            BorderLayer.Remove()
            local area, peaks, places = insideMiningCard(sizes[1] + sizes[2]), {}, {}
            for at = 0, 439 do
                tick(1)
                local drawn = cardEffectCanvas().rectangles
                for first = 1, #drawn, 5 do
                    local x, y, _, _, colour = table.unpack(drawn[first])
                    local half = 0xffffff00 | (colour & 0xff) // 2
                    assert.are.same({
                        { x, y, 1, 1, colour },
                        { x - 1, y, 1, 1, half },
                        { x + 1, y, 1, 1, half },
                        { x, y - 1, 1, 1, half },
                        { x, y + 1, 1, 1, half },
                    }, { table.unpack(drawn, first, first + 4) })
                    for index = first, first + 4 do
                        assert.is_true(inside(drawn[index], area))
                    end
                    if colour == 0xffffffff then
                        table.insert(peaks, at)
                        places[at] = x .. "," .. y
                    end
                end
            end
            local each = { 6, 33, 61, 88 }
            local expected = {}
            for life = 0, 3 do
                for _, at in ipairs(each) do
                    table.insert(expected, at + life * 110)
                end
            end
            assert.are.same(expected, peaks)
            assert.are_not.equal(places[88], places[198])
        end
    end)

    it("sweeps the sheen across the card in bands of 3 rows, clipped inside the border", function()
        animateCard("shimmer")
        ---@param band fun(row: integer): table|nil each band's rising or falling gradient, from row 0 down
        ---@return table[] gradients the card's 9 bands, rows 1 to 25 in steps of 3, none for nil
        local function bands(band)
            local drawn = {}
            for row = 0, 8 do
                local top = math.max(row * 3, 1)
                local gradient = band(row)
                if gradient then
                    gradient[2], gradient[4] = top, math.min(row * 3 + 3, 26) - top
                    table.insert(drawn, gradient)
                end
            end
            return drawn
        end
        local function sheenAt(ticks)
            tick(ticks)
            return cardEffectCanvas().gradients
        end
        assert.are.same({}, sheenAt(1))
        local entering = { 0x1c, 0x39, 0x56, 0x73 }
        local atTick4 = bands(function(row)
            local alpha = entering[row - 4]
            return alpha and { 121, 0, row - 4, 0, 0xffffff00 | alpha, 0xffffff00 }
        end)
        assert.are.same(atTick4, sheenAt(4))
        local rising = bands(function(row)
            return { 137 + row, 0, 8, 0, 0xffffff00, 0xffffffe6 }
        end)
        local atTick33 = {}
        for _, gradient in ipairs(rising) do
            local x, y, _, height = table.unpack(gradient)
            table.insert(atTick33, gradient)
            table.insert(atTick33, { x + 8, y, 8, height, 0xffffffe6, 0xffffff00 })
        end
        assert.are.same(atTick33, sheenAt(29))
        local leaving = { 0xe6, 0xc9, 0xac, 0x8f, 0x73, 0x56, 0x39, 0x1c }
        local atTick60 = bands(function(row)
            local alpha = leaving[row + 1]
            return alpha and { 171 + row, 0, 8 - row, 0, 0xffffff00, 0xffffff00 | alpha }
        end)
        assert.are.same(atTick60, sheenAt(27))
        tick(6)
        for _ = 67, 149 do
            assert.are.same({}, sheenAt(1))
        end
    end)

    it("keeps the card's sheen inside the border at any size, none from tick 67", function()
        animateCard("shimmer")
        for _, sizes in ipairs({ { 0, 1 }, { 2, 3 } }) do
            settings.borderInset, settings.borderThickness = sizes[1], sizes[2]
            BorderLayer.Remove()
            local area, litTicks = insideMiningCard(sizes[1] + sizes[2]), 0
            for at = 0, 149 do
                tick(1)
                local drawn = cardEffectCanvas().gradients
                for _, gradient in ipairs(drawn) do
                    assert.is_true(inside(gradient, area) and at < 67)
                end
                litTicks = litTicks + (#drawn > 0 and 1 or 0)
            end
            assert.is_true(litTicks > 50)
        end
    end)

    it("animates the card on every Card style while ticked, and not while boosted", function()
        for _, cardStyle in ipairs({ "off", "solid", "ombre", "edge" }) do
            settings.cardStyle = cardStyle
            animateCard("shimmer")
            BorderLayer.Remove()
            tick(34)
            assert.is_true(#cardEffectCanvas().gradients > 0)
        end
        player.boostBySkillId[14] = 2
        tick(25)
        assert.are.same({}, cardEffectCanvas().gradients)
        player.boostBySkillId[14] = nil
        tick(25)
        assert.is_true(#cardEffectCanvas().gradients > 0)
        animateAt({ ["150"] = true })
        BorderLayer.MarkChanged()
        tick(1)
        assert.are.same({}, cardEffectCanvas().gradients)
    end)

    it("draws card effects on the middle canvas, never fading with a pulsing border", function()
        settings.style = "glow"
        animateCard("twinkle")
        assert.are.same({}, litAfter(89, WHITE))
        assert.are.same({ 0xff }, cardGlintAlphas(tab.canvases[2].rectangles))
        assert.are.same({}, tab.canvases[2].alphas)
        assert.is_true(#tab.canvases[3].alphas > 50)
    end)

    it("times card glints and sweeps the card's sheen exactly as the border's", function()
        animateMining("twinkle")
        settings.cardAnimation = "twinkle"
        for _ = 0, 219 do
            local border = glintAlphas(litAfter(1, WHITE))
            assert.are.same(border, cardGlintAlphas(cardEffectCanvas().rectangles))
        end
        BorderLayer.Remove()
        settings.animation, settings.cardAnimation = "shimmer", "shimmer"
        tick(34)
        local border, card = gradients(animationCanvas()), cardEffectCanvas().gradients
        local lefts = { 137, 145, 145, 153 }
        assert.are.same(lefts, { border[1][1], border[2][1], border[3][1], border[4][1] })
        assert.are.same(lefts, { card[1][1], card[2][1], card[17][1], card[18][1] })
    end)

    it("draws a hidden 200m as 120 and a hidden 99 as nothing, even when animated", function()
        settings.style = "glow"
        settings.milestonesShown["99"] = false
        settings.milestonesShown["200m"] = false
        animateAt(EVERY_MILESTONE)
        for _, animation in ipairs({ "default", "colourPulse" }) do
            settings.animation = animation
            BorderLayer.MarkChanged()
            tick(2)
            assert.are.same({}, rectangles())
            local animated = rectangles(animationCanvas())
            assert.are.equal(4 * 4, #animated)
            for _, rectangle in ipairs(animated) do
                assert.is_true(rectangle[1] >= 60)
            end
        end
    end)

    ---@param count integer how many rectangles the cards drew
    ---@return table[] cards the main canvas's first count rectangles, sorted by place
    ---@return table[] borders the rest, sorted by place
    local function cardsThenBorders(count)
        local drawn = mainCanvas().rectangles
        return byPlace({ table.unpack(drawn, 1, count) }),
            byPlace({ table.unpack(drawn, count + 1) })
    end

    local SOLID_CARDS = { { 0, 0, 60, 27, 0x3b4148ff }, { 120, 0, 60, 27, 0x13345aff } }

    it("draws Solid cards in card colour 1 on the main canvas before any border", function()
        settings.cardStyle = "solid"
        BorderLayer.Update(milestones, settings)
        local cards, borders = cardsThenBorders(2)
        assert.are.same(SOLID_CARDS, cards)
        assert.are.same(
            strips({ { 0, 0, 60, 27, 1, 0xa7b0baff }, { 120, 0, 60, 27, 1, 0x3c8de0ff } }),
            borders
        )
    end)

    it("draws Ombre cards as one gradient from card colour 1 to 2", function()
        settings.cardStyle = "ombre"
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 0, 0, 60, 27, 0x3b4148ff, 0x6b737cff },
            { 120, 0, 60, 27, 0x13345aff, 0x2a65a8ff },
        }, gradients())
        assert.are.equal(8, #rectangles())
    end)

    local EDGE_ALPHAS = { 0xff, 0xe4, 0xc8, 0xad, 0x92, 0x77, 0x5b, 0x40 }

    ---@param x integer the card's left on the canvas
    ---@param y integer the card's top on the canvas
    ---@param rgb integer 0xRRGGBB, card colour 1
    ---@return table[] strips Edge's 8 lines on a 60 by 27 card, from its outer pixel inward
    local function edgeLines(x, y, rgb)
        local frames = {}
        for line, alpha in ipairs(EDGE_ALPHAS) do
            local offset = line - 1
            local width, height = 60 - offset * 2, 27 - offset * 2
            table.insert(frames, { x + offset, y + offset, width, height, 1, rgb << 8 | alpha })
        end
        return strips(frames)
    end

    it("draws Edge as eight lines of card colour 1 fading in from the card's edge", function()
        settings.cardStyle = "edge"
        milestones = { [0] = "99" }
        BorderLayer.Update(milestones, settings)
        local cards, borders = cardsThenBorders(32)
        assert.are.same(edgeLines(0, 0, 0x3b4148), cards)
        assert.are.same(strips({ { 0, 0, 60, 27, 1, 0xa7b0baff } }), borders)
    end)

    it("draws Edge from the card's edge under Glow at 150, Thickness 2 and Inset 1", function()
        settings.cardStyle = "edge"
        settings.style = "glow"
        settings.borderThickness = 2
        settings.borderInset = 1
        milestones = { [26] = "150" }
        BorderLayer.Update(milestones, settings)
        local cards, borders = cardsThenBorders(32)
        assert.are.same(edgeLines(120, 216, 0x36234f), cards)
        assert.are.same(
            strips({
                { 121, 217, 58, 25, 2, 0x9b6bd6ff },
                { 123, 219, 54, 21, 1, 0x9b6bd699 },
                { 124, 220, 52, 19, 1, 0x9b6bd673 },
                { 125, 221, 50, 17, 1, 0x9b6bd64c },
                { 126, 222, 48, 15, 1, 0x9b6bd626 },
            }),
            borders
        )
    end)

    it("draws Edge from the card's edge, then Mastery's 200m border and glow", function()
        settings.cardStyle = "edge"
        settings.style = "mastery"
        milestones = { [0] = "200m" }
        BorderLayer.Update(milestones, settings)
        local cards, borders = cardsThenBorders(32)
        assert.are.same(edgeLines(0, 0, 0x13345a), cards)
        assert.are.equal(2 + 3 * 4, #borders)
    end)

    it("draws only the Edge lines with room on an 11 pixel card, Glow at 200m", function()
        settings.cardStyle = "edge"
        settings.style = "glow"
        settings.borderThickness = 3
        settings.borderInset = 2
        milestones = { [0] = "200m" }
        tab.cards[0] = { width = 60, height = 11, xyGlobal = { x = 105, y = 130 } }
        BorderLayer.Update(milestones, settings)
        for _, drawn in ipairs({ mainCanvas().rectangles, mainCanvas().gradients }) do
            for _, shape in ipairs(drawn) do
                assert.is_true(shape[3] > 0 and shape[4] > 0)
            end
        end
        assert.are.equal(5 * 4 + 6 * 4, #mainCanvas().rectangles)
        assert.are.same(
            strips({
                { 0, 0, 60, 11, 1, 0x13345aff },
                { 1, 1, 58, 9, 1, 0x13345ae4 },
                { 2, 2, 56, 7, 1, 0x13345ac8 },
                { 3, 3, 54, 5, 1, 0x13345aad },
                { 4, 4, 52, 3, 1, 0x13345a92 },
            }),
            (cardsThenBorders(20))
        )
    end)

    it("draws a card in the card sprite's own bounds, and none when they can't be read", function()
        settings.cardStyle = "solid"
        milestones = { [0] = "99" }
        tab.cards[0] = { width = 50, height = 20, xyGlobal = { x = 110, y = 133 } }
        BorderLayer.Update(milestones, settings)
        assert.are.same({ 5, 3, 50, 20, 0x3b4148ff }, mainCanvas().rectangles[1])
        tab.cards[0] = nil
        BorderLayer.MarkChanged()
        tick(1)
        assert.are.same(strips({ { 0, 0, 60, 27, 1, 0xa7b0baff } }), rectangles())
        for _, canvas in ipairs(tab.canvases) do
            assert.are.same({}, canvas.unknownReads)
        end
    end)

    it("keeps cards on the main canvas, never on the animation canvas", function()
        settings.cardStyle = "solid"
        settings.style = "mastery"
        settings.animation = "colourPulse"
        animateAt(EVERY_MILESTONE)
        tick(2)
        assert.are.same(SOLID_CARDS, rectangles())
        assert.is_true(#animationCanvas().rectangles > 0)
        for _, rectangle in ipairs(animationCanvas().rectangles) do
            assert.are_not.equal(27, rectangle[4])
        end
    end)

    it("draws the game's card for a skill within 25 ticks of a boost, and back after", function()
        settings.cardStyle = "solid"
        BorderLayer.Update(milestones, settings)
        local redraws = draws()
        player.boostBySkillId[0] = 2
        tick(23)
        assert.are.equal(redraws, draws())
        tick(1)
        assert.are.same({ SOLID_CARDS[2] }, (cardsThenBorders(1)))
        assert.are.equal(1 + 8, #mainCanvas().rectangles)
        player.boostBySkillId[0] = -3
        tick(25)
        assert.are.equal(redraws + 1, draws())
        player.boostBySkillId[0] = nil
        tick(25)
        assert.are.same(SOLID_CARDS, (cardsThenBorders(2)))
    end)

    it("brings the canvases back to the front in order every 25 ticks, only while shown", function()
        BorderLayer.Update(milestones, settings)
        tick(23)
        assert.are.same(FIRST_CANVASES, tab.moves)
        tick(1)
        assert.are.same(movesOf(FIRST_CANVASES, FIRST_CANVASES), tab.moves)
        tab.grid.visibleGlobal = false
        tick(50)
        assert.are.equal(6, #tab.moves)
    end)

    ---@return table[] icons each sprite still there, as { x, y, width, height, what was set as its sprite }, sorted by place
    local function icons()
        local shown = {}
        for _, sprite in ipairs(tab.sprites) do
            if not sprite.destroyed then
                local x, y = table.unpack(sprite.position)
                local width, height = table.unpack(sprite.size)
                table.insert(shown, { x, y, width, height, sprite.sprite })
            end
        end
        return byPlace(shown)
    end

    it("puts icons in the card layer in front of the canvases, right of the top level", function()
        settings.maxLevelIcon, settings.maxXpIcon = "sparkle", "dragon"
        milestones = { [0] = "120", [8] = "110", [14] = "200m", [26] = "120" }
        BorderLayer.Update(milestones, settings)
        assert.are.same({ { 47, 32, 14, 13, 14841 }, { 167, 32, 14, 13, 14845 } }, icons())
        assert.are.same(movesOf(FIRST_CANVASES, { "sprite 1", "sprite 2" }), tab.moves)
        for _, sprite in ipairs(tab.sprites) do
            assert.are.same({ 2, true }, { sprite.staticID, sprite.clickthrough })
        end
    end)

    it("puts an icon at 42, 2 on a card whose top level can't be read, inside the card", function()
        settings.maxLevelIcon = "gem"
        milestones = { [0] = "120", [1] = "120", [2] = "120" }
        tab.topLevels[0] = { width = 10, height = 11, xyGlobal = { x = 125, y = 133 } }
        tab.topLevels[3] = { width = 18, height = 11, xyGlobal = { x = 145, y = 158 } }
        tab.topLevels[6] = nil
        BorderLayer.Update(milestones, settings)
        assert.are.same({
            { 35, 33, 14, 13, 14838 },
            { 47, 86, 14, 13, 14838 },
            { 51, 58, 14, 13, 14838 },
        }, icons())
    end)

    it("makes an icon only on a redraw, changing it there and removing it when it goes", function()
        settings.maxLevelIcon = "sparkle"
        milestones = { [0] = "120" }
        tick(30)
        settings.maxLevelIcon = "star"
        tick(1)
        assert.are.same({ { 47, 32, 14, 13, 14841 } }, icons())
        BorderLayer.MarkChanged()
        tab.grid.scrollY = 27
        tab.cards[0].xyGlobal.y = 103
        tab.topLevels[0].xyGlobal.y = 105
        tick(1)
        assert.are.same({ { 47, 5, 14, 13, 14839 } }, icons())
        assert.are.equal(1, #tab.sprites)
        milestones[0] = "110"
        BorderLayer.MarkChanged()
        tick(1)
        assert.are.same({}, icons())
        assert.are.equal(1, #tab.sprites)
    end)

    it("makes icons again after the card layer is rebuilt, in front of the new canvases", function()
        settings.maxXpIcon = "dragon"
        BorderLayer.Update(milestones, settings)
        destroyCanvases(1)
        tab.sprites[1].destroyed = true
        BorderLayer.Update(milestones, settings)
        assert.are.same({ { 167, 32, 14, 13, 14845 } }, icons())
        assert.are.same(
            movesOf(FIRST_CANVASES, { "sprite 1" }, REMADE_CANVASES, { "sprite 2" }),
            tab.moves
        )
    end)

    it("brings the icons back to the front after the canvases every 25 ticks", function()
        settings.maxXpIcon = "dragon"
        tick(25)
        local each = movesOf(FIRST_CANVASES, { "sprite 1" })
        assert.are.same(movesOf(each, each), tab.moves)
    end)

    it("destroys the icons on shutdown, and forgets them when the tab interface goes", function()
        settings.maxXpIcon = "dragon"
        BorderLayer.Update(milestones, settings)
        BorderLayer.Remove()
        assert.is_true(tab.sprites[1].destroyed)
        BorderLayer.Update(milestones, settings)
        tab.loaded = false
        BorderLayer.Update(milestones, settings)
        tab.loaded = true
        BorderLayer.Update(milestones, settings)
        assert.is_false(tab.sprites[2].destroyed)
        assert.are.equal(3, #tab.sprites)
        assert.are.same(tab.sprites[2].position, tab.sprites[3].position)
    end)
end)
