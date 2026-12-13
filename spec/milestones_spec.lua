local Milestones = require("src/core/milestones")
local Skills = require("src/data/skills")
local XpTable = require("src/data/xp_table")

describe("milestones", function()
    local attack = Skills.BY_SKILL_ID[0].category
    local invention = Skills.BY_SKILL_ID[26].category

    ---@param category CategoryId
    ---@param thresholds { milestone: MilestoneId, experience: integer }[] lowest first
    local function assertThresholds(category, thresholds)
        local previous = nil
        for _, threshold in ipairs(thresholds) do
            assert.are.equal(previous, Milestones.Reached(category, threshold.experience - 1))
            assert.are.equal(
                threshold.milestone,
                Milestones.Reached(category, threshold.experience)
            )
            previous = threshold.milestone
        end
    end

    it("starts each standard milestone at its exact XP", function()
        assertThresholds(attack, {
            { milestone = "99", experience = 13034431 },
            { milestone = "110", experience = 38737661 },
            { milestone = "120", experience = 104273167 },
            { milestone = "200m", experience = 200000000 },
        })
        assert.is_nil(Milestones.Reached(attack, 0))
    end)

    it("starts each elite milestone, including 150, at its exact XP for Invention", function()
        assertThresholds(invention, {
            { milestone = "99", experience = 36073511 },
            { milestone = "110", experience = 56412678 },
            { milestone = "120", experience = 80618654 },
            { milestone = "150", experience = 194927409 },
            { milestone = "200m", experience = 200000000 },
        })
    end)

    it("starts each milestone in the list at its XP on both curves", function()
        for curve, category in pairs({ standard = attack, elite = invention }) do
            local thresholds = {}
            for _, row in ipairs(XpTable.MILESTONES) do
                if row[curve] ~= nil then
                    table.insert(thresholds, { milestone = row.milestone, experience = row[curve] })
                end
            end
            assertThresholds(category, thresholds)
        end
    end)

    it("never gives 150 to a standard skill", function()
        assert.are.equal("120", Milestones.Reached(attack, 194927409))
    end)

    it("goes by XP, so Invention at the standard 99 XP has no milestone", function()
        assert.is_nil(Milestones.Reached(invention, 13034431))
    end)

    it("shows the highest ticked milestone at or below the one reached, on its curve", function()
        local function shown(reached, category, unticked)
            local ticked = {}
            for _, row in ipairs(XpTable.MILESTONES) do
                ticked[row.milestone] = true
            end
            for _, milestone in ipairs(unticked) do
                ticked[milestone] = false
            end
            return Milestones.Shown(reached, category, ticked)
        end
        assert.are.equal("200m", shown("200m", "elite", {}))
        assert.are.equal("150", shown("200m", "elite", { "200m" }))
        assert.are.equal("120", shown("200m", "elite", { "150", "200m" }))
        assert.are.equal("120", shown("150", "elite", { "150" }))
        assert.are.equal("120", shown("200m", "combat", { "200m" }))
        assert.are.equal("99", shown("99", "combat", {}))
        assert.is_nil(shown("99", "combat", { "99" }))
        assert.is_nil(shown("200m", "elite", { "99", "110", "120", "150", "200m" }))
        assert.is_nil(shown(nil, "combat", {}))
    end)
end)
