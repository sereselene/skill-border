local TileDrawing = require("src/ui/tile_drawing")

describe("tile drawing", function()
    local TILE = { width = 60, height = 27 }

    ---@param paint Paint
    ---@return table<integer, integer> timesByPixel how many strips cover each pixel, by row * width + column
    ---@return integer strips how many strips were drawn
    local function coverage(paint)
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
        TileDrawing.Draw({ AddRectangle = cover, AddGradientH = cover }, 0, 0, TILE, paint)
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
end)
