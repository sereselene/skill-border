--[[
Checks that a value is a whole number in a range, as saved settings and client values need.
]]

local Whole = {}

---@param value any
---@param minimum integer
---@param maximum integer
---@return integer|nil whole nil unless a whole number from minimum to maximum
function Whole.Between(value, minimum, maximum)
    local whole = type(value) == "number" and math.tointeger(value)
    if whole and whole >= minimum and whole <= maximum then
        return whole
    end
    return nil
end

return Whole
