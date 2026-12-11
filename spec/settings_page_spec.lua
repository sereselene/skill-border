local BorderLayer = require("src/ui/border_layer")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Choices = require("src/core/choices")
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
                dropdown.selected = entry.id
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

    ---@param dropdown table
    ---@return string[] labels every entry the dropdown lists
    local function labels(dropdown)
        local listed = {}
        for _, entry in ipairs(dropdown.options.entries) do
            table.insert(listed, entry.label)
        end
        return listed
    end

    ---@param picker table
    ---@param colour integer packed 0xRRGGBBAA, as the picker gives it
    local function accept(picker, colour)
        picker.value = colour
        picker.options.onChange(picker, colour)
    end

    before_each(function()
        held =
            FakeClient.InstallDatabase({ skill_border_milestone_colour_120 = { value = 0x123abc } })
        settings = SavedSettings.Load()
        FakeClient.InstallSpriteIds({ STATS_BACKGROUND_MEMBERS_BUTTON_0 = 16606 })
        CardSpriteIds.Load()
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
        "shows each milestone's switch, colour and swatch, with Custom for an unnamed colour",
        function()
            assert.is_true(view.checkboxes[5].choices[1].selected)
            assert.are.equal("Silver", shown(view.dropdowns[1]))
            assert.are.equal(0xa7b0baff, view.pickers[1].value)
            assert.are.equal("Custom", shown(view.dropdowns[3]))
            assert.are.equal(0x123abcff, view.pickers[3].value)
            assert.are.equal("0 pixels, on the edge", shown(view.dropdowns[32]))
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

    it(
        "saves a named colour under its key, and shows it in the swatch without the picker saving",
        function()
            pick(view.dropdowns[1], "Gold")
            assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
            assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
            assert.are.equal(0xd4a93cff, view.pickers[1].value)
            assert.spy(BorderLayer.MarkChanged).was_called(1)
        end
    )

    it(
        "opens the picker for Custom, saving nothing, and a close without accepting changes nothing",
        function()
            local dropdown = view.dropdowns[1]
            dropdown.options.onChange(dropdown, 1, "Blue", ui.SelectionChangeEvent.DESELECTED)
            pick(dropdown, "Custom")
            assert.are.equal(1, view.pickers[1].opened)
            assert.are.equal("Silver", shown(dropdown))
            assert.are.equal(0xa7b0baff, view.pickers[1].value)
            assert.are.equal(0xa7b0ba, settings.milestoneColours["99"])
            assert.are.same({ skill_border_milestone_colour_120 = { value = 0x123abc } }, held)
            assert.spy(BorderLayer.MarkChanged).was_not_called()
        end
    )

    it("saves an accepted colour once, and shows the matching name or Custom", function()
        accept(view.pickers[1], 0xd4a93cff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal("Gold", shown(view.dropdowns[1]))
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        accept(view.pickers[2], 0xabcdef80)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_110)
        assert.are.equal(0xabcdef, settings.milestoneColours["110"])
        assert.are.equal("Custom", shown(view.dropdowns[2]))
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("saves the inset picked", function()
        pick(view.dropdowns[32], "2 pixels in")
        assert.are.same({ value = 2 }, held.skill_border_border_inset)
        assert.are.equal(2, settings.borderInset)
    end)

    it("lists every style by name in the Style dropdown, and saves the style picked", function()
        Styles.BY_ID.added = { name = "Added style", milestones = Styles.BY_ID.solid.milestones }
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
        require("src/ui/settings_page").Open({ width = 400, height = 300 }, settings)
        local dropdown = views[2].dropdowns[31]
        local names = {}
        for _, style in pairs(Styles.BY_ID) do
            table.insert(names, style.name)
        end
        table.sort(names)
        assert.are.same(names, labels(dropdown))
        assert.are.equal("Original", shown(dropdown))
        pick(dropdown, "Ombre")
        assert.are.same({ value = "ombre" }, held.skill_border_style)
        assert.are.equal("ombre", settings.style)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        Styles.BY_ID.added = nil
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
    end)

    it("saves the thickness picked", function()
        pick(view.dropdowns[33], "3 pixels")
        assert.are.same({ value = 3 }, held.skill_border_border_thickness)
        assert.are.equal(3, settings.borderThickness)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a category colour under its own key, and offers Rainbow by category", function()
        pick(view.dropdowns[16], "Gold")
        accept(view.pickers[20], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_category_colour_combat)
        assert.are.same({ value = 0xabcdef }, held.skill_border_category_colour_elite)
        assert.are.equal(0xd4a93c, settings.categoryColours.combat)
        assert.are.equal(0xabcdef, settings.categoryColours.elite)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
        pick(view.dropdowns[31], "Rainbow by category")
        assert.are.same({ value = "category" }, held.skill_border_style)
    end)

    it("saves the animation picked", function()
        assert.are.equal("200m only", shown(view.dropdowns[34]))
        pick(view.dropdowns[34], "Every milestone")
        assert.are.same({ value = "everyMilestone" }, held.skill_border_animation)
        assert.are.equal("everyMilestone", settings.animation)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a 99 start and a 200m end on their Ombre rows under their own keys", function()
        assert.are.equal(6, #view.checkboxes)
        pick(view.dropdowns[6], "Gold")
        accept(view.pickers[15], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_ombre_start_colour_99)
        assert.are.same({ value = 0xabcdef }, held.skill_border_ombre_end_colour_200m)
        assert.are.equal(0xd4a93c, settings.ombreStartColours["99"])
        assert.are.equal(0xabcdef, settings.ombreEndColours["200m"])
        assert.are.equal(0xd4a93cff, view.pickers[6].value)
        assert.are.equal("Custom", shown(view.dropdowns[15]))
        assert.is_nil(held.skill_border_ombre_end_colour_99)
        assert.is_nil(held.skill_border_ombre_start_colour_200m)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.is_nil(held.skill_border_milestone_colour_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("saves the card switch, a card sprite and a tint under their own keys", function()
        view.checkboxes[6].options.onChange(nil, {}, nil, true)
        pick(view.dropdowns[21], "Gold")
        assert.are.equal("None", shown(view.dropdowns[22]))
        pick(view.dropdowns[30], "Gold")
        assert.are.same({ value = 1 }, held.skill_border_card_backgrounds)
        assert.are.same(
            { value = "STATS_BACKGROUND_MEMBERS_BUTTON_0" },
            held.skill_border_card_sprite_99
        )
        assert.are.same({ value = 0xd4a93c }, held.skill_border_card_tint_200m)
        assert.are.equal(0xd4a93cff, view.pickers[25].value)
        pick(view.dropdowns[30], "None")
        assert.are.same({ value = 0x000000 }, held.skill_border_card_tint_200m)
        assert.are.equal(0x000000ff, view.pickers[25].value)
        assert.is_true(settings.cardBackgrounds)
        assert.spy(BorderLayer.MarkChanged).was_called(4)
    end)

    it("lists only the card sprites the client knows, and None only on the tint rows", function()
        assert.are.same({ "Game default", "Gold" }, labels(view.dropdowns[21]))
        for position = 1, 20 do
            assert.is_nil(Choices.IdFor(labels(view.dropdowns[position]), "None"))
        end
        assert.is_not_nil(Choices.IdFor(labels(view.dropdowns[22]), "None"))
    end)

    it("destroys the old page when opened again, and the page on close", function()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.is_true(views[1].destroyed)
        SettingsPage.Close()
        assert.is_true(views[2].destroyed)
    end)
end)
