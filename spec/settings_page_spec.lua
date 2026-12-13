local BorderLayer = require("src/ui/border_layer")
local FakeClient = require("spec/support/fake_client")
local Find = require("spec/support/settings_page_find")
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

    ---@param label string
    ---@return table page the tab with that label, in the newest view
    local function tab(label)
        return Find.Tab(views[#views], label)
    end

    ---@param label string the tab's label
    ---@param heading string|nil
    ---@return table found what Find.Under finds under the heading on that tab
    local function under(label, heading)
        return Find.Under(tab(label), heading)
    end

    ---@param row string the Style tab row, Style or Animation
    ---@param label string the entry to pick
    local function pickIn(row, label)
        pick(under("Style", row).dropdowns[1], label)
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
        return under("Style", "Colour by").radio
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
            assert.is_true(under("Borders", "Show borders at").checkboxes.choices[5].selected)
            assert.are.equal("Silver", shown(under("Style", "99").dropdowns[1]))
            assert.are.equal(0xa7b0baff, under("Style", "99").pickers[1].value)
            assert.are.equal("Custom", shown(under("Style", "120").dropdowns[1]))
            assert.are.equal(0x123abcff, under("Style", "120").pickers[1].value)
            assert.are.equal("0 pixels, on the edge", shown(under("Borders", "Inset").dropdowns[1]))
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
        { 4, 0, 1, 0, {}, 0 },
        { 17, 15, 1, 0, {}, 1 },
        { 12, 10, 0, 0, {}, 0 },
    }

    it("builds one row of tabs at the top, with no intro line and no tabs inside tabs", function()
        assert.are.same({}, view.texts)
        assert.are.same({}, view.titles)
        for index, options in ipairs(SettingsOptions.TABS) do
            assert.are.same({ text = options.label }, view.tabs.entries[index])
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
            expected[BORDERS] = { 4, 0, 0, 0, {}, 0 }
            assert.are.same(expected, builtCounts())
        end
    )

    it(
        "shows the milestone switches as checkboxes on one row, each saving its own milestone",
        function()
            local switches = under("Borders", "Show borders at").checkboxes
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

    it("orders Borders as Show borders at, Border size, then Icons with its line", function()
        local borders = tab("Borders")
        assert.are.same({ "Show borders at", "Border size", "Icons" }, borders.titles)
        assert.are.same({
            "Thickness",
            "Inset",
            "Max level",
            "200m XP",
            "Max level is 120, or 150 for Invention. 200m XP replaces it.",
        }, firstTexts(borders, #borders.texts))
        assert.are.equal(1, #borders.checkboxes)
        for row, choice in pairs({
            Thickness = { label = "3 pixels", key = "skill_border_border_thickness" },
            Inset = { label = "2 pixels in", key = "skill_border_border_inset" },
        }) do
            pick(under("Borders", row).dropdowns[1], choice.label)
            assert.is_not_nil(held[choice.key])
        end
    end)

    it("lists every icon shape and None under Icons, saving both choices by key", function()
        for _, row in ipairs({ "Max level", "200m XP" }) do
            local dropdown = under("Borders", row).dropdowns[1]
            assert.are.same({
                "Dragon",
                "Flame",
                "Gem",
                "None",
                "Skull",
                "Sparkle",
                "Star",
                "Sword",
                "Triskelion",
            }, labels(dropdown))
            assert.are.equal("None", shown(dropdown))
        end
        pick(under("Borders", "Max level").dropdowns[1], "Sparkle")
        pick(under("Borders", "200m XP").dropdowns[1], "Dragon")
        assert.are.same({ value = "sparkle" }, held.skill_border_max_level_icon)
        assert.are.same({ value = "dragon" }, held.skill_border_max_xp_icon)
        assert.are.same({ "sparkle", "dragon" }, { settings.maxLevelIcon, settings.maxXpIcon })
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("enables colour 2 on the Style tab live when Style changes there to Ombre", function()
        local row99 = under("Style", "99")
        local colour2, colour3 = row99.dropdowns[2], row99.dropdowns[3]
        assert.is_true(colour2.disabled)
        pickIn("Style", "Ombre")
        assert.is_false(colour2.disabled)
        assert.is_false(row99.pickers[2].disabled)
        assert.is_true(colour3.disabled)
        assert.are.equal(1, #views)
    end)

    it("orders Style as Style, Animation, Animate at, then Colours, with no line", function()
        local style = tab("Style")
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
        local animation = under("Style", "Animation").dropdowns[1]
        assert.are.same({
            "Breathe",
            "Charge",
            "Chasing lights",
            "Colour pulse",
            "Comet",
            "Default",
            "Rainbow",
            "Shimmer",
            "Twin comets",
            "Twinkle",
        }, labels(animation))
        assert.are.equal("Default", shown(animation))
        assert.are.equal(1, #style.radios)
        for row, choice in pairs({
            Style = { label = "Ombre", key = "skill_border_style" },
            Animation = { label = "Colour pulse", key = "skill_border_animation" },
        }) do
            pickIn(row, choice.label)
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
            ["99"] = {
                "skill_border_milestone_colour_99",
                "skill_border_milestone_colour_2_99",
                "skill_border_milestone_colour_3_99",
            },
            ["200m XP"] = { [3] = "skill_border_milestone_colour_3_200m" },
        }
        local categoryKeys = {
            Combat = {
                "skill_border_category_colour_combat",
                "skill_border_category_colour_2_combat",
                "skill_border_category_colour_3_combat",
            },
            Elite = { [3] = "skill_border_category_colour_3_elite" },
        }
        for _, case in ipairs({
            { style = "mastery", colourBy = "milestone", keys = milestoneKeys, label = "99" },
            { style = "ombre", colourBy = "milestone", keys = milestoneKeys, label = "99" },
            { style = "mastery", colourBy = "category", keys = categoryKeys, label = "Combat" },
            { style = "solid", colourBy = "category", keys = categoryKeys, label = "Combat" },
        }) do
            settings.style, settings.colourBy = case.style, case.colourBy
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            assert.are.same({ "Animate at", "Colours" }, tab("Style").titles)
            assert.are.same({ text = case.label, width = 100 }, under("Style", case.label).label)
            assert.are.same(BUILT, builtCounts())
            for row, keys in pairs(case.keys) do
                for column, key in pairs(keys) do
                    pick(under("Style", row).dropdowns[column], "Gold")
                    assert.are.same({ value = 0xd4a93c }, held[key])
                end
            end
        end
    end)

    it("starts on Borders, and opens again on the tab last shown", function()
        assert.are.equal(BORDERS, view.tabs.options.activeIndex)
        view.tabs.options.onChange(view.tabs, CARDS, nil, tab("Cards"))
        SettingsPage.Close()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.are.equal(CARDS, views[2].tabs.options.activeIndex)
    end)

    it(
        "saves a named colour under its key, and shows it in the swatch without the picker saving",
        function()
            pick(under("Style", "99").dropdowns[1], "Gold")
            assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
            assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
            assert.are.equal(0xd4a93cff, under("Style", "99").pickers[1].value)
            assert.spy(BorderLayer.MarkChanged).was_called(1)
        end
    )

    it(
        "opens the picker for Custom, saving nothing, and a close without accepting changes nothing",
        function()
            local row99 = under("Style", "99")
            local dropdown = row99.dropdowns[1]
            dropdown.options.onChange(dropdown, 1, "Blue", ui.SelectionChangeEvent.DESELECTED)
            pick(dropdown, "Custom")
            assert.are.equal(1, row99.pickers[1].opened)
            assert.are.equal("Silver", shown(dropdown))
            assert.are.equal(0xa7b0baff, row99.pickers[1].value)
            assert.are.equal(0xa7b0ba, settings.milestoneColours["99"])
            assert.are.same({ skill_border_milestone_colour_120 = { value = 0x123abc } }, held)
            assert.spy(BorderLayer.MarkChanged).was_not_called()
        end
    )

    it("saves an accepted colour once, and shows the matching name or Custom", function()
        local row99, row110 = under("Style", "99"), under("Style", "110")
        accept(row99.pickers[1], 0xd4a93cff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.equal("Gold", shown(row99.dropdowns[1]))
        assert.spy(BorderLayer.MarkChanged).was_called(1)
        accept(row110.pickers[1], 0xabcdef80)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_110)
        assert.are.equal(0xabcdef, settings.milestoneColours["110"])
        assert.are.equal("Custom", shown(row110.dropdowns[1]))
        assert.spy(BorderLayer.MarkChanged).was_called(2)
    end)

    it("saves the inset picked", function()
        pick(under("Borders", "Inset").dropdowns[1], "2 pixels in")
        assert.are.same({ value = 2 }, held.skill_border_border_inset)
        assert.are.equal(2, settings.borderInset)
    end)

    it("lists every style by name in the Style dropdown, and saves the style picked", function()
        Styles.BY_ID.added = { name = "Added style", milestones = Styles.BY_ID.solid.milestones }
        package.loaded["src/data/settings_options"] = nil
        package.loaded["src/ui/settings_page"] = nil
        require("src/ui/settings_page").Open({ width = 400, height = 300 }, settings)
        local dropdown = under("Style", "Style").dropdowns[1]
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
        pick(under("Borders", "Thickness").dropdowns[1], "3 pixels")
        assert.are.same({ value = 3 }, held.skill_border_border_thickness)
        assert.are.equal(3, settings.borderThickness)
        assert.spy(BorderLayer.MarkChanged).was_called(1)
    end)

    it("saves a category colour under its own key, and offers Mastery", function()
        settings.colourBy = "category"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        pick(under("Style", "Combat").dropdowns[1], "Gold")
        accept(under("Style", "Elite").pickers[1], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_category_colour_combat)
        assert.are.same({ value = 0xabcdef }, held.skill_border_category_colour_elite)
        assert.are.equal(0xd4a93c, settings.categoryColours.combat)
        assert.are.equal(0xabcdef, settings.categoryColours.elite)
        assert.is_nil(held.skill_border_milestone_colour_99)
        assert.spy(BorderLayer.MarkChanged).was_called(2)
        pickIn("Style", "Mastery")
        assert.are.same({ value = "mastery" }, held.skill_border_style)
    end)

    it("saves the animation picked, and each milestone ticked in Animate at", function()
        pickIn("Animation", "Colour pulse")
        assert.are.same({ value = "colourPulse" }, held.skill_border_animation)
        assert.are.equal("colourPulse", settings.animation)
        local animateAt = under("Style", "Animate at").checkboxes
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
        local row99, row200m = under("Style", "99"), under("Style", "200m XP")
        pickIn("Style", "Ombre")
        pick(row99.dropdowns[1], "Gold")
        accept(row200m.pickers[2], 0xabcdefff)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_milestone_colour_99)
        assert.are.same({ value = 0xabcdef }, held.skill_border_milestone_colour_2_200m)
        assert.are.equal(0xd4a93c, settings.milestoneColours["99"])
        assert.are.equal(0xabcdef, settings.milestoneColours2["200m"])
        assert.are.equal(0xd4a93cff, row99.pickers[1].value)
        assert.are.equal("Custom", shown(row200m.dropdowns[2]))
        assert.is_nil(held.skill_border_milestone_colour_2_99)
        assert.is_nil(held.skill_border_milestone_colour_200m)
        assert.is_nil(held.skill_border_milestone_colour_3_99)
        assert.is_nil(held.skill_border_milestone_colour_3_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(3)
    end)

    it("saves Colour pulse, and a 99 colour 2 and a 200m colour 3 under their own keys", function()
        local animation = under("Style", "Animation").dropdowns[1]
        assert.are.equal("Default", shown(animation))
        pick(animation, "Colour pulse")
        pick(under("Style", "99").dropdowns[2], "Gold")
        accept(under("Style", "200m XP").pickers[3], 0xabcdefff)
        assert.are.equal("Colour pulse", shown(animation))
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

    it("labels 150 as 150, with no Invention", function()
        assert.are.equal("150", under("Borders", "Show borders at").checkboxes.choices[4].text)
        assert.are.same({ text = "150", width = 100 }, under("Style", "150").label)
        assert.are.equal("150", under("Style", "Animate at").checkboxes.choices[4].text)
        assert.are.same({ text = "150", width = 100 }, under("Cards", "150").label)
    end)

    it("fits three colours a milestone on one line with narrower dropdowns", function()
        local row99 = under("Style", "99")
        assert.are.same({ text = "99", width = 100 }, row99.label)
        for _, label in ipairs({
            under("Borders", "Thickness").label,
            under("Style", "Colour by").label,
            row99.label,
            under("Cards", "150").label,
        }) do
            assert.are.equal(under("Style", "Style").label.width, label.width)
        end
        for column = 1, 3 do
            assert.are.equal(90, row99.dropdowns[column].options.width)
        end
        assert.are.equal(110, under("Cards", "99").dropdowns[2].options.width)
    end)

    it("describes the saved Style and Animation, changing it live with no rebuild", function()
        settings.style, settings.animation = "mastery", "colourPulse"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        local count = #views
        local described = {
            under("Style", "Style").description.object,
            under("Style", "Animation").description.object,
        }
        assert.are.equal(
            "Gains colour with each milestone, ending in a rainbow at 200m.",
            described[1].content
        )
        assert.are.equal("Fades through colours 1, 2 and 3.", described[2].content)
        pickIn("Style", "Ombre")
        pickIn("Animation", "Default")
        assert.are.equal("A smooth blend of two colours.", described[1].content)
        assert.are.equal("Each style moves its own way.", described[2].content)
        assert.are.equal(count, #views)
        assert.are.equal(described[1], under("Style", "Style").description.object)
        assert.are.equal(described[2], under("Style", "Animation").description.object)
    end)

    it("describes in the first of 12, 11 and 13 point there is, muted, not the labels", function()
        local small = { font = 11, colour = 0xb8ae9cff }
        small.text = "One solid colour."
        assert.are.same(small, under("Style", "Style").description.options)
        small.text = "Each style moves its own way."
        assert.are.same(small, under("Style", "Animation").description.options)
        assert.are.same({ text = "Style", width = 100 }, under("Style", "Style").label)
        assert.are.same({}, printed)
    end)

    it("still describes, in PrettyUI's own font, when the client has none of the three", function()
        SettingsPage.Close()
        FakeClient.InstallFonts({})
        package.loaded["src/ui/settings_page"] = nil
        SettingsPage = require("src/ui/settings_page")
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.are.same(
            { text = "One solid colour.", colour = 0xb8ae9cff },
            under("Style", "Style").description.options
        )
        assert.are.same({}, printed)
    end)

    it("describes every style and animation, so a new choice without one fails", function()
        for _, each in pairs(Styles.BY_ID) do
            pickIn("Style", each.name)
            assert.is_string(under("Style", "Style").description.object.content)
        end
        for _, label in ipairs({ "Colour pulse", "Default" }) do
            pickIn("Animation", label)
            assert.is_string(under("Style", "Animation").description.object.content)
        end
        for label, description in pairs({
            Comet = "A bright light with a soft tail runs round the border in colour 2.",
            ["Chasing lights"] = "Little lights chase each other round the border in colour 2.",
            ["Twin comets"] = "Two lights run round the border together in colour 2.",
            Rainbow = "The whole border fades through the colours of the rainbow.",
            Charge = "The border draws itself round in colour 1, holds, then fades and starts again.",
            Breathe = "A glow in colour 1 grows and shrinks inside the border.",
            Twinkle = "Little white glints sparkle along the border at random.",
            Shimmer = "A bright sheen sweeps across the border every few seconds.",
        }) do
            pickIn("Animation", label)
            assert.are.equal(description, under("Style", "Animation").description.object.content)
        end
    end)

    local MILESTONE_ROWS = { "99", "110", "120", "150", "200m XP" }
    local CATEGORY_ROWS = { "Combat", "Gathering", "Artisan", "Support", "Elite" }

    ---@param colour2 boolean whether colour 2 should be enabled
    ---@param colour3 boolean whether colour 3 should be enabled
    local function assertColoursEnabled(colour2, colour3)
        local enabled = { true, colour2, colour3 }
        for _, label in ipairs(settings.colourBy == "category" and CATEGORY_ROWS or MILESTONE_ROWS) do
            local row = under("Style", label)
            for column = 1, 3 do
                assert.are.equal(not enabled[column], row.dropdowns[column].disabled)
                assert.are.equal(not enabled[column], row.pickers[column].disabled)
            end
        end
        for _, label in ipairs({ "Style", "Animation" }) do
            assert.is_false(under("Style", label).dropdowns[1].disabled)
        end
        assert.are.equal(15, #tab("Style").pickers)
    end

    it("enables colours 2 and 3 live by Style and Animation, Mastery taking both", function()
        assertColoursEnabled(false, false)
        pickIn("Style", "Ombre")
        assertColoursEnabled(true, false)
        pickIn("Style", "Mastery")
        assertColoursEnabled(true, true)
        pickIn("Animation", "Colour pulse")
        assertColoursEnabled(true, true)
        pickIn("Style", "Original")
        assertColoursEnabled(true, true)
        pickIn("Animation", "Default")
        assertColoursEnabled(false, false)
        assert.are.equal(1, #views)
    end)

    it("enables colour 2 alone live for each running light, and saves the light", function()
        local lights = { Comet = "comet", ["Chasing lights"] = "chase", ["Twin comets"] = "twin" }
        for label, value in pairs(lights) do
            pickIn("Animation", label)
            assertColoursEnabled(true, false)
            assert.are.same({ value = value }, held.skill_border_animation)
            assert.are.equal(value, settings.animation)
            pickIn("Animation", "Default")
            assertColoursEnabled(false, false)
        end
        assert.are.equal(1, #views)
    end)

    it("greys out colours 2 and 3 for Rainbow, Charge, Breathe, Twinkle and Shimmer", function()
        for label, value in pairs({
            Rainbow = "rainbow",
            Charge = "charge",
            Breathe = "breathe",
            Twinkle = "twinkle",
            Shimmer = "shimmer",
        }) do
            pickIn("Animation", label)
            assertColoursEnabled(false, false)
            assert.are.same({ value = value }, held.skill_border_animation)
            assert.are.equal(value, settings.animation)
        end
    end)

    it("enables colour 3 for Mastery with Default, and greys it out for Ombre", function()
        pickIn("Style", "Mastery")
        assert.are.equal("Default", shown(under("Style", "Animation").dropdowns[1]))
        assertColoursEnabled(true, true)
        pickIn("Style", "Ombre")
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
        assert.are.same({ text = "Combat", width = 100 }, under("Style", "Combat").label)
        assertColoursEnabled(false, false)
        pickIn("Style", "Ombre")
        assertColoursEnabled(true, false)
        pickIn("Animation", "Colour pulse")
        assertColoursEnabled(true, true)
        pickIn("Style", "Original")
        assertColoursEnabled(true, true)
        pickIn("Animation", "Default")
        assertColoursEnabled(false, false)
        pickIn("Style", "Mastery")
        assertColoursEnabled(true, true)
        settings.style = "ombre"
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assertColoursEnabled(true, false)
    end)

    it("swaps the milestone and category rows on Update, on Style, keeping both", function()
        view.tabs.options.onChange(view.tabs, STYLE, nil, tab("Style"))
        pick(under("Style", "99").dropdowns[1], "Gold")
        choose(colourBy(), "Skill category")
        assert.are.equal(1, #views)
        SettingsPage.Update()
        assert.are.equal(2, #views)
        assert.is_true(views[1].destroyed)
        assert.are.equal(STYLE, views[2].tabs.options.activeIndex)
        assert.are.equal("category", colourBy().options.selectedValue)
        assert.are.same({ text = "Combat", width = 100 }, under("Style", "Combat").label)
        assert.are.equal(17, #tab("Style").dropdowns)
        assertColoursEnabled(false, false)
        pick(under("Style", "Combat").dropdowns[1], "Silver")
        SettingsPage.Update()
        assert.are.equal(2, #views)
        choose(colourBy(), "Milestone")
        SettingsPage.Update()
        assert.are.equal(3, #views)
        assert.are.same({ text = "99", width = 100 }, under("Style", "99").label)
        assert.are.equal("Gold", shown(under("Style", "99").dropdowns[1]))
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
        assert.are.same({ text = "Colour by", width = 100 }, under("Style", "Colour by").label)
        assert.are.equal(under("Style", "99").label.width, under("Style", "Colour by").label.width)
        assert.are.same({ text = "Style", width = 100 }, under("Style", "Style").label)
        assert.are.same({ text = "Animation", width = 100 }, under("Style", "Animation").label)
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

    it("lays out Cards as Card style and animation, the boosted line, then the colours", function()
        local cards = tab("Cards")
        local cardStyle = under("Cards", "Card style")
        assert.are.same({}, cards.titles)
        assert.are.same({
            "Card style",
            "The game's own card.",
            "Card animation",
            "The card stays still.",
            "A boosted or drained skill always shows the game's own card.",
            "99",
            "110",
            "120",
            "150",
            "200m XP",
        }, firstTexts(cards, #cards.texts))
        assert.are.same({ "Edge", "Off", "Ombre", "Solid" }, labels(cardStyle.dropdowns[1]))
        assert.are.equal("Off", shown(cardStyle.dropdowns[1]))
        assert.are.equal(under("Style", "Style").label.width, cardStyle.label.width)
        for _, label in ipairs(MILESTONE_ROWS) do
            local row = under("Cards", label)
            assert.are.equal(under("Style", "Style").label.width, row.label.width)
            assert.are.equal(2, #row.pickers)
        end
        assert.are.equal(10, #cards.pickers)
    end)

    it("saves the card style and both card colours under their own keys", function()
        pick(under("Cards", "Card style").dropdowns[1], "Ombre")
        pick(under("Cards", "99").dropdowns[1], "Gold")
        pick(under("Cards", "200m XP").dropdowns[2], "Gold")
        assert.are.same({ value = "ombre" }, held.skill_border_card_style)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_card_colour_99)
        assert.are.same({ value = 0xd4a93c }, held.skill_border_card_colour_2_200m)
        assert.spy(BorderLayer.MarkChanged).was_called(3)
    end)

    it("offers Card animation on every Card style, never greyed out, saving each choice", function()
        local choices = under("Cards", "Card animation").dropdowns[1]
        assert.are.same({ "None", "Shimmer", "Twinkle" }, labels(choices))
        assert.are.equal("None", shown(choices))
        for _, style in ipairs({ "Off", "Solid", "Ombre", "Edge" }) do
            pick(under("Cards", "Card style").dropdowns[1], style)
            for label, case in pairs({
                None = { "none", "The card stays still." },
                Twinkle = { "twinkle", "Little white glints sparkle across the card." },
                Shimmer = { "shimmer", "A bright sheen sweeps across the card every few seconds." },
            }) do
                local row = under("Cards", "Card animation")
                assert.are_not.equal(true, row.dropdowns[1].disabled)
                pick(row.dropdowns[1], label)
                assert.are.same({ value = case[1] }, held.skill_border_card_animation)
                assert.are.equal(case[1], settings.cardAnimation)
                local description = under("Cards", "Card animation").description
                assert.are.equal(case[2], description.object.content)
            end
        end
    end)

    ---@param colour1 boolean whether card colour 1 should be enabled
    ---@param colour2 boolean whether card colour 2 should be enabled
    local function assertCardColoursEnabled(colour1, colour2)
        local enabled = { colour1, colour2 }
        for _, label in ipairs(settings.colourBy == "category" and CATEGORY_ROWS or MILESTONE_ROWS) do
            local row = under("Cards", label)
            for column = 1, 2 do
                assert.are.equal(not enabled[column], row.dropdowns[column].disabled)
                assert.are.equal(not enabled[column], row.pickers[column].disabled)
            end
        end
    end

    it("enables card colour 1 unless Off and colour 2 only for Ombre, live", function()
        for _, rows in ipairs({ "milestone", "category" }) do
            settings.colourBy = rows
            SettingsPage.Open({ width = 400, height = 300 }, settings)
            local opened = #views
            for _, case in ipairs({
                { "Off", false, false, "The game's own card." },
                { "Solid", true, false, "One flat colour." },
                { "Ombre", true, true, "A smooth blend of two colours." },
                { "Edge", true, false, "The game's card, glowing in from its edges." },
            }) do
                pick(under("Cards", "Card style").dropdowns[1], case[1])
                assertCardColoursEnabled(case[2], case[3])
                assert.are.equal(case[4], under("Cards", "Card style").description.object.content)
            end
            assert.are.equal(opened, #views)
        end
        assert.are.same({ text = "Combat", width = 100 }, under("Cards", "Combat").label)
        pick(under("Cards", "Combat").dropdowns[2], "Gold")
        assert.are.same({ value = 0xd4a93c }, held.skill_border_category_card_colour_2_combat)
    end)

    it("destroys the old page when opened again, and the page on close", function()
        SettingsPage.Open({ width = 400, height = 300 }, settings)
        assert.is_true(views[1].destroyed)
        SettingsPage.Close()
        assert.is_true(views[2].destroyed)
    end)
end)
