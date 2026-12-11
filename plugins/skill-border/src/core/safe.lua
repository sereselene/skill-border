--[[
Runs client and PrettyUI calls in pcall, printing each distinct error once with the plugin's name.
]]

local Safe = {}

local PREFIX = "Skill Border: "

---@type table<string, true> every error message printed this session
local printed = {}

---@param succeeded boolean
---@return any ... the action's results, nothing when it failed
local function finish(succeeded, ...)
    if succeeded then
        return ...
    end
    local message = tostring((...))
    if not printed[message] then
        printed[message] = true
        print(PREFIX .. message)
    end
end

---@param action function
---@param ... any the action's arguments
---@return any ... the action's results, nothing when it failed
function Safe.Call(action, ...)
    return finish(pcall(action, ...))
end

return Safe
