--[[
Finds the settings page's controls by the tab, title or label they sit under, so specs don't depend on positions.
]]

local Find = {}

---@param entry table one thing a fake host added
---@return string|nil heading its text if it's a title or a row's label, a text with a width
local function headingOf(entry)
    if entry.kind == "title" then
        return entry.options
    end
    if entry.kind == "text" and type(entry.options) == "table" and entry.options.width then
        return entry.options.text
    end
    return nil
end

---@param view FakeSettingsView
---@param label string
---@return FakeSettingsView page the tab with that label
function Find.Tab(view, label)
    for index, entry in ipairs(view.tabs.entries) do
        if entry.text == label then
            return view.tabs.pages[index]
        end
    end
    error("no tab labelled " .. label, 2)
end

---@param page FakeSettingsView
---@param heading string
---@return integer index where the page added it, failing unless it's there exactly once
local function indexOf(page, heading)
    local found
    for index, entry in ipairs(page.added) do
        if headingOf(entry) == heading then
            assert(not found, "more than one heading " .. heading)
            found = index
        end
    end
    return assert(found, "no heading " .. heading)
end

---@param found table
---@param entry table one thing a fake host added under the heading
local function collect(found, entry)
    if entry.kind == "dropdown" or entry.kind == "picker" then
        table.insert(found[entry.kind .. "s"], entry.object)
    elseif entry.kind == "text" then
        found.description = found.description or entry
    else
        found[entry.kind] = found[entry.kind] or entry.object
    end
end

---@param page FakeSettingsView
---@param heading string|nil a title or a row's label, or nil for the top of the page
---@return table found the label's options or title, its dropdowns, pickers, radio, checkboxes and first other text
function Find.Under(page, heading)
    local start = heading and indexOf(page, heading) or 0
    local opener = page.added[start] or {}
    local found = { label = opener.options, dropdowns = {}, pickers = {} }
    for index = start + 1, #page.added do
        local entry = page.added[index]
        if entry.kind == "title" or (opener.kind ~= "title" and headingOf(entry)) then
            break
        end
        collect(found, entry)
    end
    return found
end

return Find
