local BorderLayer = require("src/ui/border_layer")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Choices = require("src/core/choices")
local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")
local SettingsOptions = require("src/data/settings_options")
local Styles = require("src/data/styles")

local BORDERS, COLOURS, CARDS = 1, 2, 3

describe("settings page", function()
    local SettingsPage
    local held
    local settings
    local views
    local view
    local printed
    local realPrint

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

    ---@param index integer
    ---@return table page the tab's page in the newest view
    local function page(index)
        return views[#views].tabs.pages[index]
    end

    ---@param group table a checkbox group
    ---@param label string
    ---@param selected boolean
    local function tick(group, label, selected)
        for _, choice in ipairs(group.choices) do
            if choice.text == label then
                group.options.onChange(group, {}, choice.value, selected)
            end
        end
    end

    ---@param picker table
    ---@param colour integer packed 0xRRGGBBAA, as the picker gives it
    local function accept(picker, colour)
        picker.value = colour
        picker.options.onChange(picker, colour)
    end

    before_each(function()
        printed = {}
        realPrint = _G.print
        _G.print = function(line)
            table.insert(printed, line)
        end
        package.loaded["src/core/safe"] = nil
        package.loaded["src/ui/settings_page"] = nil
        SettingsPage = require("src/ui/settings_page")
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
        _G.print = realPrint
    end)

    it(
        "shows each milestone's switch, colour and swatch, with Custom for an unnamed colour",
        function()
            assert.is_true(page(BORDERS).checkboxes[1].choices[5].selected)
            assert.are.equal("Silver", shown(page(COLOURS).dropdowns[1]))
            assert.are.equal(0xa7b0baff, page(COLOURS).pickers[1].value)
            assert.are.equal("Custom", shown(page(COLOURS).dropdowns[3]))
            assert.are.equal(0x123abcff, page(COLOURS).pickers[3].value)
            assert.are.equal("0 pixels, on the edge", shown(page(BORDERS).dropdowns[5]))
        end
    )

    ---@param tabs table a fake tab group
    ---@return table[] counts each page's dropdowns, pickers, checkbox groups and collapse sections, then its sub tabs' counts
    local function countsIn(tabs)
        local counts = {}
        for index, tabPage in ipairs(tabs.pages) do
            counts[index] = {
                #tabPage.dropdowns,
                #tabPage.pickers,
                #tabPage.checkboxes,
                #tabPage.sections,
                tabPage.tabs and countsIn(tabPage.tabs) or {},
            }
        end
        return counts
    end

    ---@return table[] counts what each tab holds, as countsIn gives it
    local function builtCounts()
        return countsIn(views[#views].tabs)
    end

    local BUILT = {
        { 5, 0, 1, 0, {} },
        { 35, 35, 0, 0, {} },
        { 10, 5, 1, 0, {} },
    }

    it("builds one row of tabs at the top, with no intro line and no tabs inside tabs", function()
        assert.are.same({}, view.texts)
        assert.are.same({}, view.titles)
        for index, tab in ipairs(SettingsOptions.TABS) do
            assert.are.same({ text = tab.label }, view.tabs.entries[index])
        end
        assert.are.equal(#SettingsOptions.TABS, #view.tabs.entries)
        assert.are.same(BUILT, builtCounts())
    end)

    it("scrolls only inside the tab pages, below a tab row as high as the settings area", function()
        assert.is_false(view.options.scrollable)
        assert.are.equal(300, view.options.height)
        assert.are.equal(300, view.tabs.options.height)
        assert.is_true(view.tabs.options.scrollable)
    end)

    it("adds colour pickers only to tab pages, never to a section without them", function()
        assert.are.same({}, printed)
        assert.are.same(BUILT, builtCounts())
    end)

    it(
        "builds every other section when one fails, and prints the failure once with its tab",
        function()
            settings.milestonesShown = nil
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            assert.are.equal(1, #printed)
            assert.are.equal(1, printed[1]:find("Skill Border: Borders: ", 1, true))
            local expected = { table.unpack(BUILT) }
            expected[BORDERS] = { 5, 0, 0, 0, {} }
            assert.are.same(expected, builtCounts())
        end
    )

    it(
        "shows the milestone switches as checkboxes on one row, each saving its own milestone",
        function()
            local switches = page(BORDERS).checkboxes[1]
            assert.is_true(switches.options.inline)
            tick(switches, "200m XP", false)
            assert.are.same({ value = 0 }, held.skill_border_milestone_shown_200m)
            assert.is_false(settings.milestonesShown["200m"])
            assert.is_true(settings.milestonesShown["150"])
            assert.spy(BorderLayer.MarkChanged).was_called(1)
            tick(switches, "99", false)
            assert.are.same({ value = 0 }, held.skill_border_milestone_shown_99)
            assert.is_nil(held.skill_border_milestone_shown_110)
            assert.spy(BorderLayer.MarkChanged).was_called(2)
        end
    )

    it("orders Borders as Style, Effect, Animation, its line, Thickness and Inset", function()
        local shownTexts = {}
        for _, text in ipairs(page(BORDERS).texts) do
            table.insert(shownTexts, type(text) == "table" and text.text or text)
        end
        assert.are.same({
            "Style",
            "Effect",
            "Animation",
            "Animation picks which milestones move. Effect picks how they move.",
            "Thickness",
            "Inset",
        }, shownTexts)
        for position, choice in ipairs({
            { label = "Ombre", key = "skill_border_style" },
            { label = "Colour cycle", key = "skill_border_effect" },
            { label = "Every milestone", key = "skill_border_animation" },
            { label = "3 pixels", key = "skill_border_border_thickness" },
            { label = "2 pixels in", key = "skill_border_border_inset" },
        }) do
            pick(page(BORDERS).dropdowns[position], choice.label)
            assert.is_not_nil(held[choice.key])
        end
    end)

    it("puts every colour group in use first, marked In use, each with its rows", function()
        local default =
            { "Milestone colours", "Ombre colours", "Category colours", "Cycle colours" }
        for _, case in ipairs({
            {
                style = "ombre",
                effect = "styleDefault",
                titles = { "Ombre colours (In use)", default[1], default[3], default[4] },
                keys = { [1] = "skill_border_ombre_start_colour_99" },
            },
            {
                style = "category",
                effect = "styleDefault",
                titles = { "Category colours (In use)", default[1], default[2], default[4] },
                keys = { [1] = "skill_border_category_colour_combat" },
            },
            {
                style = "glow",
                effect = "colourCycle",
                titles = { "Cycle colours (In use)", default[1], default[2], default[3] },
                keys = { [1] = "skill_border_cycle_colour_1_99" },
            },
            {
                style = "ombre",
                effect = "colourCycle",
                titles = {
                    "Ombre colours (In use)",
                    "Cycle colours (In use)",
                    default[1],
                    default[3],
                },
                keys = {
                    [1] = "skill_border_ombre_start_colour_99",
                    [11] = "skill_border_cycle_colour_1_99",
                    [26] = "skill_border_milestone_colour_99",
                },
            },
            {
                style = "glow",
                effect = "styleDefault",
                titles = default,
                keys = { [1] = "skill_border_milestone_colour_99" },
            },
        }) do
            settings.style, settings.effect = case.style, case.effect
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            assert.are.same(case.titles, page(COLOURS).titles)
            assert.are.same(BUILT, builtCounts())
            for position, key in pairs(case.keys) do
                pick(page(COLOURS).dropdowns[position], "Gold")
                assert.are.same({ value = 0xd4a93c }, held[key])
            end
        end
    end)

    it("starts on Borders, and opens again on the tab last shown", function()
        assert.are.equal(BORDERS, view.tabs.options.activeIndex)
        view.tabs.options.onChange(view.tabs, CARDS, nil, page(CARDS))
        SettingsPage.Close()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.are.equal(CARDS, views[2].tabs.options.activeIndex)
    end)

    it(
        "saves a named colour under its key, and shows it in the swatch without the picker saving",
        function()
            pick(page(COLOURS).dropdowns[1], "Gold")
            assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
            assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
            assert.are.equal(0xd4a93cff, page(COLOURS).pickers[1].value)
            assert.spy(BorderLayer.MarkChanged).was_called(1)
        end
    )

    it(
        "opens the picker for Custom, saving nothing, and a close without accepting changes nothing",
        function()
            local milestones = page(COLOURS)
            local dropdown = milestones.dropdowns[1]
            dropdown.options.onChange(dropdown, 1, "Blue", ui.SelectionChangeEvent.DESELECTED)
            pick(dropdown, "Custom")
            assert.are.equal(1, milestones.pickers[1].opened)
            assert.are.equal("Silver", shown(dropdown))
            assert.are.equal(0xa7b0baff, milestones.pickers[1].value)
            assert.are.equal(0xa7b0ba, settings.milestoneColours["99"])
            assert.are.same({ skill_border_milestone_colour_120 = { value = 0x123abc } }, held)
            assert.spy(BorderLayer.MarkChanged).was_not_called()
        end
    )

    it("saves an accepted colour once, and shows the matching name or Custom", function()
        local milestones = page(COLOURS)
        accept(milestones.pickers[1], 0xd4a93cff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal("Gold", shown(milestones.dropdowns[1]))
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        accept(milestones.pickers[2], 0xabcdef80)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_110)
        assert.are.equal(0xabcdef, settings.milestoneColours["110"])
        assert.are.equal("Custom", shown(milestones.dropdowns[2]))
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("saves the inset picked", function()
        pick(page(BORDERS).dropdowns[5], "2 pixels in")
        assert.are.same({ value = 2 }, held.skill_border_border_inset)
        assert.are.equal(2, settings.borderInset)
    end)

    it("lists every style by name in the Style dropdown, and saves the style picked", function()
        Styles.BY_ID.added = { name = "Added style", milestones = Styles.BY_ID.solid.milestones }
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
        require("src/ui/settings_page").Open({ width = 400, height = 300 }, settings)
        local dropdown = page(BORDERS).dropdowns[1]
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
        pick(page(BORDERS).dropdowns[4], "3 pixels")
        assert.are.same({ value = 3 }, held.skill_border_border_thickness)
        assert.are.equal(3, settings.borderThickness)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a category colour under its own key, and offers Rainbow by category", function()
        local colours = page(COLOURS)
        pick(colours.dropdowns[16], "Gold")
        accept(colours.pickers[20], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_category_colour_combat)
        assert.are.same({ value = 0xabcdef }, held.skill_border_category_colour_elite)
        assert.are.equal(0xd4a93c, settings.categoryColours.combat)
        assert.are.equal(0xabcdef, settings.categoryColours.elite)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
        pick(page(BORDERS).dropdowns[1], "Rainbow by category")
        assert.are.same({ value = "category" }, held.skill_border_style)
    end)

    it("saves the animation picked", function()
        assert.are.equal("200m only", shown(page(BORDERS).dropdowns[3]))
        pick(page(BORDERS).dropdowns[3], "Every milestone")
        assert.are.same({ value = "everyMilestone" }, held.skill_border_animation)
        assert.are.equal("everyMilestone", settings.animation)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a 99 start and a 200m end on their Ombre rows under their own keys", function()
        local colours = page(COLOURS)
        assert.are.equal(0, #colours.checkboxes)
        pick(colours.dropdowns[6], "Gold")
        accept(colours.pickers[15], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_ombre_start_colour_99)
        assert.are.same({ value = 0xabcdef }, held.skill_border_ombre_end_colour_200m)
        assert.are.equal(0xd4a93c, settings.ombreStartColours["99"])
        assert.are.equal(0xabcdef, settings.ombreEndColours["200m"])
        assert.are.equal(0xd4a93cff, colours.pickers[6].value)
        assert.are.equal("Custom", shown(colours.dropdowns[15]))
        assert.is_nil(held.skill_border_ombre_end_colour_99)
        assert.is_nil(held.skill_border_ombre_start_colour_200m)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.is_nil(held.skill_border_milestone_colour_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it(
        "saves the effect picked, and a 99 colour 1 and a 200m colour 3 under their own keys",
        function()
            local borders, colours = page(BORDERS), page(COLOURS)
            assert.are.equal("Style default", shown(borders.dropdowns[2]))
            pick(borders.dropdowns[2], "Colour cycle")
            pick(colours.dropdowns[21], "Gold")
            accept(colours.pickers[35], 0xabcdefff)
            assert.are.same({ value = "colourCycle" }, held.skill_border_effect)
            assert.are.same({ value = 0xd4a93c }, held.skill_border_cycle_colour_1_99)
            assert.are.same({ value = 0xabcdef }, held.skill_border_cycle_colour_3_200m)
            assert.are.equal("colourCycle", settings.effect)
            assert.are.equal(0xd4a93c, settings.cycleColours1["99"])
            assert.are.equal(0xabcdef, settings.cycleColours3["200m"])
            assert.is_nil(held.skill_border_ombre_start_colour_99)
            assert.is_nil(held.skill_border_ombre_end_colour_200m)
            assert.is_nil(held.skill_border_cycle_colour_3_99)
            assert.is_nil(held.skill_border_cycle_colour_1_200m)
            assert.is_nil(held.skill_border_milestone_colour_99)
            assert.is_nil(held.skill_border_milestone_colour_200m)
            assert.spy(BorderLayer.MarkChanged).was_called(3)
        end
    )

    it("fits three cycle colours on one line with a narrower label and dropdowns", function()
        local colours = page(COLOURS)
        assert.are.same({ text = "99", width = 100 }, colours.texts[17])
        for position = 21, 23 do
            assert.are.equal(90, colours.dropdowns[position].options.width)
        end
        assert.are.equal(110, colours.dropdowns[1].options.width)
    end)

    it("saves the card switch, a card sprite and a tint under their own keys", function()
        local cards = page(CARDS)
        tick(cards.checkboxes[1], "Show card backgrounds", true)
        pick(cards.dropdowns[1], "Gold")
        assert.are.equal("None", shown(cards.dropdowns[2]))
        pick(cards.dropdowns[10], "Gold")
        assert.are.same({ value = 1 }, held.skill_border_card_backgrounds)
        assert.are.same(
            { value = "STATS_BACKGROUND_MEMBERS_BUTTON_0" },
            held.skill_border_card_sprite_99
        )
        assert.are.same({ value = 0xd4a93c }, held.skill_border_card_tint_200m)
        assert.are.equal(0xd4a93cff, cards.pickers[5].value)
        pick(cards.dropdowns[10], "None")
        assert.are.same({ value = 0x000000 }, held.skill_border_card_tint_200m)
        assert.are.equal(0x000000ff, cards.pickers[5].value)
        assert.is_true(settings.cardBackgrounds)
        assert.spy(BorderLayer.MarkChanged).was_called(4)
    end)

    it("lists only the card sprites the client knows, and None only on the tint rows", function()
        assert.are.same({ "Game default", "Gold" }, labels(page(CARDS).dropdowns[1]))
        for _, host in ipairs({ page(BORDERS), page(COLOURS) }) do
            for _, dropdown in ipairs(host.dropdowns) do
                assert.is_nil(Choices.IdFor(labels(dropdown), "None"))
            end
        end
        assert.is_not_nil(Choices.IdFor(labels(page(CARDS).dropdowns[2]), "None"))
    end)

    it("destroys the old page when opened again, and the page on close", function()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.is_true(views[1].destroyed)
        SettingsPage.Close()
        assert.is_true(views[2].destroyed)
    end)
end)
