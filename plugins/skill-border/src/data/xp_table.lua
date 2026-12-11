--[[
Every milestone in order, with the XP it starts at on the standard curve and on the elite curve Invention uses.
]]

---@alias MilestoneId "99"|"110"|"120"|"150"|"200m"

---@class MilestoneRow
---@field milestone MilestoneId
---@field standard integer|nil the XP it starts at on the standard curve, nil when the curve doesn't reach it
---@field elite integer the XP it starts at on the elite curve

local XpTable = {}

---@type MilestoneRow[] lowest first
XpTable.MILESTONES = {
    { milestone = "99", standard = 13034431, elite = 36073511 },
    { milestone = "110", standard = 38737661, elite = 56412678 },
    { milestone = "120", standard = 104273167, elite = 80618654 },
    { milestone = "150", standard = nil, elite = 194927409 },
    { milestone = "200m", standard = 200000000, elite = 200000000 },
}

return XpTable
