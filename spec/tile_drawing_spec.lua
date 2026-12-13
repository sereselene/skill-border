local TileDrawing = require("src/ui/tile_drawing")

describe("tile drawing", function()
    local TILE = { width = 60, height = 27 }

    ---@param paint Paint
    ---@param start integer|nil where a stretch of a whole lap starts, nil for the border and glow
    ---@return table<integer, integer> timesByPixel how many strips cover each pixel, by row * width + column
    ---@return integer strips how many strips were drawn
    local function coverage(paint, start)
        local timesByPixel, strips = {}, 0
        local function cover(_canvas, x, y, width, height)
            strips = strips + 1
            for row = y, y + height - 1 do
                for column = x, x + width - 1 do
                    local pixel = row * TILE.width + column
                    timesByPixel[pixel] = (timesByPixel[pixel] or 0) + 1
                end
            end
        end
        local canvas = { AddRectangle = cover, AddGradientH = cover }
        if start then
            local lap = assert(TileDrawing.Lap(TILE, paint))
            TileDrawing.AddStretch(canvas, 0, 0, TILE, paint, start, lap, 7)
        else
            TileDrawing.Draw(canvas, 0, 0, TILE, paint)
        end
        return timesByPixel, strips
    end

    it(
        "draws a solid border at partial alpha as four strips with no overlap, at any thickness and inset",
        function()
            for thickness = 1, 3 do
                for inset = 0, 2 do
                    local timesByPixel, strips = coverage({
                        fill = "solid",
                        colours = { 0x11223380 },
                        inset = inset,
                        thickness = thickness,
                    })
                    assert.are.equal(4, strips)
                    for row = 0, TILE.height - 1 do
                        for column = 0, TILE.width - 1 do
                            local fromEdge = math.min(
                                row,
                                column,
                                TILE.height - 1 - row,
                                TILE.width - 1 - column
                            )
                            local inBorder = fromEdge >= inset and fromEdge < inset + thickness
                            assert.are.equal(
                                inBorder and 1 or nil,
                                timesByPixel[row * TILE.width + column]
                            )
                        end
                    end
                end
            end
        end
    )

    it("never draws a glow line over the border or another line", function()
        local timesByPixel, strips = coverage({
            fill = "solid",
            colours = { 0x112233ff },
            glow = { colour = 0x11223399, strength = 5 },
            inset = 2,
            thickness = 3,
        })
        assert.are.equal(6 * 4, strips)
        for _, times in pairs(timesByPixel) do
            assert.are.equal(1, times)
        end
    end)

    it("maps a stretch clockwise from the top left corner, split at each corner", function()
        for _, frame in ipairs({
            {
                inset = 0,
                thickness = 1,
                lap = 170,
                rectangles = {
                    [5] = { { 5, 0, 10, 1, 7 } },
                    [55] = { { 55, 0, 5, 1, 7 }, { 59, 1, 1, 5, 7 } },
                    [80] = { { 59, 21, 1, 5, 7 }, { 55, 26, 5, 1, 7 } },
                    [140] = { { 0, 26, 5, 1, 7 }, { 0, 21, 1, 5, 7 } },
                    [165] = { { 0, 1, 1, 5, 7 }, { 0, 0, 5, 1, 7 } },
                    [-5] = { { 0, 1, 1, 5, 7 }, { 0, 0, 5, 1, 7 } },
                },
            },
            {
                inset = 2,
                thickness = 3,
                lap = 146,
                rectangles = {
                    [5] = { { 7, 2, 10, 3, 7 } },
                    [51] = { { 53, 2, 5, 3, 7 }, { 55, 5, 3, 5, 7 } },
                    [68] = { { 55, 17, 3, 5, 7 }, { 53, 22, 5, 3, 7 } },
                    [124] = { { 2, 22, 5, 3, 7 }, { 2, 17, 3, 5, 7 } },
                    [141] = { { 2, 5, 3, 5, 7 }, { 2, 2, 5, 3, 7 } },
                },
            },
        }) do
            local paint = { inset = frame.inset, thickness = frame.thickness }
            assert.are.equal(frame.lap, TileDrawing.Lap(TILE, paint))
            for start, expected in pairs(frame.rectangles) do
                local drawn = {}
                local canvas = {
                    AddRectangle = function(_canvas, ...)
                        table.insert(drawn, { ... })
                    end,
                }
                TileDrawing.AddStretch(canvas, 0, 0, TILE, paint, start, 10, 7)
                assert.are.same(expected, drawn)
            end
        end
    end)

    it("covers the border once in at most five rectangles for a whole lap from anywhere", function()
        for thickness = 1, 3 do
            for inset = 0, 2 do
                local paint = { colours = { 7 }, inset = inset, thickness = thickness }
                for _, start in ipairs({ 0, 30, 140, -7 }) do
                    local timesByPixel, rectangles = coverage(paint, start)
                    assert.is_true(rectangles <= 5)
                    assert.are.same(coverage(paint), timesByPixel)
                end
            end
        end
    end)
end)
