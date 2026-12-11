local BorderLayer = require("src/ui/border_layer")
local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")
local SettingsPage = require("src/ui/settings_page")
local Styles = require("src/data/styles")

describe("settings page", function()
    local held
    local settings
    local views
    local view

    ---@param dropdown table
    ---@param label string
    local function pick(dropdown, label)
        for _, entry in ipairs(dropdown.options.entries) do
            if entry.label == label then
                dropdown.options.onChange(
                    dropdown,
                    entry.id,
                    label,
                    ui.SelectionChangeEvent.SELECTED
                )
            end
        end
    end

    ---@param dropdown table
    ---@return string|nil label what the dropdown shows
    local function shown(dropdown)
        for _, entry in ipairs(dropdown.options.entries) do
            if entry.id == dropdown.selected then
                return entry.label
            end
        end
        return nil
    end

    ---@param hexBox table
    ---@param reason string the InputFieldActionResult name
    ---@param text string what the player typed
    local function enter(hexBox, reason, text)
        hexBox.text = text
        hexBox.options.onChange(hexBox, ui.InputFieldActionResult[reason], text)
    end

    before_each(function()
        held =
            FakeClient.InstallDatabase({ skill_border_milestone_colour_120 = { value = 0x123abc } })
        settings = SavedSettings.Load()
        views = FakeClient.InstallSettingsView()
        spy.on(BorderLayer, "MarkChanged")
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        view = views[1]
    end)

    after_each(function()
        SettingsPage.Close()
        BorderLayer.MarkChanged:revert()
        FakeClient.RemoveAll()
    end)

    it(
        "shows each milestone's switch, colour, hex and sample, with Custom for an unnamed colour",
        function()
            assert.is_true(view.checkboxes[5].choices[1].selected)
            assert.are.equal("Silver", shown(view.dropdowns[1]))
            assert.are.equal("A7B0BA", view.hexBoxes[1].text)
            assert.are.equal(0xa7b0baff, view.samples[1].rgba)
            assert.are.equal("Custom", shown(view.dropdowns[3]))
            assert.are.equal("123ABC", view.hexBoxes[3].text)
            assert.are.equal(0x123abcff, view.samples[3].rgba)
            assert.are.equal("0 pixels, on the edge", shown(view.dropdowns[7]))
        end
    )

    it(
        "saves a milestone switched off as 0, updates the settings and marks the layer changed",
        function()
            view.checkboxes[5].options.onChange(nil, {}, "200m", false)
            assert.are.same({ value = 0 }, held.skill_border_milestone_shown_200m)
            assert.is_false(settings.milestonesShown["200m"])
            assert.spy(BorderLayer.MarkChanged).was_called(1)
        end
    )

    it("saves a named colour picked, and shows its hex and sample in it", function()
        pick(view.dropdowns[1], "Gold")
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
        assert.are.equal("D4A93C", view.hexBoxes[1].text)
        assert.are.equal(0xd4a93cff, view.samples[1].rgba)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves nothing for a deselection or for picking Custom", function()
        local dropdown = view.dropdowns[1]
        dropdown.options.onChange(dropdown, 1, "Blue", ui.SelectionChangeEvent.DESELECTED)
        pick(dropdown, "Custom")
        assert.are.same({ skill_border_milestone_colour_120 = { value = 0x123abc } }, held)
        assert.spy(BorderLayer.MarkChanged).was_not_called()
    end)

    it("saves a valid hex on Enter or click away, and shows the matching name or Custom", function()
        enter(view.hexBoxes[1], "SUBMIT", "#d4a93c")
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal("Gold", shown(view.dropdowns[1]))
        assert.are.equal("D4A93C", view.hexBoxes[1].text)
        enter(view.hexBoxes[2], "SUBMIT_ON_FOCUS_LOSS", "abcdef")
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_110)
        assert.are.equal("Custom", shown(view.dropdowns[2]))
        assert.are.equal("ABCDEF", view.hexBoxes[2].text)
        assert.are.equal(0xabcdefff, view.samples[2].rgba)
    end)

    it("saves nothing for an invalid hex, Escape or typing, and puts the saved hex back", function()
        enter(view.hexBoxes[1], "SUBMIT", "12345")
        assert.are.equal("A7B0BA", view.hexBoxes[1].text)
        enter(view.hexBoxes[1], "SUBMIT_ON_ESCAPE", "ffffff")
        assert.are.equal("A7B0BA", view.hexBoxes[1].text)
        enter(view.hexBoxes[1], "CONTENT_CHANGE", "ffffff")
        assert.are.equal("ffffff", view.hexBoxes[1].text)
        assert.are.same({ skill_border_milestone_colour_120 = { value = 0x123abc } }, held)
        assert.spy(BorderLayer.MarkChanged).was_not_called()
    end)

    it("saves the inset picked", function()
        pick(view.dropdowns[7], "2 pixels in")
        assert.are.same({ value = 2 }, held.skill_border_border_inset)
        assert.are.equal(2, settings.borderInset)
    end)

    it("lists every style by name in the Style dropdown, and saves the style picked", function()
        Styles.BY_ID.added = { name = "Added style", milestones = Styles.BY_ID.solid.milestones }
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
        require("src/ui/settings_page").Open({ width = 400, height = 300 }, settings)
        local dropdown = views[2].dropdowns[6]
        local names, labels = {}, {}
        for _, style in pairs(Styles.BY_ID) do
            table.insert(names, style.name)
        end
        for _, entry in ipairs(dropdown.options.entries) do
            table.insert(labels, entry.label)
        end
        table.sort(names)
        assert.are.same(names, labels)
        assert.are.equal("Original", shown(dropdown))
        pick(dropdown, "Ombre")
        assert.are.same({ value = "ombre" }, held.skill_border_style)
        assert.are.equal("ombre", settings.style)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        Styles.BY_ID.added = nil
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
    end)

    it("destroys the old page when opened again, and the page on close", function()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.is_true(views[1].destroyed)
        SettingsPage.Close()
        assert.is_true(views[2].destroyed)
    end)
end)
