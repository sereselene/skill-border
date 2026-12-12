local BorderLayer = require("src/ui/border_layer")
local CardSpriteIds = require("src/core/card_sprite_ids")
local Choices = require("src/core/choices")
local FakeClient = require("spec/support/fake_client")
local SavedSettings = require("src/core/saved_settings")
local SettingsOptions = require("src/data/settings_options")
local Styles = require("src/data/styles")

local BORDERS, STYLE, CARDS = 1, 2, 3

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

    ---@param radio table a radio group
    ---@param label string
    local function choose(radio, label)
        for _, choice in ipairs(radio.choices) do
            if choice.text == label then
                radio.options.onChange(radio, choice.value)
            end
        end
    end

    ---@return table radio the Style tab's Colour by radio group
    local function colourBy()
        return page(STYLE).radios[1]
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
        FakeClient.InstallFonts({ MUSEO_SANS_11PT_REGULAR = 11, MUSEO_SANS_13PT_REGULAR = 13 })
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
            assert.are.equal("Silver", shown(page(STYLE).dropdowns[3]))
            assert.are.equal(0xa7b0baff, page(STYLE).pickers[1].value)
            assert.are.equal("Custom", shown(page(STYLE).dropdowns[9]))
            assert.are.equal(0x123abcff, page(STYLE).pickers[7].value)
            assert.are.equal("0 pixels, on the edge", shown(page(BORDERS).dropdowns[2]))
        end
    )

    ---@param tabs table a fake tab group
    ---@return table[] counts each page's dropdowns, pickers, checkbox groups and collapse sections, then its sub tabs' counts, then its radio groups
    local function countsIn(tabs)
        local counts = {}
        for index, tabPage in ipairs(tabs.pages) do
            counts[index] = {
                #tabPage.dropdowns,
                #tabPage.pickers,
                #tabPage.checkboxes,
                #tabPage.sections,
                tabPage.tabs and countsIn(tabPage.tabs) or {},
                #tabPage.radios,
            }
        end
        return counts
    end

    ---@return table[] counts what each tab holds, as countsIn gives it
    local function builtCounts()
        return countsIn(views[#views].tabs)
    end

    local BUILT = {
        { 2, 0, 1, 0, {}, 0 },
        { 17, 15, 1, 0, {}, 1 },
        { 10, 5, 1, 0, {}, 0 },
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
            expected[BORDERS] = { 2, 0, 0, 0, {}, 0 }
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

    ---@param tabPage table
    ---@param count integer how many texts to read from the top
    ---@return string[] texts the page's first texts, each as shown
    local function firstTexts(tabPage, count)
        local shownTexts = {}
        for index = 1, count do
            local text = tabPage.texts[index]
            table.insert(shownTexts, type(text) == "table" and text.text or text)
        end
        return shownTexts
    end

    it("orders Borders as Show borders at, then Border size with Thickness and Inset", function()
        local borders = page(BORDERS)
        assert.are.same({ "Show borders at", "Border size" }, borders.titles)
        assert.are.same({ "Thickness", "Inset" }, firstTexts(borders, #borders.texts))
        assert.are.equal(1, #borders.checkboxes)
        for position, choice in ipairs({
            { label = "3 pixels", key = "skill_border_border_thickness" },
            { label = "2 pixels in", key = "skill_border_border_inset" },
        }) do
            pick(borders.dropdowns[position], choice.label)
            assert.is_not_nil(held[choice.key])
        end
    end)

    it("enables colour 2 on the Style tab live when Style changes there to Ombre", function()
        local style = page(STYLE)
        local colour2, colour3 = style.dropdowns[4], style.dropdowns[5]
        assert.is_true(colour2.disabled)
        pick(style.dropdowns[1], "Ombre")
        assert.is_false(colour2.disabled)
        assert.is_false(style.pickers[2].disabled)
        assert.is_true(colour3.disabled)
        assert.are.equal(1, #views)
    end)

    it("orders Style as Style, Animation, Animate at, then Colours, with no line", function()
        local style = page(STYLE)
        assert.are.same({
            "Style",
            "One solid colour.",
            "Animation",
            "Each style moves its own way.",
            "Colour by",
            "99",
        }, firstTexts(style, 6))
        assert.are.same({ "Animate at", "Colours" }, style.titles)
        assert.are.equal(1, #style.checkboxes)
        assert.are.same({ "Colour pulse", "Default" }, labels(style.dropdowns[2]))
        assert.are.equal("Default", shown(style.dropdowns[2]))
        assert.are.equal(1, #style.radios)
        for position, choice in ipairs({
            { label = "Ombre", key = "skill_border_style" },
            { label = "Colour pulse", key = "skill_border_animation" },
        }) do
            pick(style.dropdowns[position], choice.label)
            assert.is_not_nil(held[choice.key])
        end
        assert.are.same({ "Borders", "Style", "Cards" }, {
            view.tabs.entries[1].text,
            view.tabs.entries[2].text,
            view.tabs.entries[3].text,
        })
    end)

    it("shows the milestone or the category rows by Colour by, with no In use", function()
        local milestoneKeys = {
            [3] = "skill_border_milestone_colour_99",
            [4] = "skill_border_milestone_colour_2_99",
            [5] = "skill_border_milestone_colour_3_99",
            [17] = "skill_border_milestone_colour_3_200m",
        }
        local categoryKeys = {
            [3] = "skill_border_category_colour_combat",
            [4] = "skill_border_category_colour_2_combat",
            [5] = "skill_border_category_colour_3_combat",
            [17] = "skill_border_category_colour_3_elite",
        }
        for _, case in ipairs({
            { style = "mastery", colourBy = "milestone", keys = milestoneKeys, label = "99" },
            { style = "ombre", colourBy = "milestone", keys = milestoneKeys, label = "99" },
            { style = "mastery", colourBy = "category", keys = categoryKeys, label = "Combat" },
            { style = "solid", colourBy = "category", keys = categoryKeys, label = "Combat" },
        }) do
            settings.style, settings.colourBy = case.style, case.colourBy
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            assert.are.same({ "Animate at", "Colours" }, page(STYLE).titles)
            assert.are.same({ text = case.label, width = 100 }, page(STYLE).texts[6])
            assert.are.same(BUILT, builtCounts())
            for position, key in pairs(case.keys) do
                pick(page(STYLE).dropdowns[position], "Gold")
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
            pick(page(STYLE).dropdowns[3], "Gold")
            assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
            assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
            assert.are.equal(0xd4a93cff, page(STYLE).pickers[1].value)
            assert.spy(BorderLayer.MarkChanged).was_called(1)
        end
    )

    it(
        "opens the picker for Custom, saving nothing, and a close without accepting changes nothing",
        function()
            local milestones = page(STYLE)
            local dropdown = milestones.dropdowns[3]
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
        local milestones = page(STYLE)
        accept(milestones.pickers[1], 0xd4a93cff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal("Gold", shown(milestones.dropdowns[3]))
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        accept(milestones.pickers[4], 0xabcdef80)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_110)
        assert.are.equal(0xabcdef, settings.milestoneColours["110"])
        assert.are.equal("Custom", shown(milestones.dropdowns[6]))
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("saves the inset picked", function()
        pick(page(BORDERS).dropdowns[2], "2 pixels in")
        assert.are.same({ value = 2 }, held.skill_border_border_inset)
        assert.are.equal(2, settings.borderInset)
    end)

    it("lists every style by name in the Style dropdown, and saves the style picked", function()
        Styles.BY_ID.added = { name = "Added style", milestones = Styles.BY_ID.solid.milestones }
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
        require("src/ui/settings_page").Open({ width = 400, height = 300 }, settings)
        local dropdown = page(STYLE).dropdowns[1]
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
        pick(page(BORDERS).dropdowns[1], "3 pixels")
        assert.are.same({ value = 3 }, held.skill_border_border_thickness)
        assert.are.equal(3, settings.borderThickness)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a category colour under its own key, and offers Mastery", function()
        settings.colourBy = "category"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        local colours = page(STYLE)
        pick(colours.dropdowns[3], "Gold")
        accept(colours.pickers[13], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_category_colour_combat)
        assert.are.same({ value = 0xabcdef }, held.skill_border_category_colour_elite)
        assert.are.equal(0xd4a93c, settings.categoryColours.combat)
        assert.are.equal(0xabcdef, settings.categoryColours.elite)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
        pick(page(STYLE).dropdowns[1], "Mastery")
        assert.are.same({ value = "mastery" }, held.skill_border_style)
    end)

    it("saves the animation picked, and each milestone ticked in Animate at", function()
        local style = page(STYLE)
        pick(style.dropdowns[2], "Colour pulse")
        assert.are.same({ value = "colourPulse" }, held.skill_border_animation)
        assert.are.equal("colourPulse", settings.animation)
        local animateAt = style.checkboxes[1]
        assert.is_true(animateAt.options.inline)
        assert.is_false(animateAt.choices[1].selected)
        assert.is_true(animateAt.choices[5].selected)
        tick(animateAt, "99", true)
        assert.are.same({ value = 1 }, held.skill_border_milestone_animated_99)
        assert.is_true(settings.milestonesAnimated["99"])
        tick(animateAt, "200m XP", false)
        assert.are.same({ value = 0 }, held.skill_border_milestone_animated_200m)
        assert.is_false(settings.milestonesAnimated["200m"])
        assert.is_nil(held.skill_border_milestone_shown_99)
        assert.spy(BorderLayer.MarkChanged).was_called(3)
    end)

    it("saves Ombre's 99 colour 1 and 200m colour 2 under their own keys", function()
        local colours = page(STYLE)
        pick(colours.dropdowns[1], "Ombre")
        pick(colours.dropdowns[3], "Gold")
        accept(colours.pickers[14], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_2_200m)
        assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
        assert.are.equal(0xabcdef, settings.milestoneColours2["200m"])
        assert.are.equal(0xd4a93cff, colours.pickers[1].value)
        assert.are.equal("Custom", shown(colours.dropdowns[16]))
        assert.is_nil(held.skill_border_milestone_colour_2_99)
        assert.is_nil(held.skill_border_milestone_colour_200m)
        assert.is_nil(held.skill_border_milestone_colour_3_99)
        assert.is_nil(held.skill_border_milestone_colour_3_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(3)
    end)

    it("saves Colour pulse, and a 99 colour 2 and a 200m colour 3 under their own keys", function()
        local colours = page(STYLE)
        assert.are.equal("Default", shown(colours.dropdowns[2]))
        pick(colours.dropdowns[2], "Colour pulse")
        pick(colours.dropdowns[4], "Gold")
        accept(colours.pickers[15], 0xabcdefff)
        assert.are.equal("Colour pulse", shown(colours.dropdowns[2]))
        assert.are.same({ value = "colourPulse" }, held.skill_border_animation)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_2_99)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_3_200m)
        assert.are.equal("colourPulse", settings.animation)
        assert.are.equal(0xd4a93c, settings.milestoneColours2["99"])
        assert.are.equal(0xabcdef, settings.milestoneColours3["200m"])
        assert.is_nil(held.skill_border_category_colour_combat)
        assert.is_nil(held.skill_border_category_colour_elite)
        assert.is_nil(held.skill_border_milestone_colour_3_99)
        assert.is_nil(held.skill_border_milestone_colour_2_200m)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.is_nil(held.skill_border_milestone_colour_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(3)
    end)

    it("labels 150 as 150 and Level 150, with no Invention", function()
        assert.are.equal("150", page(BORDERS).checkboxes[1].choices[4].text)
        assert.are.same({ text = "150", width = 100 }, page(STYLE).texts[9])
        assert.are.equal("150", page(STYLE).checkboxes[1].choices[4].text)
        assert.are.same({ text = "Level 150", width = 100 }, page(CARDS).texts[5])
    end)

    it("fits three colours a milestone on one line with narrower dropdowns", function()
        local colours = page(STYLE)
        assert.are.same({ text = "99", width = 100 }, colours.texts[6])
        local others =
            { page(BORDERS).texts[1], colours.texts[5], colours.texts[6], page(CARDS).texts[5] }
        for _, label in ipairs(others) do
            assert.are.equal(colours.texts[1].width, label.width)
        end
        for position = 3, 5 do
            assert.are.equal(90, colours.dropdowns[position].options.width)
        end
        assert.are.equal(110, page(CARDS).dropdowns[2].options.width)
    end)

    it("describes the saved Style and Animation, changing it live with no rebuild", function()
        settings.style, settings.animation = "mastery", "colourPulse"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        local style, count = page(STYLE), #views
        local described = { style.shownTexts[2], style.shownTexts[4] }
        assert.are.equal(
            "Gains colour with each milestone, ending in a rainbow at 200m.",
            described[1].content
        )
        assert.are.equal("Fades through colours 1, 2 and 3.", described[2].content)
        pick(style.dropdowns[1], "Ombre")
        pick(style.dropdowns[2], "Default")
        assert.are.equal("A smooth blend of two colours.", described[1].content)
        assert.are.equal("Each style moves its own way.", described[2].content)
        assert.are.equal(count, #views)
        assert.are.same(described, { style.shownTexts[2], style.shownTexts[4] })
    end)

    it("describes in the first of 12, 11 and 13 point there is, muted, not the labels", function()
        local style = page(STYLE)
        local small = { font = 11, colour = 0xb8ae9cff }
        small.text = "One solid colour."
        assert.are.same(small, style.texts[2])
        small.text = "Each style moves its own way."
        assert.are.same(small, style.texts[4])
        assert.are.same({ text = "Style", width = 100 }, style.texts[1])
        assert.are.same({}, printed)
    end)

    it("still describes, in PrettyUI's own font, when the client has none of the three", function()
        SettingsPage.Close()
        FakeClient.InstallFonts({})
        package.loaded["src/ui/settings_page"] = nil
        SettingsPage = require("src/ui/settings_page")
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.are.same({ text = "One solid colour.", colour = 0xb8ae9cff }, page(STYLE).texts[2])
        assert.are.same({}, printed)
    end)

    it("describes every style and both animations, so a new choice without one fails", function()
        local style = page(STYLE)
        for _, each in pairs(Styles.BY_ID) do
            pick(style.dropdowns[1], each.name)
            assert.is_string(style.shownTexts[2].content)
        end
        for _, label in ipairs({ "Colour pulse", "Default" }) do
            pick(style.dropdowns[2], label)
            assert.is_string(style.shownTexts[4].content)
        end
    end)

    ---@param colour2 boolean whether colour 2 should be enabled
    ---@param colour3 boolean whether colour 3 should be enabled
    local function assertColoursEnabled(colour2, colour3)
        local colours = page(STYLE)
        local enabled = { true, colour2, colour3 }
        for row = 0, 4 do
            for column = 1, 3 do
                local position = row * 3 + column
                assert.are.equal(not enabled[column], colours.dropdowns[position + 2].disabled)
                assert.are.equal(not enabled[column], colours.pickers[position].disabled)
            end
        end
        for position = 1, 2 do
            assert.is_false(colours.dropdowns[position].disabled)
        end
        assert.are.equal(15, #colours.pickers)
    end

    it("enables colours 2 and 3 live by Style and Animation, Mastery taking both", function()
        assertColoursEnabled(false, false)
        pick(page(STYLE).dropdowns[1], "Ombre")
        assertColoursEnabled(true, false)
        pick(page(STYLE).dropdowns[1], "Mastery")
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[2], "Colour pulse")
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[1], "Original")
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[2], "Default")
        assertColoursEnabled(false, false)
        assert.are.equal(1, #views)
    end)

    it("enables colour 3 for Mastery with Default, and greys it out for Ombre", function()
        pick(page(STYLE).dropdowns[1], "Mastery")
        assert.are.equal("Default", shown(page(STYLE).dropdowns[2]))
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[1], "Ombre")
        assertColoursEnabled(true, false)
        settings.style = "mastery"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assertColoursEnabled(true, true)
    end)

    it("opens with colours 2 and 3 enabled to match Style and Animation", function()
        for _, case in ipairs({
            { style = "solid", animation = "default", colour2 = false, colour3 = false },
            { style = "ombre", animation = "default", colour2 = true, colour3 = false },
            { style = "mastery", animation = "default", colour2 = true, colour3 = true },
            { style = "glow", animation = "colourPulse", colour2 = true, colour3 = true },
            { style = "ombre", animation = "colourPulse", colour2 = true, colour3 = true },
        }) do
            settings.style, settings.animation = case.style, case.animation
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            assertColoursEnabled(case.colour2, case.colour3)
        end
    end)

    it("enables and greys out category colours 2 and 3 by the same rules", function()
        settings.colourBy = "category"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.are.same({ text = "Combat", width = 100 }, page(STYLE).texts[6])
        assertColoursEnabled(false, false)
        pick(page(STYLE).dropdowns[1], "Ombre")
        assertColoursEnabled(true, false)
        pick(page(STYLE).dropdowns[2], "Colour pulse")
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[1], "Original")
        assertColoursEnabled(true, true)
        pick(page(STYLE).dropdowns[2], "Default")
        assertColoursEnabled(false, false)
        pick(page(STYLE).dropdowns[1], "Mastery")
        assertColoursEnabled(true, true)
        settings.style = "ombre"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assertColoursEnabled(true, false)
    end)

    it("swaps the milestone and category rows on Update, on Style, keeping both", function()
        view.tabs.options.onChange(view.tabs, STYLE, nil, page(STYLE))
        pick(page(STYLE).dropdowns[3], "Gold")
        choose(colourBy(), "Skill category")
        assert.are.equal(1, #views)
        SettingsPage.Update()
        assert.are.equal(2, #views)
        assert.is_true(views[1].destroyed)
        assert.are.equal(STYLE, views[2].tabs.options.activeIndex)
        assert.are.equal("category", colourBy().options.selectedValue)
        assert.are.same({ text = "Combat", width = 100 }, page(STYLE).texts[6])
        assert.are.equal(17, #page(STYLE).dropdowns)
        assertColoursEnabled(false, false)
        pick(page(STYLE).dropdowns[3], "Silver")
        SettingsPage.Update()
        assert.are.equal(2, #views)
        choose(colourBy(), "Milestone")
        SettingsPage.Update()
        assert.are.equal(3, #views)
        assert.are.same({ text = "99", width = 100 }, page(STYLE).texts[6])
        assert.are.equal("Gold", shown(page(STYLE).dropdowns[3]))
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.same({ value = 0xa7b0ba }, held.skill_border_category_colour_combat)
        assert.are.same({ value = "milestone" }, held.skill_border_colour_by)
    end)

    it("never builds the page again inside a control's onChange, only on Update", function()
        choose(colourBy(), "Skill category")
        assert.is_false(view.destroyed)
        assert.are.equal(1, #views)
        SettingsPage.Update()
        assert.is_true(view.destroyed)
        SettingsPage.Update()
        assert.are.equal(2, #views)
        choose(colourBy(), "Milestone")
        SettingsPage.Close()
        SettingsPage.Update()
        assert.are.equal(2, #views)
    end)

    it("shows Colour by as Milestone then Skill category on one line, saving the value", function()
        local radio = colourBy()
        assert.are.same({
            { text = "Milestone", value = "milestone" },
            { text = "Skill category", value = "category" },
        }, radio.choices)
        assert.is_true(radio.options.inline)
        assert.are.equal("milestone", radio.options.selectedValue)
        assert.are.same({ text = "Colour by", width = 100 }, page(STYLE).texts[5])
        assert.are.equal(page(STYLE).texts[6].width, page(STYLE).texts[5].width)
        assert.are.same({ text = "Style", width = 100 }, page(STYLE).texts[1])
        assert.are.same({ text = "Animation", width = 100 }, page(STYLE).texts[3])
        choose(radio, "Skill category")
        assert.are.same({ value = "category" }, held.skill_border_colour_by)
        assert.are.equal("category", settings.colourBy)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        SettingsPage.Update()
        assert.are.equal(2, #views)
        assert.are.equal("category", colourBy().options.selectedValue)
    end)

    it("saves nothing and builds nothing again when Colour by is deselected", function()
        local radio = colourBy()
        radio.options.onChange(radio, nil)
        assert.is_nil(held.skill_border_colour_by)
        assert.are.equal("milestone", settings.colourBy)
        assert.spy(BorderLayer.MarkChanged).was_not_called()
        SettingsPage.Update()
        assert.are.equal(1, #views)
    end)

    ---@param tabPage table
    ---@param seen string[] gets every title, text, dropdown entry, checkbox and radio button the page shows
    local function addShownText(tabPage, seen)
        for _, title in ipairs(tabPage.titles) do
            table.insert(seen, title)
        end
        for _, text in ipairs(tabPage.texts) do
            table.insert(seen, type(text) == "table" and text.text or text)
        end
        for _, dropdown in ipairs(tabPage.dropdowns) do
            table.move(labels(dropdown), 1, #dropdown.options.entries, #seen + 1, seen)
        end
        for _, groups in ipairs({ tabPage.checkboxes, tabPage.radios }) do
            for _, group in ipairs(groups) do
                for _, choice in ipairs(group.choices) do
                    table.insert(seen, choice.text)
                end
            end
        end
    end

    it("shows no cycle wording and no Cycle colours group anywhere", function()
        settings.animation = "colourPulse"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        local seen = {}
        for index, tabPage in ipairs(views[#views].tabs.pages) do
            table.insert(seen, views[#views].tabs.entries[index].text)
            addShownText(tabPage, seen)
        end
        assert.is_true(#seen > 100)
        for _, text in ipairs(seen) do
            assert.is_nil(text:lower():find("cycle", 1, true), text)
        end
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
        for _, host in ipairs({ page(BORDERS), page(STYLE) }) do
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
