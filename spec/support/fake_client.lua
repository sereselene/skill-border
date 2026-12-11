--[[
Stand ins for the client's Player, Event and PersistentDB, so specs run outside the game.
]]

local FakeClient = {}

---@class FakePlayer
---@field available boolean whether a player is logged in
---@field experienceBySkillId table<integer, any> what GetXPUncapped gives for each skill id

---@param experienceBySkillId table<integer, any>
---@param available boolean
---@return FakePlayer player change its fields to change what the client reports
function FakeClient.InstallPlayer(experienceBySkillId, available)
    local player = { available = available, experienceBySkillId = experienceBySkillId }
    _G.Player = {
        IsAvailable = function()
            return player.available
        end,
        GetXPUncapped = function(skillId)
            if type(skillId) ~= "number" then
                error("expected a number, received " .. type(skillId))
            end
            return player.experienceBySkillId[skillId]
        end,
    }
    return player
end

---@param records table<string, any>|nil what the database holds at the start, by key
---@return table<string, any> records the same table, updated as specs save
function FakeClient.InstallDatabase(records)
    local held = records or {}
    _G.PersistentDB = {
        GetStructuredData = function(_database, key)
            return held[key]
        end,
        SetStructuredData = function(_database, key, value)
            held[key] = value
        end,
    }
    return held
end

---@return table<string, function> handlers each subscribed handler, by event name
function FakeClient.InstallEvents()
    local handlers = {}
    _G.Event = setmetatable({}, {
        __index = function(_, eventName)
            return {
                Subscribe = function(_subscriptionName, handler)
                    handlers[eventName] = handler
                end,
                Unsubscribe = function(_subscriptionName)
                    handlers[eventName] = nil
                end,
            }
        end,
    })
    return handlers
end

---@class FakeCanvas
---@field staticID integer
---@field categoryID integer
---@field dynamicID integer
---@field rectangles table[] each filled rectangle since the last clear, as its AddRectangle arguments
---@field gradients table[] each gradient since the last clear, as its AddGradientH arguments
---@field draws integer how many times it was cleared to draw again
---@field alphas number[] every alpha written to it, oldest first
---@field size integer[]|nil
---@field destroyed boolean

---@class FakeSkillsTab
---@field loaded boolean whether interface 1466 is loaded
---@field grid table the tile grid, with its place, size, scroll, visibility and screen position
---@field tiles table<integer, table> each tile by dynamic id, three to a row
---@field canvases FakeCanvas[] every canvas created, oldest first

local CANVAS_METHODS = {
    SetPos = function(_canvas, _x, _y) end,
    SetSize = function(canvas, width, height)
        canvas.size = { width, height }
    end,
    Clear = function(canvas)
        canvas.rectangles, canvas.gradients = {}, {}
        canvas.draws = canvas.draws + 1
    end,
    AddRectangle = function(canvas, x, y, width, height, colour)
        table.insert(canvas.rectangles, { x, y, width, height, colour })
    end,
    AddGradientH = function(canvas, x, y, width, height, startColour, endColour)
        table.insert(canvas.gradients, { x, y, width, height, startColour, endColour })
    end,
    MoveToFront = function(_canvas) end,
    Destroy = function(canvas)
        canvas.destroyed = true
    end,
}

---@param canvas FakeCanvas
---@param field string
---@param value any
local function setCanvasField(canvas, field, value)
    if field == "alpha" then
        table.insert(canvas.alphas, value)
    else
        rawset(canvas, field, value)
    end
end

---@return FakeSkillsTab tab change its fields to change what the client reports
function FakeClient.InstallSkillsTab()
    local tabParent = {}
    local tab = { loaded = true, tiles = {}, canvases = {} }
    tab.grid = {
        x = 5,
        y = 30,
        width = 180,
        height = 270,
        scrollX = 0,
        scrollY = 0,
        visibleGlobal = true,
        xyGlobal = { x = 105, y = 130 },
    }
    for tileId = 0, 28 do
        tab.tiles[tileId] = {
            width = 60,
            height = 27,
            xyGlobal = { x = 105 + tileId % 3 * 60, y = 130 + tileId // 3 * 27 },
        }
    end
    local componentByStaticId = { [1] = tabParent, [7] = tab.grid }
    local childrenByIds = { [1] = { [1] = tab.canvases }, [7] = { [0] = tab.tiles } }
    _G.ui = {
        Canvas = "Canvas",
        Interfaces = {
            GetInterface = function(_interfaces, interfaceId)
                return tab.loaded and interfaceId == 1466 and {} or nil
            end,
            GetComponent = function(_interfaces, interfaceId, staticId, categoryId, dynamicId)
                if not tab.loaded or interfaceId ~= 1466 then
                    return nil
                end
                if categoryId == nil then
                    return componentByStaticId[staticId]
                end
                local children = (childrenByIds[staticId] or {})[categoryId] or {}
                local component = children[dynamicId]
                return component and not component.destroyed and component or nil
            end,
        },
    }
    _G.prettyui = {
        NewComponent = function(componentType, parent, _componentIds)
            assert(componentType == "Canvas" and parent == tabParent)
            local canvas = setmetatable({
                staticID = 1,
                categoryID = 1,
                dynamicID = #tab.canvases + 1,
                rectangles = {},
                gradients = {},
                draws = 0,
                alphas = {},
                destroyed = false,
            }, { __index = CANVAS_METHODS, __newindex = setCanvasField })
            tab.canvases[canvas.dynamicID] = canvas
            return canvas
        end,
    }
    return tab
end

---@class FakeSettingsView
---@field checkboxes table[] each AddCheckboxButton's choices and options, in order
---@field dropdowns table[] each AddComboBox, with its options and selected id
---@field pickers table[] each AddColourPicker, with its options, value and how often it was opened
---@field destroyed boolean

local SETTINGS_VIEW_METHODS = {
    AddTitle = function(_view, _text) end,
    AddText = function(_view, _textOrOptions) end,
    AddCheckboxButton = function(view, choices, options)
        table.insert(view.checkboxes, { choices = choices, options = options })
    end,
    AddComboBox = function(view, options)
        local dropdown = {
            options = options,
            selected = options.selectedID,
            Select = function(dropdown, id)
                dropdown.selected = id
                dropdown.options.onChange(dropdown, id, nil, ui.SelectionChangeEvent.SELECTED)
            end,
        }
        table.insert(view.dropdowns, dropdown)
        return dropdown
    end,
    AddColourPicker = function(view, options)
        local picker = {
            options = options,
            value = options.value,
            opened = 0,
            SetValue = function(picker, colour, notify)
                picker.value = colour
                if notify ~= false then
                    picker.options.onChange(picker, colour)
                end
            end,
            Open = function(picker)
                picker.opened = picker.opened + 1
                return true
            end,
        }
        table.insert(view.pickers, picker)
        return picker
    end,
    Destroy = function(view)
        view.destroyed = true
    end,
}

---@return FakeSettingsView[] views every settings view mounted, oldest first
function FakeClient.InstallSettingsView()
    local views = {}
    _G.ui = _G.ui or {}
    _G.ui.SelectionChangeEvent = { DESELECTED = 0, SELECTED = 1 }
    _G.prettyui = _G.prettyui or {}
    _G.prettyui.SimpleView = {
        new = function(_parent, _options)
            local view = setmetatable({
                checkboxes = {},
                dropdowns = {},
                pickers = {},
                destroyed = false,
            }, { __index = SETTINGS_VIEW_METHODS })
            table.insert(views, view)
            return view
        end,
    }
    return views
end

function FakeClient.RemoveAll()
    _G.Player = nil
    _G.PersistentDB = nil
    _G.Event = nil
    _G.ui = nil
    _G.prettyui = nil
end

return FakeClient
