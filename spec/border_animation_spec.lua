local BorderAnimation = require("src/ui/border_animation")

describe("border animation", function()
    local function noop() end

    it("allocates nothing while a light runs over a glowing border, for each light", function()
        local canvas = { Clear = noop, AddRectangle = noop, AddGradientH = noop }
        ---@type LightKind[]
        local lights = { "comet", "chase", "twin" }
        for _, light in ipairs(lights) do
            ---@type Paint
            local paint = {
                fill = "solid",
                colours = { 0x3c8de0ff },
                glow = { colour = 0x3c8de0ff, strength = 3 },
                inset = 0,
                thickness = 1,
                animation = light,
                light = 0x112233ff,
            }
            local tile = { left = 0, top = 0, width = 60, height = 27, paint = paint }
            BorderAnimation.Reset()
            BorderAnimation.Draw(canvas, { tile })
            collectgarbage("collect")
            collectgarbage("stop")
            local before = collectgarbage("count")
            for _ = 1, 1000 do
                BorderAnimation.Tick()
            end
            local grown = collectgarbage("count") - before
            collectgarbage("restart")
            assert.is_true(grown < 1, light .. " grew " .. grown .. " KB")
        end
    end)
end)
