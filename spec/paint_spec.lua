local FakeClient = require("spec/support/fake_client")
local Paint = require("src/core/paint")
local SavedSettings = require("src/core/saved_settings")
local Styles = require("src/data/styles")
local XpTable = require("src/data/xp_table")

describe("paint", function()
    local settings

    before_each(function()
        FakeClient.InstallDatabase()
        settings = SavedSettings.Load()
    end)

    after_each(FakeClient.RemoveAll)

    it("paints Original as a solid border in the milestone colour", function()
        assert.are.same(
            { fill = "solid", colours = { 0xd4a93cff }, inset = 0, thickness = 1 },
            Paint.ForMilestone("120", settings, "combat")
        )
        assert.are.same({ 0x9b6bd6ff }, Paint.ForMilestone("150", settings, "combat").colours)
    end)

    it("follows the colour, inset and thickness the player chose", function()
        settings.milestoneColours["99"] = 0x112233
        settings.borderInset = 2
        settings.borderThickness = 3
        local paint = assert(Paint.ForMilestone("99", settings, "combat"))
        assert.are.same({ 0x112233ff }, paint.colours)
        assert.are.equal(2, paint.inset)
        assert.are.equal(3, paint.thickness)
    end)

    it("gives Original no glow, and Glow a glow in the milestone colour that grows", function()
        assert.is_nil(Paint.ForMilestone("200m", settings, "combat").glow)
        settings.style = "glow"
        for strength, row in ipairs(XpTable.MILESTONES) do
            local paint = assert(Paint.ForMilestone(row.milestone, settings, "combat"))
            assert.are.same({ colour = paint.colours[1], strength = strength }, paint.glow)
        end
    end)

    it("runs Ombre from colour 1 to colour 2, and back to colour 1 at 200m", function()
        settings.style = "ombre"
        settings.milestoneColours["120"] = 0x112233
        settings.milestoneColours2["120"] = 0x445566
        settings.milestoneColours3["120"] = 0x998877
        settings.milestoneColours["200m"] = 0x778899
        settings.milestoneColours2["200m"] = 0xaabbcc
        settings.milestoneColours3["200m"] = 0x998877
        local paint = assert(Paint.ForMilestone("120", settings, "combat"))
        assert.are.equal("gradient", paint.fill)
        assert.are.same({ 0x112233ff, 0x445566ff }, paint.colours)
        assert.is_nil(paint.glow)
        assert.are.same(
            { 0x778899ff, 0xaabbccff, 0x778899ff },
            Paint.ForMilestone("200m", settings, "combat").colours
        )
    end)

    it("changes Ombre with colours 1 and 2, never colour 3", function()
        settings.style = "ombre"
        local ombre = Paint.ForMilestone("120", settings, "combat")
        settings.milestoneColours3["120"] = 0x654321
        assert.are.same(ombre, Paint.ForMilestone("120", settings, "combat"))
        settings.milestoneColours["120"] = 0x123456
        assert.are.equal(0x123456ff, Paint.ForMilestone("120", settings, "combat").colours[1])
        settings.milestoneColours2["120"] = 0x111111
        assert.are.same(
            { 0x123456ff, 0x111111ff },
            Paint.ForMilestone("120", settings, "combat").colours
        )
        for _, style in ipairs({ "solid", "glow" }) do
            settings.style = style
            assert.are.same({ 0x123456ff }, Paint.ForMilestone("120", settings, "combat").colours)
        end
    end)

    it("draws nothing below 99, or at a milestone switched off, in any style", function()
        for _, style in ipairs({ "solid", "glow", "ombre" }) do
            settings.style = style
            settings.milestonesShown["200m"] = false
            assert.is_nil(Paint.ForMilestone(nil, settings, "combat"))
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat"))
        end
    end)

    it("moves Glow with a pulse and Ombre with a flow, only where the setting allows", function()
        for style, animation in pairs({ glow = "pulse", ombre = "flow" }) do
            settings.style = style
            settings.animation = "milestone200m"
            assert.are.equal(animation, Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("150", settings, "combat").animation)
            settings.animation = "everyMilestone"
            assert.are.equal(animation, Paint.ForMilestone("99", settings, "combat").animation)
            settings.animation = "off"
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat").animation)
        end
        settings.style = "solid"
        settings.animation = "everyMilestone"
        assert.is_nil(Paint.ForMilestone("200m", settings, "combat").animation)
        settings.style = "category"
        assert.is_nil(Paint.ForMilestone("99", settings, "combat").animation)
        assert.are.equal("flow", Paint.ForMilestone("110", settings, "combat").animation)
    end)

    it("cycles every style for Colour pulse, only where the Animation setting allows", function()
        settings.effect = "colourCycle"
        for style in pairs(Styles.BY_ID) do
            settings.style = style
            settings.animation = "milestone200m"
            assert.are.equal("cycle", Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("150", settings, "combat").animation)
            settings.animation = "everyMilestone"
            assert.are.equal("cycle", Paint.ForMilestone("99", settings, "combat").animation)
            settings.animation = "off"
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat").cycle)
        end
    end)

    it("paints a pulsing border and glow in colour 1, pulsing through 1, 2 and 3", function()
        settings.effect = "colourCycle"
        settings.style = "category"
        settings.categoryColours.combat = 0x998877
        settings.milestoneColours["200m"] = 0x102030
        settings.milestoneColours2["200m"] = 0x204060
        settings.milestoneColours3["200m"] = 0x305070
        local paint = assert(Paint.ForMilestone("200m", settings, "combat"))
        assert.are.equal("solid", paint.fill)
        assert.are.same({ 0x102030ff }, paint.colours)
        assert.are.same({ 0x102030ff, 0x204060ff, 0x305070ff, 0x102030ff }, paint.cycle)
        assert.are.same({ colour = 0x102030ff, strength = 3 }, paint.glow)
    end)

    it("uses colour 1 for the still border and the pulse, and 2 and 3 only to pulse", function()
        settings.style = "glow"
        settings.animation = "everyMilestone"
        local still = Paint.ForMilestone("99", settings, "combat")
        settings.milestoneColours2["99"] = 0x204060
        settings.milestoneColours3["99"] = 0x305070
        assert.are.same(still, Paint.ForMilestone("99", settings, "combat"))
        settings.milestoneColours["99"] = 0x102030
        local glow = assert(Paint.ForMilestone("99", settings, "combat"))
        assert.are.same({ 0x102030ff }, glow.colours)
        assert.are.equal(0x102030ff, assert(glow.glow).colour)
        settings.effect = "colourCycle"
        local pulse = assert(Paint.ForMilestone("99", settings, "combat"))
        assert.are.same({ 0x102030ff }, pulse.colours)
        assert.are.same({ 0x102030ff, 0x204060ff, 0x305070ff, 0x102030ff }, pulse.cycle)
    end)

    it("paints Rainbow by category in the skill's category colour and its shades", function()
        settings.style = "category"
        settings.categoryColours.combat = 0x204060
        local function coloursAt(milestone)
            return Paint.ForMilestone(milestone, settings, "combat").colours
        end
        assert.are.same({ 0x204060ff }, coloursAt("99"))
        assert.are.same({ 0x204060ff, 0x8496a8ff }, coloursAt("110"))
        assert.are.same({ 0x204060ff, 0x8496a8ff, 0xffffffff }, coloursAt("120"))
        assert.are.same({ 0x152a3eff, 0x204060ff, 0x9ba9b7ff }, coloursAt("150"))
        settings.categoryColours.combat = 0x112233
        assert.are.same({ 0x112233ff }, coloursAt("99"))
    end)

    it("gives each category its own colours, and every category the rainbow at 200m", function()
        settings.style = "category"
        settings.categoryColours.combat = 0x204060
        settings.categoryColours.gathering = 0x5cc25c
        assert.are_not.same(
            Paint.ForMilestone("110", settings, "combat").colours,
            Paint.ForMilestone("110", settings, "gathering").colours
        )
        local combat = assert(Paint.ForMilestone("200m", settings, "combat"))
        local gathering = assert(Paint.ForMilestone("200m", settings, "gathering"))
        assert.are.same(combat.colours, gathering.colours)
        assert.is_true(#combat.colours > 3)
        assert.are.equal(combat.colours[1], combat.colours[#combat.colours])
        assert.are.equal(0x204060ff, combat.glow.colour)
        assert.are.equal(0x5cc25cff, gathering.glow.colour)
    end)

    it("leaves Rainbow by category alone when any milestone colour changes", function()
        settings.style = "category"
        local before = {}
        for _, row in ipairs(XpTable.MILESTONES) do
            before[row.milestone] = Paint.ForMilestone(row.milestone, settings, "artisan")
        end
        for _, row in ipairs(XpTable.MILESTONES) do
            settings.milestoneColours[row.milestone] = 0x123456
            settings.milestoneColours2[row.milestone] = 0x654321
            settings.milestoneColours3[row.milestone] = 0x111111
        end
        for _, row in ipairs(XpTable.MILESTONES) do
            local milestone = row.milestone
            assert.are.same(before[milestone], Paint.ForMilestone(milestone, settings, "artisan"))
        end
    end)
end)
