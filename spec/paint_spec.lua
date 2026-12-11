local FakeClient = require("spec/support/fake_client")
local Paint = require("src/core/paint")
local SavedSettings = require("src/core/saved_settings")

describe("paint", function()
    local settings

    ---@param packed integer
    ---@return integer brightness its red, green and blue added together
    local function brightness(packed)
        return ((packed >> 24) & 0xFF) + ((packed >> 16) & 0xFF) + ((packed >> 8) & 0xFF)
    end

    before_each(function()
        FakeClient.InstallDatabase()
        settings = SavedSettings.Load()
    end)

    after_each(FakeClient.RemoveAll)

    it("paints Original as a solid border in the milestone colour, with its sparkle", function()
        assert.are.same(
            { fill = "solid", colours = { 0xd4a93cff }, icon = "sparkle", inset = 0 },
            Paint.ForMilestone("120", settings)
        )
        assert.are.same({ 0x9b6bd6ff }, Paint.ForMilestone("150", settings).colours)
    end)

    it("follows the colour and inset the player chose", function()
        settings.milestoneColours["99"] = 0x112233
        settings.borderInset = 2
        local paint = Paint.ForMilestone("99", settings)
        assert.are.same({ 0x112233ff }, paint.colours)
        assert.are.equal(2, paint.inset)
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

    it("shades Ombre from the player's milestone colour, darkest on the left", function()
        settings.style = "ombre"
        settings.milestoneColours["99"] = 0x3c8de0
        local paint = Paint.ForMilestone("99", settings)
        local colours = paint.colours
        assert.are.equal("gradient", paint.fill)
        assert.are.equal(3, #colours)
        assert.are.equal(0x3c8de0ff, colours[2])
        assert.is_true(brightness(colours[1]) < brightness(colours[2]))
        assert.is_true(brightness(colours[2]) < brightness(colours[3]))
        assert.is_nil(paint.glow)
        assert.is_nil(paint.icon)
    end)

    it("gives Ombre five shades at 200m, lightest in the middle and darkest at each end", function()
        settings.style = "ombre"
        settings.milestoneColours["200m"] = 0x5cc25c
        local colours = Paint.ForMilestone("200m", settings).colours
        assert.are.equal(5, #colours)
        assert.are.equal(0x5cc25cff, colours[2])
        assert.are.equal(0x5cc25cff, colours[4])
        assert.is_true(brightness(colours[1]) < brightness(colours[2]))
        assert.is_true(brightness(colours[3]) > brightness(colours[4]))
        assert.is_true(brightness(colours[5]) < brightness(colours[4]))
    end)

    it("draws nothing below 99, or at a milestone switched off, in any style", function()
        for _, style in ipairs({ "solid", "glow", "ombre" }) do
            settings.style = style
            settings.milestonesShown["200m"] = false
            assert.is_nil(Paint.ForMilestone(nil, settings))
            assert.is_nil(Paint.ForMilestone("200m", settings))
        end
    end)

    it("shows no icon when the icon set is None", function()
        settings.iconSet = "none"
        local paint = Paint.ForMilestone("200m", settings)
        assert.is_nil(paint.icon)
        assert.are.same({ 0x3c8de0ff }, paint.colours)
    end)
end)
