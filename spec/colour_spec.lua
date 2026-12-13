local Colour = require("src/core/colour")

describe("colour", function()
    it("blends from the start at 0 to the end at 1, keeping the start's alpha", function()
        assert.are.equal(0x10203040, Colour.Blend(0x10203040, 0x90a0b0c0, 0))
        assert.are.equal(0x50607040, Colour.Blend(0x10203040, 0x90a0b0c0, 0.5))
        assert.are.equal(0x90a0b040, Colour.Blend(0x10203040, 0x90a0b0c0, 1))
    end)
end)
