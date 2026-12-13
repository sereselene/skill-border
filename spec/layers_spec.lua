local LAYER_BY_FOLDER = { data = 1, core = 2, ui = 3 }
local APP_LAYER = 4

local MODULES = {
    "src/app",
    "src/core/choices",
    "src/core/client_ids",
    "src/core/colour",
    "src/core/milestones",
    "src/core/paint",
    "src/core/safe",
    "src/core/saved_settings",
    "src/core/skill_xp",
    "src/data/card_styles",
    "src/data/level_icons",
    "src/data/setting_definitions",
    "src/data/settings_options",
    "src/data/skills",
    "src/data/styles",
    "src/data/xp_table",
    "src/ui/border_animation",
    "src/ui/border_effects",
    "src/ui/border_layer",
    "src/ui/level_icon_sprites",
    "src/ui/settings_page",
    "src/ui/skills_tab",
    "src/ui/tile_drawing",
}

---@param modulePath string
---@return integer layer data is lowest, then core, then ui, then app
local function layerOf(modulePath)
    return LAYER_BY_FOLDER[modulePath:match("^src/(%a+)/")] or APP_LAYER
end

---@param modulePath string
---@return string source
local function sourceOf(modulePath)
    local file = assert(io.open("plugins/skill-border/" .. modulePath .. ".lua"))
    local source = file:read("a")
    file:close()
    return source
end

describe("layers", function()
    it("has no comments in any module but its header and annotations", function()
        for _, modulePath in ipairs(MODULES) do
            local body = sourceOf(modulePath):gsub("^%-%-%[%[.-%]%]", "")
            for line in body:gmatch("[^\n]+") do
                local comment = line:find("--", 1, true) ~= nil and line:find("^%s*%-%-%-") == nil
                assert.is_false(comment, modulePath .. ": " .. line)
            end
        end
    end)

    it("only lets a module require its own layer or one below it", function()
        for _, modulePath in ipairs(MODULES) do
            for required in sourceOf(modulePath):gmatch('require%("(src/[^"]+)"%)') do
                assert.is_true(
                    layerOf(required) <= layerOf(modulePath),
                    modulePath .. " requires " .. required
                )
            end
        end
    end)
end)
