--[[
Lists choices the way the client's dropdowns show them, alphabetically with each id its position, and maps ids back to values.
]]

local Choices = {}

---@param choices Choice[]
---@return table[] entries { label, id }, alphabetical
---@return any[] valueById
function Choices.Sorted(choices)
    local sorted = table.move(choices, 1, #choices, 1, {})
    table.sort(sorted, function(first, second)
        return first.label < second.label
    end)
    local entries, valueById = {}, {}
    for position, choice in ipairs(sorted) do
        entries[position] = { label = choice.label, id = position }
        valueById[position] = choice.value
    end
    return entries, valueById
end

---@param valueById any[]
---@param value any
---@return integer|nil id nil when no entry stands for the value
function Choices.IdFor(valueById, value)
    for id, candidate in ipairs(valueById) do
        if candidate == value then
            return id
        end
    end
    return nil
end

return Choices
