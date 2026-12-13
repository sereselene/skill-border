--[[
Works out the highest milestone a skill has reached, from its XP, and the highest ticked one it shows.
]]

local XpTable = require("src/data/xp_table")

local Milestones = {}

local function curveFor(category)
    return category == "elite" and "elite" or "standard"
end

---@param category CategoryId
---@param experience integer
---@return MilestoneId|nil milestone nil below the skill's first milestone
function Milestones.Reached(category, experience)
    local curve = curveFor(category)
    local reached = nil
    for _, row in ipairs(XpTable.MILESTONES) do
        local threshold = row[curve]
        if threshold ~= nil and experience >= threshold then
            reached = row.milestone
        end
    end
    return reached
end

---@param reached MilestoneId|nil
---@param category CategoryId
---@param shown table<MilestoneId, boolean> settings.milestonesShown
---@return MilestoneId|nil milestone the highest ticked at or below reached on the skill's curve, nil for none
function Milestones.Shown(reached, category, shown)
    local curve = curveFor(category)
    local highest = nil
    for _, row in ipairs(XpTable.MILESTONES) do
        if row[curve] ~= nil and shown[row.milestone] then
            highest = row.milestone
        end
        if row.milestone == reached then
            return highest
        end
    end
    return nil
end

return Milestones
