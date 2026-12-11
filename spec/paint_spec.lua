local FakeClient = require("spec/support/fake_client")
local Paint = require("src/core/paint")
local SavedSettings = require("src/core/saved_settings")

describe("paint", function()
    local settings

    before_each(function()
        FakeClient.InstallDatabase()
        settings = SavedSettings.Load()
    end)

    after_each(FakeClient.RemoveAll)

    it("paints Original as a solid border in the milestone colour, with its sparkle", function()
        assert.are.same(
            { fill = "solid", colours = { 0xd4a93cff }, icon = "sparkle", inset = 0, thickness = 1 },
            Paint.ForMilestone("120", settings)
        )
        assert.are.same({ 0x9b6bd6ff }, Paint.ForMilestone("150", settings).colours)
    end)

    it("follows the colour, inset and thickness the player chose", function()
        settings.milestoneColours["99"] = 0x112233
        settings.borderInset = 2
        settings.borderThickness = 3
        local paint = Paint.ForMilestone("99", settings)
        assert.are.same({ 0x112233ff }, paint.colours)
        assert.are.equal(2, paint.inset)
        assert.are.equal(3, paint.thickness)
    end)

    it("gives Original no glow, and Glow a glow in the milestone colour that grows", function()
        assert.is_nil(Paint.ForMilestone("200m", settings).glow)
        settings.style = "glow"
        for strength, milestone in ipairs({ "99", "110", "120", "150", "200m" }) do
            local paint = Paint.ForMilestone(milestone, settings)
            assert.are.same({ colour = paint.colours[1], strength = strength }, paint.glow)
        end
        assert.is_nil(Paint.ForMilestone("200m", settings).icon)
    end)

    it(
        "runs Ombre from the saved start colour to the saved end colour, and back at 200m",
        function()
            settings.style = "ombre"
            settings.ombreStartColours["120"] = 0x112233
            settings.ombreEndColours["120"] = 0x445566
            settings.ombreStartColours["200m"] = 0x778899
            settings.ombreEndColours["200m"] = 0xaabbcc
            local paint = Paint.ForMilestone("120", settings)
            assert.are.equal("gradient", paint.fill)
            assert.are.same({ 0x112233ff, 0x445566ff }, paint.colours)
            assert.is_nil(paint.glow)
            assert.is_nil(paint.icon)
            assert.are.same(
                { 0x778899ff, 0xaabbccff, 0x778899ff },
                Paint.ForMilestone("200m", settings).colours
            )
        end
    )

    it("keeps Ombre's colours and the milestone colours apart", function()
        settings.style = "ombre"
        local ombre = Paint.ForMilestone("120", settings).colours
        settings.milestoneColours["120"] = 0x123456
        assert.are.same(ombre, Paint.ForMilestone("120", settings).colours)
        settings.ombreStartColours["120"] = 0x654321
        settings.ombreEndColours["120"] = 0x111111
        for _, style in ipairs({ "solid", "glow" }) do
            settings.style = style
            assert.are.same({ 0x123456ff }, Paint.ForMilestone("120", settings).colours)
        end
    end)

    it("draws nothing below 99, or at a milestone switched off, in any style", function()
        for _, style in ipairs({ "solid", "glow", "ombre" }) do
            settings.style = style
            settings.milestonesShown["200m"] = false
            assert.is_nil(Paint.ForMilestone(nil, settings))
            assert.is_nil(Paint.ForMilestone("200m", settings))
        end
    end)

    it("moves Glow with a pulse and Ombre with a flow, only where the setting allows", function()
        for style, animation in pairs({ glow = "pulse", ombre = "flow" }) do
            settings.style = style
            settings.animation = "milestone200m"
            assert.are.equal(animation, Paint.ForMilestone("200m", settings).animation)
            assert.is_nil(Paint.ForMilestone("150", settings).animation)
            settings.animation = "everyMilestone"
            assert.are.equal(animation, Paint.ForMilestone("99", settings).animation)
            settings.animation = "off"
            assert.is_nil(Paint.ForMilestone("200m", settings).animation)
        end
        settings.style = "solid"
        settings.animation = "everyMilestone"
        assert.is_nil(Paint.ForMilestone("200m", settings).animation)
    end)

    it("shows no icon when the icon set is None", function()
        settings.iconSet = "none"
        local paint = Paint.ForMilestone("200m", settings)
        assert.is_nil(paint.icon)
        assert.are.same({ 0x3c8de0ff }, paint.colours)
    end)
end)
