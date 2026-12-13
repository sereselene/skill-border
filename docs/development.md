# Developing Skill Border

How the code is laid out, how to check it, and every setting it saves. For what players see, read the [README](../README.md).

## Folder layout

```
plugins/skill-border/
  plugin.json        name, version and the PrettyUI dependency
  main.lua           starts the plugin and stops it on unload
  src/
    app.lua          wires the settings, the Skills tab and the settings page together
    data/            plain data: milestones, skills, styles, cards, icons, settings and their page
    core/            logic with no drawing: saved settings, milestones, paint, colours, choices
    ui/              everything drawn: the Skills tab borders, cards, icons and the settings page
spec/                busted specs, one per module or area
spec/support/        the fake client the specs run against, and helpers for finding settings controls
```

### The layer rule

The folders are layers, lowest first: data, core, ui, then app. A module may require its own layer or one below it, never one above. spec/layers_spec.lua checks every module, so a new module must be added to its list.

The same spec also checks there are no comments outside each module's header and its LuaLS annotations.

## Checks

Run every check from the repo root. CI runs StyLua, Luacheck and the Lua config check on each pull request.

| Check | Command |
| --- | --- |
| Specs | `busted` |
| Formatting | `npm run format:check` |
| Lint | `luacheck .` |
| Types | `lua-language-server --check=. --configpath=.luarc.json --checklevel=Hint` |
| Lua configs | `npm run lua-config -- --check` |

- busted reads .busted, which runs every `_spec` file in spec/ with plugins/skill-border on the module path.
- StyLua is pinned in package.json, and `npm run format` fixes what the check finds.
- Luacheck reads .luacheckrc. Keep each function's cyclomatic complexity at 10 or under.
- The language server reads .luarc.json and should report nothing for the plugin.
- `npm install` sets up the lefthook hooks, which run StyLua and Luacheck on staged Lua files and check each commit message.

## Saved settings

Each setting is saved under its own key, starting `skill_border_`. Each key holds a record with one field, `value`. A missing or invalid value loads as the default, so a bad value never breaks the rest.

The kinds:

- **choice**: one of the listed ids.
- **whole**: a whole number in the given range.
- **colour**: a whole number from 0x000000 to 0xFFFFFF, as 0xRRGGBB.
- **switch**: saved as 1 for on and 0 for off. true and false load too.

Settings with one value per milestone or per category have a key per entry. `<milestone>` is one of 99, 110, 120, 150 or 200m, and `<category>` is one of combat, gathering, artisan, support or elite. For example, colour 1 at 120 is saved under `skill_border_milestone_colour_120`.

### One value

| Key | Kind | Default |
| --- | --- | --- |
| `skill_border_border_thickness` | whole, 1 to 3 | 1 |
| `skill_border_border_inset` | whole, 0 to 2 | 0 |
| `skill_border_max_level_icon` | choice: none, dragon, gem, star, skull, sparkle, sword, flame, triskelion | none |
| `skill_border_max_xp_icon` | choice: none, dragon, gem, star, skull, sparkle, sword, flame, triskelion | none |
| `skill_border_style` | choice: solid, glow, ombre, mastery | solid |
| `skill_border_animation` | choice: default, colourPulse, comet, chase, twin, rainbow, charge, breathe, twinkle, shimmer | default |
| `skill_border_colour_by` | choice: milestone, category | milestone |
| `skill_border_card_style` | choice: off, solid, ombre, edge | off |
| `skill_border_card_animation` | choice: none, twinkle, shimmer | none |

### Per milestone

| Key | Kind | 99 | 110 | 120 | 150 | 200m |
| --- | --- | --- | --- | --- | --- | --- |
| `skill_border_milestone_shown_<milestone>` | switch | 1 | 1 | 1 | 1 | 1 |
| `skill_border_milestone_animated_<milestone>` | switch | 0 | 0 | 0 | 0 | 1 |
| `skill_border_milestone_colour_<milestone>` | colour | 0xA7B0BA | 0xC27A3F | 0xD4A93C | 0x9B6BD6 | 0x3C8DE0 |
| `skill_border_milestone_colour_2_<milestone>` | colour | 0xD3D8DD | 0xE1BD9F | 0xEAD49E | 0xCDB5EB | 0x9EC6F0 |
| `skill_border_milestone_colour_3_<milestone>` | colour | 0x646A70 | 0x744926 | 0x7F6524 | 0x5D4080 | 0x245586 |
| `skill_border_card_colour_<milestone>` | colour | 0x3B4148 | 0x4A2B14 | 0x4D3D12 | 0x36234F | 0x13345A |
| `skill_border_card_colour_2_<milestone>` | colour | 0x6B737C | 0x8A5228 | 0x8F7122 | 0x6B4AA0 | 0x2A65A8 |

### Per category

| Key | Kind | combat | gathering | artisan | support | elite |
| --- | --- | --- | --- | --- | --- | --- |
| `skill_border_category_colour_<category>` | colour | 0xE04848 | 0x5CC25C | 0xD4A93C | 0x3C8DE0 | 0x9B6BD6 |
| `skill_border_category_colour_2_<category>` | colour | 0xF0A4A4 | 0xAEE1AE | 0xEAD49E | 0x9EC6F0 | 0xCDB5EB |
| `skill_border_category_colour_3_<category>` | colour | 0x862B2B | 0x377437 | 0x7F6524 | 0x245586 | 0x5D4080 |
| `skill_border_category_card_colour_<category>` | colour | 0x511A1A | 0x214621 | 0x4D3D12 | 0x13345A | 0x36234F |
| `skill_border_category_card_colour_2_<category>` | colour | 0x943030 | 0x3D803D | 0x8F7122 | 0x2A65A8 | 0x6B4AA0 |

The defaults live in src/data/setting_definitions.lua, and the choices in src/data/styles.lua, src/data/card_styles.lua and src/data/level_icons.lua. Keep every key as it is, or players lose what they saved.
