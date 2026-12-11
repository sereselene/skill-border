--[[
Works out the highest milestone a skill has reached, from its XP.
]]

local XpTable = require("src/data/xp_table")

local Milestones = {}

---@param skill Skill
---@param experience integer
---@return MilestoneId|nil milestone nil below the skill's first milestone
function Milestones.Reached(skill, experience)
    local curve = skill.category == "elite" and "elite" or "standard"
    local reached = nil
    for _, row in ipairs(XpTable.MILESTONES) do
        local threshold = row[curve]
        if threshold ~= nil and experience >= threshold then
            reached = row.milestone
        end
    end
    return reached
end

return Milestones
