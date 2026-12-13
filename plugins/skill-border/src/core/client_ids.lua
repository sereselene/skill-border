--[[
Looks up the client's ids by name, such as a font or a sprite, giving nil without an error for one it doesn't have.
]]

local Whole = require("src/core/whole")

local ClientIds = {}

---@param group string a table in the client's id list, such as "Font" or "Sprite"
---@param name string
---@return integer|nil id nil when the client doesn't have it
function ClientIds.Find(group, name)
    local found, value = pcall(function()
        return id[group][name]
    end)
    return found and Whole.Between(value, 0, math.maxinteger) or nil
end

return ClientIds
