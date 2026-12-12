describe("safe calls", function()
    local Safe

    ---@param message string
    local function fail(message)
        error(message, 0)
    end

    before_each(function()
        package.loaded["src/core/safe"] = nil
        Safe = require("src/core/safe")
        stub(_G, "print")
    end)

    after_each(function()
        _G.print:revert()
    end)

    it("returns what a call that succeeds returns, printing nothing", function()
        assert.are.same({ 3, "b" }, { Safe.Call(math.max, 1, 3), Safe.Call(string.char, 98) })
        assert.stub(_G.print).was_not_called()
    end)

    it("prints a failure once with the plugin's name, and nothing when it fails again", function()
        assert.is_nil(Safe.Call(fail, "the canvas is gone"))
        Safe.Call(fail, "the canvas is gone")
        assert.stub(_G.print).was_called(1)
        assert.stub(_G.print).was_called_with("Skill Border: the canvas is gone")
        Safe.Call(fail, "the tab is gone")
        assert.stub(_G.print).was_called(2)
    end)

    it("puts a named call's name before its failure", function()
        assert.are.equal(3, Safe.CallNamed("Borders", math.max, 1, 3))
        assert.is_nil(Safe.CallNamed("Borders", fail, "the tab is gone"))
        assert.stub(_G.print).was_called_with("Skill Border: Borders: the tab is gone")
    end)
end)
