--[[
Starts Skill Border when the plugin loads, and stops it when the plugin unloads.
]]

local App = require("src/app")

function PluginShutdown()
    App.Shutdown()
end

App.Setup()
