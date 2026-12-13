local FakeClient = require("spec/support/fake_client")

FakeClient.InstallSprites("VTLVL_STATMAX_ICONS_6")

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

    ---@param ticked table<string, true> the milestones to tick in Animate at, every other one unticked
    local function animateAt(ticked)
        for _, row in ipairs(XpTable.MILESTONES) do
            settings.milestonesAnimated[row.milestone] = ticked[row.milestone] == true
        end
    end

    local EVERY_MILESTONE =
        { ["99"] = true, ["110"] = true, ["120"] = true, ["150"] = true, ["200m"] = true }

    it("paints Original as a solid border in the milestone colour", function()
        assert.are.same(
            { fill = "solid", colours = { 0xd4a93cff }, inset = 0, thickness = 1 },
            Paint.ForMilestone("120", settings, "combat")
        )
        assert.are.same({ 0x9b6bd6ff }, Paint.ForMilestone("150", settings, "elite").colours)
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
            local paint = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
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

    it("draws nothing below 99, or with every milestone switched off, in any style", function()
        for _, style in ipairs({ "solid", "glow", "ombre" }) do
            settings.style = style
            settings.milestonesShown = {}
            assert.is_nil(Paint.ForMilestone(nil, settings, "combat"))
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat"))
        end
    end)

    it("paints Invention at a hidden 200m as 150, animating only if 150 is ticked", function()
        settings.style = "glow"
        settings.milestonesShown["200m"] = false
        animateAt({ ["200m"] = true })
        local paint = assert(Paint.ForMilestone("200m", settings, "elite"))
        assert.are.same({ 0x9b6bd6ff }, paint.colours)
        assert.is_nil(paint.animation)
        animateAt({ ["150"] = true })
        assert.are.equal("pulse", Paint.ForMilestone("200m", settings, "elite").animation)
    end)

    it("moves Glow with a pulse and Ombre with a flow, only at 200m on a fresh install", function()
        for style, animation in pairs({ glow = "pulse", ombre = "flow" }) do
            settings.style = style
            assert.are.equal(animation, Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("150", settings, "combat").animation)
        end
        settings.style = "solid"
        animateAt(EVERY_MILESTONE)
        assert.is_nil(Paint.ForMilestone("200m", settings, "combat").animation)
        settings.style = "mastery"
        assert.is_nil(Paint.ForMilestone("99", settings, "combat").animation)
        assert.are.equal("flow", Paint.ForMilestone("110", settings, "combat").animation)
    end)

    it("animates only the milestones ticked in Animate at, by Default or Colour pulse", function()
        settings.style = "ombre"
        for animation, kind in pairs({ default = "flow", colourPulse = "cycle" }) do
            settings.animation = animation
            for _, ticked in ipairs({ { ["99"] = true, ["150"] = true }, {}, EVERY_MILESTONE }) do
                animateAt(ticked)
                for _, row in ipairs(XpTable.MILESTONES) do
                    local paint = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
                    assert.are.equal(ticked[row.milestone] and kind or nil, paint.animation)
                end
            end
        end
    end)

    it("runs each light on every style at the milestones ticked, over the still look", function()
        local ticked = { ["99"] = true, ["150"] = true }
        for _, kind in ipairs({ "comet", "chase", "twin" }) do
            for style in pairs(Styles.BY_ID) do
                settings.style = style
                for _, row in ipairs(XpTable.MILESTONES) do
                    settings.animation = "default"
                    animateAt({})
                    local still = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
                    settings.animation = kind
                    animateAt(ticked)
                    local paint = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
                    local colour2 = 0xff | settings.milestoneColours2[row.milestone] << 8
                    assert.are.equal(ticked[row.milestone] and kind or nil, paint.animation)
                    assert.are.equal(ticked[row.milestone] and colour2 or nil, paint.light)
                    assert.are.same(
                        { still.fill, still.colours, still.glow },
                        { paint.fill, paint.colours, paint.glow }
                    )
                end
            end
        end
    end)

    it("paints Rainbow as one colour 1 border and glow, cycling through the rainbow", function()
        settings.style, settings.animation = "mastery", "rainbow"
        local paint = assert(Paint.ForMilestone("200m", settings, "combat"))
        assert.are.equal("rainbow", paint.animation)
        assert.are.equal("solid", paint.fill)
        assert.are.same({ 0x3c8de0ff }, paint.colours)
        assert.are.same({ colour = 0x3c8de0ff, strength = 3 }, paint.glow)
        assert.are.same({
            0xff3b3bff,
            0xff9f1cff,
            0xffe23bff,
            0x3ddc5aff,
            0x3b8bffff,
            0xa45bffff,
            0xff3b3bff,
        }, paint.cycle)
    end)

    it("paints Charge as a solid colour 1 border with no glow", function()
        settings.style, settings.animation = "glow", "charge"
        local paint = assert(Paint.ForMilestone("200m", settings, "combat"))
        assert.are.equal("charge", paint.animation)
        assert.are.same({ "solid", { 0x3c8de0ff } }, { paint.fill, paint.colours })
        assert.is_nil(paint.glow)
        assert.is_nil(paint.cycle)
    end)

    it("paints Breathe as the still look plus one colour 1 glow line, replacing any", function()
        for _, style in ipairs({ "solid", "glow", "ombre" }) do
            settings.style = style
            settings.animation = "default"
            animateAt({})
            local still = assert(Paint.ForMilestone("200m", settings, "combat"))
            settings.animation = "breathe"
            animateAt({ ["200m"] = true })
            local paint = assert(Paint.ForMilestone("200m", settings, "combat"))
            assert.are.equal("breathe", paint.animation)
            assert.are.same({ still.fill, still.colours }, { paint.fill, paint.colours })
            assert.are.same(
                { colour = 0x3c8de0ff, strength = 1, firstAlpha = 255, lastAlpha = 64 },
                paint.glow
            )
        end
    end)

    it("animates Rainbow, Charge, Breathe, Twinkle and Shimmer only where ticked", function()
        local ticked = { ["99"] = true, ["150"] = true }
        animateAt(ticked)
        for _, animation in ipairs({ "rainbow", "charge", "breathe", "twinkle", "shimmer" }) do
            settings.animation = animation
            for _, row in ipairs(XpTable.MILESTONES) do
                local paint = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
                assert.are.equal(ticked[row.milestone] and animation or nil, paint.animation)
            end
        end
    end)

    it("uses the category's colour 1 for Charge and Breathe when colouring by category", function()
        settings.colourBy = "category"
        settings.categoryColours.combat = 0x445566
        settings.animation = "charge"
        assert.are.same({ 0x445566ff }, Paint.ForMilestone("200m", settings, "combat").colours)
        settings.animation = "breathe"
        assert.are.equal(0x445566ff, Paint.ForMilestone("200m", settings, "combat").glow.colour)
    end)

    it("lights in the category's colour 2 when colouring by category", function()
        settings.animation, settings.colourBy = "chase", "category"
        settings.categoryColours2.combat = 0x445566
        assert.are.equal(0x445566ff, Paint.ForMilestone("200m", settings, "combat").light)
    end)

    it("cycles every style for Colour pulse, only at the milestones ticked", function()
        settings.animation = "colourPulse"
        for style in pairs(Styles.BY_ID) do
            settings.style = style
            animateAt({ ["200m"] = true })
            assert.are.equal("cycle", Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("150", settings, "combat").animation)
            animateAt(EVERY_MILESTONE)
            assert.are.equal("cycle", Paint.ForMilestone("99", settings, "combat").animation)
            animateAt({})
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat").animation)
            assert.is_nil(Paint.ForMilestone("200m", settings, "combat").cycle)
        end
    end)

    it("paints a pulsing border and glow in colour 1, pulsing through 1, 2 and 3", function()
        settings.animation = "colourPulse"
        settings.style = "mastery"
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
        animateAt(EVERY_MILESTONE)
        local still = Paint.ForMilestone("99", settings, "combat")
        settings.milestoneColours2["99"] = 0x204060
        settings.milestoneColours3["99"] = 0x305070
        assert.are.same(still, Paint.ForMilestone("99", settings, "combat"))
        settings.milestoneColours["99"] = 0x102030
        local glow = assert(Paint.ForMilestone("99", settings, "combat"))
        assert.are.same({ 0x102030ff }, glow.colours)
        assert.are.equal(0x102030ff, assert(glow.glow).colour)
        settings.animation = "colourPulse"
        local pulse = assert(Paint.ForMilestone("99", settings, "combat"))
        assert.are.same({ 0x102030ff }, pulse.colours)
        assert.are.same({ 0x102030ff, 0x204060ff, 0x305070ff, 0x102030ff }, pulse.cycle)
    end)

    it("paints Mastery from 110 to 150 in each milestone's default colours 2 and 3", function()
        settings.style = "mastery"
        local function coloursAt(milestone)
            return Paint.ForMilestone(milestone, settings, "elite").colours
        end
        assert.are.same({ 0xc27a3fff, 0xe1bd9fff }, coloursAt("110"))
        assert.are.same({ 0xd4a93cff, 0xead49eff, 0xffffffff }, coloursAt("120"))
        assert.are.same({ 0x5d4080ff, 0x9b6bd6ff, 0xcdb5ebff }, coloursAt("150"))
        assert.is_true(#coloursAt("200m") > 3)
    end)

    it("paints Mastery in colours 1, 2 and 3, by milestone or category, never a shade", function()
        settings.style = "mastery"
        local CATEGORY = { 0xa0a0a0, 0xb0b0b0, 0xc0c0c0 }
        for index, row in ipairs(XpTable.MILESTONES) do
            settings.milestoneColours[row.milestone] = 0x100000 + index
            settings.milestoneColours2[row.milestone] = 0x200000 + index
            settings.milestoneColours3[row.milestone] = 0x300000 + index
        end
        settings.categoryColours.elite = CATEGORY[1]
        settings.categoryColours2.elite = CATEGORY[2]
        settings.categoryColours3.elite = CATEGORY[3]
        local function coloursAt(milestone)
            return Paint.ForMilestone(milestone, settings, "elite").colours
        end
        for _, colourBy in ipairs({ "milestone", "category" }) do
            settings.colourBy = colourBy
            ---@param number integer colour 1, 2 or 3
            ---@param index integer the milestone's place in the list
            ---@return integer packed what Mastery should read
            local function colour(number, index)
                if colourBy == "category" then
                    return CATEGORY[number] << 8 | 0xff
                end
                return (0x100000 * number + index) << 8 | 0xff
            end
            assert.are.same({ colour(1, 1) }, coloursAt("99"))
            assert.are.same({ colour(1, 2), colour(2, 2) }, coloursAt("110"))
            assert.are.same({ colour(1, 3), colour(2, 3), 0xffffffff }, coloursAt("120"))
            assert.are.same({ colour(3, 4), colour(1, 4), colour(2, 4) }, coloursAt("150"))
            local top = assert(Paint.ForMilestone("200m", settings, "elite"))
            assert.are.equal(0xff3b3bff, top.colours[1])
            assert.are.equal(colour(1, 5), assert(top.glow).colour)
        end
    end)

    it("reads the skill category's colours 1, 2 and 3 for every style by category", function()
        settings.colourBy = "category"
        animateAt(EVERY_MILESTONE)
        settings.categoryColours.gathering = 0x102030
        settings.categoryColours2.gathering = 0x204060
        settings.categoryColours3.gathering = 0x305070
        settings.categoryColours.combat = 0x998877
        for _, row in ipairs(XpTable.MILESTONES) do
            settings.milestoneColours[row.milestone] = 0x111111
            settings.milestoneColours2[row.milestone] = 0x222222
            settings.milestoneColours3[row.milestone] = 0x333333
        end
        local function paintAt(milestone)
            return assert(Paint.ForMilestone(milestone, settings, "gathering"))
        end
        assert.are.same({ 0x102030ff }, paintAt("120").colours)
        settings.style = "glow"
        assert.are.equal(0x102030ff, assert(paintAt("120").glow).colour)
        settings.style = "ombre"
        assert.are.same({ 0x102030ff, 0x204060ff }, paintAt("120").colours)
        assert.are.same({ 0x102030ff, 0x204060ff, 0x102030ff }, paintAt("200m").colours)
        settings.animation = "colourPulse"
        assert.are.same({ 0x102030ff }, paintAt("120").colours)
        assert.are.same({ 0x102030ff, 0x204060ff, 0x305070ff, 0x102030ff }, paintAt("120").cycle)
    end)

    it("gives each category its own colours, and every category the rainbow at 200m", function()
        settings.style = "mastery"
        settings.colourBy = "category"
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

    it("leaves Mastery alone when milestone colours change, by Skill category", function()
        settings.style = "mastery"
        settings.colourBy = "category"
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

    it("paints Solid, Ombre and Edge cards from card colours 1 and 2, and none for Off", function()
        for cardStyle, card in pairs({
            solid = { colours = { 0x3b4148ff } },
            ombre = { colours = { 0x3b4148ff, 0x6b737cff } },
            edge = {
                colours = {},
                glow = { colour = 0x3b4148ff, strength = 8, firstAlpha = 255, lastAlpha = 64 },
            },
        }) do
            settings.cardStyle = cardStyle
            assert.are.same(card, Paint.ForMilestone("99", settings, "combat").card)
        end
        settings.cardStyle = "off"
        assert.is_nil(Paint.ForMilestone("99", settings, "combat").card)
    end)

    it("paints no card for a boosted or drained skill, keeping its border", function()
        settings.cardStyle = "solid"
        local paint = assert(Paint.ForMilestone("120", settings, "combat", true))
        assert.is_nil(paint.card)
        assert.are.same({ 0xd4a93cff }, paint.colours)
        assert.is_nil(Paint.ForMilestone(nil, settings, "combat", false))
    end)

    it("paints the card of the milestone a skill falls back to", function()
        settings.cardStyle = "ombre"
        settings.milestonesShown["200m"] = false
        assert.are.same(
            { colours = { 0x36234fff, 0x6b4aa0ff } },
            Paint.ForMilestone("200m", settings, "elite").card
        )
    end)

    it("animates a card at a ticked milestone on every Card style, Off included", function()
        animateAt({ ["150"] = true })
        for _, cardAnimation in ipairs({ "twinkle", "shimmer" }) do
            settings.cardAnimation = cardAnimation
            for _, cardStyle in ipairs({ "off", "solid", "ombre", "edge" }) do
                settings.cardStyle = cardStyle
                for _, row in ipairs(XpTable.MILESTONES) do
                    local paint = assert(Paint.ForMilestone(row.milestone, settings, "elite"))
                    local expected = row.milestone == "150" and cardAnimation or nil
                    assert.are.equal(expected, paint.cardAnimation)
                end
            end
        end
    end)

    it("animates no card for None or when boosted, and follows the shown milestone", function()
        animateAt({ ["150"] = true })
        settings.cardAnimation = "none"
        assert.is_nil(Paint.ForMilestone("150", settings, "elite").cardAnimation)
        settings.cardAnimation = "twinkle"
        assert.is_nil(Paint.ForMilestone("150", settings, "elite", true).cardAnimation)
        assert.is_nil(Paint.ForMilestone("200m", settings, "elite").cardAnimation)
        settings.milestonesShown["200m"] = false
        assert.are.equal("twinkle", Paint.ForMilestone("200m", settings, "elite").cardAnimation)
    end)

    it("paints card colours 1 and 2 by the skill category when colouring by category", function()
        settings.cardStyle = "ombre"
        settings.colourBy = "category"
        settings.cardColours["99"] = 0x123456
        assert.are.same(
            { colours = { 0x511a1aff, 0x943030ff } },
            Paint.ForMilestone("99", settings, "combat").card
        )
        settings.cardStyle = "edge"
        settings.categoryCardColours.gathering = 0x654321
        assert.are.same(
            { colour = 0x654321ff, strength = 8, firstAlpha = 255, lastAlpha = 64 },
            Paint.ForMilestone("99", settings, "gathering").card.glow
        )
    end)

    ---@param milestone MilestoneId the highest reached
    ---@param category CategoryId
    ---@return integer|nil spriteId the icon painted
    local function icon(milestone, category)
        return Paint.ForMilestone(milestone, settings, category).icon
    end

    it("paints the gold icon at 120, or 150 for Invention, and the ice blue one at 200m", function()
        assert.is_nil(icon("200m", "combat"))
        settings.maxLevelIcon, settings.maxXpIcon = "sparkle", "dragon"
        assert.is_nil(icon("110", "combat"))
        assert.are.equal(14841, icon("120", "combat"))
        assert.are.equal(14845, icon("200m", "combat"))
        assert.is_nil(icon("120", "elite"))
        assert.are.equal(14841, icon("150", "elite"))
        assert.are.equal(14845, icon("200m", "elite"))
        assert.are.equal(14841, Paint.ForMilestone("120", settings, "combat", true).icon)
        settings.maxXpIcon = "none"
        assert.is_nil(icon("200m", "combat"))
    end)

    it("paints the icon of the milestone a skill falls back to", function()
        settings.maxLevelIcon, settings.maxXpIcon = "sparkle", "dragon"
        settings.milestonesShown["200m"] = false
        assert.are.equal(14841, icon("200m", "combat"))
        assert.are.equal(14841, icon("200m", "elite"))
        settings.milestonesShown["150"] = false
        assert.is_nil(icon("200m", "elite"))
        settings.milestonesShown["120"] = false
        assert.is_nil(icon("200m", "combat"))
    end)

    it("paints each shape from its place in both sets, and none the client lacks", function()
        local shapes =
            { "dragon", "gem", "star", "skull", "sparkle", "sword", "flame", "triskelion" }
        for index, shape in ipairs(shapes) do
            settings.maxLevelIcon, settings.maxXpIcon = shape, shape
            assert.are.equal(shape ~= "flame" and 14836 + index or nil, icon("120", "combat"))
            assert.are.equal(14844 + index, icon("200m", "combat"))
        end
    end)
end)
