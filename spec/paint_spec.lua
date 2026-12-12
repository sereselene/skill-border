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

    it(
        "runs Ombre from the saved start colour to the saved end colour, and back at 200m",
        function()
            settings.style = "ombre"
            settings.ombreStartColours["120"] = 0x112233
            settings.ombreEndColours["120"] = 0x445566
            settings.ombreStartColours["200m"] = 0x778899
            settings.ombreEndColours["200m"] = 0xaabbcc
            local paint = assert(Paint.ForMilestone("120", settings, "combat"))
            assert.are.equal("gradient", paint.fill)
            assert.are.same({ 0x112233ff, 0x445566ff }, paint.colours)
            assert.is_nil(paint.glow)
            assert.are.same(
                { 0x778899ff, 0xaabbccff, 0x778899ff },
                Paint.ForMilestone("200m", settings, "combat").colours
            )
        end
    )

    it("keeps Ombre's colours and the milestone colours apart", function()
        settings.style = "ombre"
        local ombre = Paint.ForMilestone("120", settings, "combat").colours
        settings.milestoneColours["120"] = 0x123456
        assert.are.same(ombre, Paint.ForMilestone("120", settings, "combat").colours)
        settings.ombreStartColours["120"] = 0x654321
        settings.ombreEndColours["120"] = 0x111111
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

    it("cycles every style for Colour cycle, only where the Animation setting allows", function()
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

    it(
        "paints a cycling border and glow in colour 1, cycling through colours 1, 2 and 3",
        function()
            settings.effect = "colourCycle"
            settings.style = "category"
            settings.milestoneColours["200m"] = 0x998877
            settings.cycleColours1["200m"] = 0x102030
            settings.cycleColours2["200m"] = 0x204060
            settings.cycleColours3["200m"] = 0x305070
            local paint = assert(Paint.ForMilestone("200m", settings, "combat"))
            assert.are.equal("solid", paint.fill)
            assert.are.same({ 0x102030ff }, paint.colours)
            assert.are.same({ 0x102030ff, 0x204060ff, 0x305070ff, 0x102030ff }, paint.cycle)
            assert.are.same({ colour = 0x102030ff, strength = 3 }, paint.glow)
        end
    )

    it("keeps milestone colours and cycle colours apart", function()
        settings.style = "glow"
        settings.animation = "everyMilestone"
        local still = Paint.ForMilestone("99", settings, "combat")
        settings.cycleColours1["99"] = 0x102030
        settings.cycleColours2["99"] = 0x204060
        assert.are.same(still, Paint.ForMilestone("99", settings, "combat"))
        settings.effect = "colourCycle"
        local cycling = Paint.ForMilestone("99", settings, "combat")
        settings.milestoneColours["99"] = 0x998877
        assert.are.same(cycling, Paint.ForMilestone("99", settings, "combat"))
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

    it("leaves Rainbow by category alone when milestone or Ombre colours change", function()
        settings.style = "category"
        local before = {}
        for _, row in ipairs(XpTable.MILESTONES) do
            before[row.milestone] = Paint.ForMilestone(row.milestone, settings, "artisan")
        end
        for _, row in ipairs(XpTable.MILESTONES) do
            settings.milestoneColours[row.milestone] = 0x123456
            settings.ombreStartColours[row.milestone] = 0x654321
            settings.ombreEndColours[row.milestone] = 0x111111
        end
        for _, row in ipairs(XpTable.MILESTONES) do
            local milestone = row.milestone
            assert.are.same(before[milestone], Paint.ForMilestone(milestone, settings, "artisan"))
        end
    end)
end)
