--[[
Works out the highest milestone a skill has reached, from its XP.
]]

local XpTable = require("src/data/xp_table")

local Milestones = {}

---@param skill Skill
---@param experience integer
---@return MilestoneId|nil milestone nil below the skill's first milestone
function Milestones.Reached(skill, experience)
    local curve = skill.category == "elite" and XpTable.ELITE or XpTable.STANDARD
    local reached = nil
    for _, threshold in ipairs(curve) do
        if experience < threshold.experience then
            break
        end
        reached = threshold.milestone
    end
    return reached
end

return Milestones
