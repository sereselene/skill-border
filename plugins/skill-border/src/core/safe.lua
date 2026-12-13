--[[
Runs client and PrettyUI calls in pcall, printing each distinct error once with the plugin's name.
]]

local Safe = {}

local PREFIX = "Skill Border: "

local printed = {}

---@param name string|nil put before the error
local function finish(name, succeeded, ...)
    if succeeded then
        return ...
    end
    local message = tostring((...))
    if name ~= nil then
        message = name .. ": " .. message
    end
    if not printed[message] then
        printed[message] = true
        print(PREFIX .. message)
    end
end

---@param action function
---@param ... any
---@return any ... nothing when the action failed
function Safe.Call(action, ...)
    return finish(nil, pcall(action, ...))
end

---@param name string what the call does, put before its error
---@param action function
---@param ... any
---@return any ... nothing when the action failed
function Safe.CallNamed(name, action, ...)
    return finish(name, pcall(action, ...))
end

return Safe
