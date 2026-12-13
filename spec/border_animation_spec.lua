local BorderAnimation = require("src/ui/border_animation")

describe("border animation", function()
    local function noop() end

    it("allocates nothing a tick drawing borders and cards, whatever the animation", function()
        local canvas = { Clear = noop, AddRectangle = noop, AddGradientH = noop }
        ---@type AnimationKind[]
        local animations =
            { "comet", "chase", "twin", "rainbow", "charge", "breathe", "twinkle", "shimmer" }
        for _, animation in ipairs(animations) do
            for _, cardAnimation in ipairs({ "twinkle", "shimmer" }) do
                ---@type Paint
                local paint = {
                    fill = "solid",
                    colours = { 0x3c8de0ff },
                    glow = { colour = 0x3c8de0ff, strength = 3 },
                    inset = 0,
                    thickness = 1,
                    animation = animation,
                    cycle = { 0xff3b3bff, 0x3ddc5aff, 0xff3b3bff },
                    light = 0x112233ff,
                    cardAnimation = cardAnimation,
                }
                local tile = { left = 0, top = 0, width = 60, height = 27, paint = paint }
                BorderAnimation.Reset()
                BorderAnimation.Draw(canvas, { tile }, canvas, { tile })
                collectgarbage("collect")
                collectgarbage("stop")
                local before = collectgarbage("count")
                for _ = 1, 1000 do
                    BorderAnimation.Tick()
                end
                local grown = collectgarbage("count") - before
                collectgarbage("restart")
                local case = animation .. " with a card " .. cardAnimation
                assert.is_true(grown < 1, case .. " grew " .. grown .. " KB")
            end
        end
    end)
end)
