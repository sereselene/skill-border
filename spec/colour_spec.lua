local Colour = require("src/core/colour")

describe("colour tint", function()
    it(
        "leaves a colour alone at 0, and gives black at -1 and white at 1, keeping the alpha",
        function()
            assert.are.equal(0x3c8de080, Colour.Tint(0x3c8de080, 0))
            assert.are.equal(0x00000080, Colour.Tint(0x3c8de080, -1))
            assert.are.equal(0xffffff80, Colour.Tint(0x3c8de080, 1))
        end
    )
end)
