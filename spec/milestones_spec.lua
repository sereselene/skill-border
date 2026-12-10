local Milestones = require("src/core/milestones")
local Skills = require("src/data/skills")

describe("milestones", function()
    local attack = Skills.BY_SKILL_ID[0]
    local invention = Skills.BY_SKILL_ID[26]

    ---@param skill Skill
    ---@param thresholds MilestoneThreshold[] lowest first
    local function assertThresholds(skill, thresholds)
        local previous = nil
        for _, threshold in ipairs(thresholds) do
            assert.are.equal(previous, Milestones.Reached(skill, threshold.experience - 1))
            assert.are.equal(threshold.milestone, Milestones.Reached(skill, threshold.experience))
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

    it("never gives 150 to a standard skill", function()
        assert.are.equal("120", Milestones.Reached(attack, 194927409))
    end)

    it("goes by XP, so Invention at the standard 99 XP has no milestone", function()
        assert.is_nil(Milestones.Reached(invention, 13034431))
    end)
end)
