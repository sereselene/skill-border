--[[
Stand ins for the client's Player, Event, PersistentDB, font and sprite names and Skills tab, so specs run outside the game.
]]

local FakeClient = {}

---@class FakePlayer
---@field available boolean whether a player is logged in
---@field experienceBySkillId table<integer, any> what GetXPUncapped gives for each skill id
---@field boostBySkillId table<integer, integer> how far each skill is boosted, or drained when below 0

---@param experienceBySkillId table<integer, any>
---@param available boolean
---@return FakePlayer player change its fields to change what the client reports
function FakeClient.InstallPlayer(experienceBySkillId, available)
    local player =
        { available = available, experienceBySkillId = experienceBySkillId, boostBySkillId = {} }
    _G.Player = {
        GetLevelCapped = function(_skillId)
            return 99
        end,
        GetLevelGameplay = function(skillId)
            return 99 + (player.boostBySkillId[skillId] or 0)
        end,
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

---@param fontByName table<string, integer> each font the client has, by name, any other raising as the client might
function FakeClient.InstallFonts(fontByName)
    _G.id = {
        Font = setmetatable(fontByName, {
            __index = function(_, name)
                error("no font " .. name)
            end,
        }),
    }
end

---@param missing string|nil a virtual level icon sprite the client doesn't have
function FakeClient.InstallSprites(missing)
    local spriteByName = {}
    for index = 0, 7 do
        spriteByName["VTLVL_STATMAX_ICONS_" .. index] = 14837 + index
        spriteByName["VTLVL_STATMAX_ICONS2_" .. index] = 14845 + index
    end
    if missing then
        spriteByName[missing] = nil
    end
    _G.id = _G.id or {}
    _G.id.Sprite = setmetatable(spriteByName, {
        __index = function()
            return -1
        end,
    })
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
---@field number integer its place in the order canvases were made, from 1
---@field unknownReads string[] every field read that a canvas doesn't have, such as a card's xyGlobal

---@class FakeSprite
---@field number integer its place in the order sprites were made, from 1
---@field sprite integer the sprite id set
---@field clickthrough boolean|nil
---@field position integer[]|nil in the card layer
---@field size integer[]|nil
---@field destroyed boolean

---@class FakeSkillsTab
---@field loaded boolean whether interface 1466 is loaded
---@field grid table the tile grid, with its place, size, scroll, visibility and screen position
---@field tiles table<integer, table> each tile by dynamic id, three to a row
---@field canvases FakeCanvas[] every canvas created, oldest first, each a child of the card layer after the cards
---@field sprites FakeSprite[] every sprite created, oldest first, each a child of the card layer
---@field cards table<integer, table> each card sprite's place and size by dynamic id, the same as the tile's, then each canvas and sprite
---@field topLevels table<integer, table> each tile's top level number by dynamic id, 24 and 2 in from its card, 18 by 11
---@field layers table<integer, table> the static layers 2 to 7 in the tab parent, by static id, 7 being the grid
---@field moves any[] each MoveToFront in order, a layer as its static id, a canvas as "canvas" and a sprite as "sprite", each with its number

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
    MoveToFront = function(canvas)
        table.insert(canvas.moves, "canvas " .. canvas.number)
    end,
    Destroy = function(canvas)
        canvas.destroyed = true
    end,
}

local SPRITE_METHODS = {
    SetPos = function(sprite, x, y)
        sprite.position = { x, y }
    end,
    SetSize = CANVAS_METHODS.SetSize,
    MoveToFront = function(sprite)
        table.insert(sprite.moves, "sprite " .. sprite.number)
    end,
    Destroy = CANVAS_METHODS.Destroy,
}

---@param canvas FakeCanvas
---@param field string
---@return function|nil method the canvas method, nil for any other field, which is recorded
local function getCanvasField(canvas, field)
    local method = CANVAS_METHODS[field]
    if method == nil then
        table.insert(rawget(canvas, "unknownReads"), field)
    end
    return method
end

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
    local tab = {
        loaded = true,
        tiles = {},
        canvases = {},
        sprites = {},
        cards = {},
        topLevels = {},
        layers = {},
        moves = {},
    }
    local function moveToFront(layer)
        table.insert(tab.moves, layer.staticID)
    end
    tab.grid = {
        x = 5,
        y = 30,
        width = 180,
        height = 270,
        scrollX = 0,
        scrollY = 0,
        visibleGlobal = true,
        xyGlobal = { x = 105, y = 130 },
        staticID = 7,
        MoveToFront = moveToFront,
    }
    for staticId = 2, 6 do
        tab.layers[staticId] = { staticID = staticId, MoveToFront = moveToFront }
    end
    tab.layers[7] = tab.grid
    for tileId = 0, 28 do
        local position = { x = 105 + tileId % 3 * 60, y = 130 + tileId // 3 * 27 }
        tab.tiles[tileId] = { width = 60, height = 27, xyGlobal = position }
        tab.cards[tileId] =
            { width = 60, height = 27, xyGlobal = { x = position.x, y = position.y } }
        tab.topLevels[tileId] =
            { width = 18, height = 11, xyGlobal = { x = position.x + 24, y = position.y + 2 } }
    end
    local componentByStaticId = setmetatable({ [1] = {} }, { __index = tab.layers })
    local childrenByIds =
        { [2] = { [0] = tab.cards }, [4] = { [0] = tab.topLevels }, [7] = { [0] = tab.tiles } }
    _G.ui = {
        Canvas = "Canvas",
        Sprite = "Sprite",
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
            assert(parent == tab.layers[2])
            if componentType == "Sprite" then
                local number = #tab.sprites + 1
                local sprite = setmetatable({
                    staticID = 2,
                    categoryID = 0,
                    dynamicID = 100 + number,
                    number = number,
                    moves = tab.moves,
                    destroyed = false,
                }, { __index = SPRITE_METHODS })
                tab.sprites[number] = sprite
                tab.cards[sprite.dynamicID] = sprite
                return sprite
            end
            assert(componentType == "Canvas")
            local number = #tab.canvases + 1
            local canvas = setmetatable({
                staticID = 2,
                categoryID = 0,
                dynamicID = 28 + number,
                number = number,
                unknownReads = {},
                rectangles = {},
                gradients = {},
                draws = 0,
                moves = tab.moves,
                alphas = {},
                destroyed = false,
            }, { __index = getCanvasField, __newindex = setCanvasField })
            tab.canvases[number] = canvas
            tab.cards[canvas.dynamicID] = canvas
            return canvas
        end,
    }
    return tab
end

---@class FakeSettingsView
---@field titles string[] each AddTitle's text, in order
---@field texts any[] each AddText's text or options, in order
---@field shownTexts table[] each ui.Text AddText returned, whose content the page may change later
---@field checkboxes table[] each AddCheckboxButton's choices and options, in order
---@field radios table[] each AddRadioButton's choices and options, in order
---@field dropdowns table[] each AddComboBox, with its options, selected id and whether it's disabled
---@field pickers table[] each AddColourPicker, with its options, value, how often it was opened and whether it's disabled
---@field sections FakeSettingsView[] each AddCollapseButton, with its text and options, and like PrettyUI's no AddColourPicker or AddTabs
---@field tabs table|nil the AddTabs group, with its entries, options and one FakeSettingsView page per entry
---@field options table|nil the options a SimpleView or collapse section was made with
---@field destroyed boolean
---@field added table[] every title, text, dropdown, picker, radio and checkbox group, in order, as { kind, options, object }

---@param methods table
---@return table host a FakeSettingsView with those methods
local function newSettingsHost(methods)
    return setmetatable({
        added = {},
        titles = {},
        texts = {},
        shownTexts = {},
        checkboxes = {},
        radios = {},
        dropdowns = {},
        pickers = {},
        sections = {},
        destroyed = false,
    }, { __index = methods })
end

---@param view FakeSettingsView
---@param kind string
---@param options any what the Add method was given
---@param object any what it gave back, or the fake's record of it
---@return any object
local function note(view, kind, options, object)
    table.insert(view.added, { kind = kind, options = options, object = object })
    return object
end

local SECTION_METHODS = {
    AddTitle = function(view, text)
        table.insert(view.titles, text)
        note(view, "title", text)
    end,
    AddText = function(view, textOrOptions)
        table.insert(view.texts, textOrOptions)
        local text =
            { content = type(textOrOptions) == "table" and textOrOptions.text or textOrOptions }
        table.insert(view.shownTexts, text)
        return note(view, "text", textOrOptions, text)
    end,
    AddCheckboxButton = function(view, choices, options)
        local group = { choices = choices, options = options }
        table.insert(view.checkboxes, group)
        note(view, "checkboxes", options, group)
    end,
    AddRadioButton = function(view, choices, options)
        local group = { choices = choices, options = options }
        table.insert(view.radios, group)
        note(view, "radio", options, group)
    end,
    AddComboBox = function(view, options)
        local dropdown = {
            options = options,
            selected = options.selectedID,
            disabled = options.disabled == true,
            Select = function(dropdown, id)
                dropdown.selected = id
                dropdown.options.onChange(dropdown, id, nil, ui.SelectionChangeEvent.SELECTED)
            end,
            SetDisabled = function(dropdown, disabled)
                dropdown.disabled = disabled
            end,
        }
        table.insert(view.dropdowns, dropdown)
        return note(view, "dropdown", options, dropdown)
    end,
}

local CONTENT_HOST_METHODS = setmetatable({}, { __index = SECTION_METHODS })

function CONTENT_HOST_METHODS.AddTabs(view, entries, options)
    local tabs = {
        entries = entries,
        options = options,
        pages = {},
        GetPage = function(tabs, index)
            return tabs.pages[index]
        end,
    }
    for index in ipairs(entries) do
        tabs.pages[index] = newSettingsHost(CONTENT_HOST_METHODS)
    end
    view.tabs = tabs
    return tabs
end

function CONTENT_HOST_METHODS.AddCollapseButton(view, text, options)
    local section = newSettingsHost(SECTION_METHODS)
    section.text = text
    section.options = options
    table.insert(view.sections, section)
    return section
end

function CONTENT_HOST_METHODS.AddColourPicker(view, options)
    local picker = {
        options = options,
        value = options.value,
        opened = 0,
        disabled = options.disabled == true,
        SetValue = function(picker, colour, notify)
            picker.value = colour
            if notify ~= false then
                picker.options.onChange(picker, colour)
            end
        end,
        Open = function(picker)
            if picker.disabled then
                return false
            end
            picker.opened = picker.opened + 1
            return true
        end,
        SetDisabled = function(picker, disabled)
            picker.disabled = disabled
        end,
    }
    table.insert(view.pickers, picker)
    return note(view, "picker", options, picker)
end

function CONTENT_HOST_METHODS.Destroy(view)
    view.destroyed = true
end

---@return FakeSettingsView[] views every settings view mounted, oldest first
function FakeClient.InstallSettingsView()
    local views = {}
    _G.ui = _G.ui or {}
    _G.ui.SelectionChangeEvent = { DESELECTED = 0, SELECTED = 1 }
    _G.prettyui = _G.prettyui or {}
    _G.prettyui.SimpleView = {
        new = function(_parent, options)
            local view = newSettingsHost(CONTENT_HOST_METHODS)
            view.options = options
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
    _G.id = nil
end

return FakeClient
