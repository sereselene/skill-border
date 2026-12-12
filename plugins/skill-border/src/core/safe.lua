--[[
Runs client and PrettyUI calls in pcall, printing each distinct error once with the plugin's name, and the call's if named.
]]

local Safe = {}

local PREFIX = "Skill Border: "

---@type table<string, true> every error message printed this session
local printed = {}

---@param name string|nil what the call does, put before its error
---@param succeeded boolean
---@return any ... the action's results, nothing when it failed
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
---@param ... any the action's arguments
---@return any ... the action's results, nothing when it failed
function Safe.Call(action, ...)
    return finish(nil, pcall(action, ...))
end

---@param name string what the call does, put before its error
---@param action function
---@param ... any the action's arguments
---@return any ... the action's results, nothing when it failed
function Safe.CallNamed(name, action, ...)
    return finish(name, pcall(action, ...))
end

return Safe
