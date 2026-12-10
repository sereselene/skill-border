--[[
The XP each milestone starts at, on the standard curve and on the elite curve Invention uses.
]]

---@alias MilestoneId "99"|"110"|"120"|"150"|"200m"

---@class MilestoneThreshold
---@field milestone MilestoneId
---@field experience integer

local XpTable = {}

---@type MilestoneThreshold[] lowest first
XpTable.STANDARD = {
    { milestone = "99", experience = 13034431 },
    { milestone = "110", experience = 38737661 },
    { milestone = "120", experience = 104273167 },
    { milestone = "200m", experience = 200000000 },
}

---@type MilestoneThreshold[] lowest first
XpTable.ELITE = {
    { milestone = "99", experience = 36073511 },
    { milestone = "110", experience = 56412678 },
    { milestone = "120", experience = 80618654 },
    { milestone = "150", experience = 194927409 },
    { milestone = "200m", experience = 200000000 },
}

return XpTable
