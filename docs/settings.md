# Skill Border settings

Every setting on the settings page, with its default, and how milestones decide what each skill shows.

## Settings

The settings page has three tabs: Borders, Style and Cards.

### Borders

| Setting | What it does | Default |
| --- | --- | --- |
| Show borders at | Tick each milestone that gets a border: 99, 110, 120, 150 and 200m XP. | All ticked |
| Thickness | How thick the border is: 1 pixel, 2 pixels or 3 pixels. | 1 pixel |
| Inset | How far in from the tile's edge it sits: 0 pixels, on the edge, 1 pixel in or 2 pixels in. | 0 pixels, on the edge |
| Max level | The gold icon shown at max level. | None |
| 200m XP | The ice blue icon shown at 200m XP. | None |

Thickness and Inset sit under Border size. Max level and 200m XP sit under Icons, and both offer None, Dragon, Gem, Star, Skull, Sparkle, Sword, Flame and Triskelion. Under them the page reminds you: "Max level is 120, or 150 for Invention. 200m XP replaces it."

### Style

| Setting | What it does | Default |
| --- | --- | --- |
| Style | The border's look. | Original |
| Animation | How the border moves. | Default |
| Animate at | Tick each milestone that animates. The rest stay still. | Only 200m XP ticked |
| Colour by | Whether colours are set by Milestone or by Skill category. | Milestone |

The styles:

| Style | Description |
| --- | --- |
| Original | One solid colour. |
| Glow | A glow that gets stronger with each milestone. |
| Ombre | A smooth blend of two colours. |
| Mastery | Gains colour with each milestone, ending in a rainbow at 200m. |

The animations:

| Animation | Description |
| --- | --- |
| Default | Each style moves its own way. |
| Colour pulse | Fades through colours 1, 2 and 3. |
| Comet | A bright light with a soft tail runs round the border in colour 2. |
| Chasing lights | Little lights chase each other round the border in colour 2. |
| Twin comets | Two lights run round the border together in colour 2. |
| Rainbow | The whole border fades through the colours of the rainbow. |
| Charge | The border draws itself round in colour 1, holds, then fades and starts again. |
| Breathe | A glow in colour 1 grows and shrinks inside the border. |
| Twinkle | Little white glints sparkle along the border at random. |
| Shimmer | A bright sheen sweeps across the border every few seconds. |

With Default, Original stays still, Glow pulses, and the blends in Ombre and Mastery flow.

**Colours.** Each milestone, or each skill category, has up to three colours. Pick one of the named colours (Silver, Copper, Gold, Violet, Blue, White, Red, Green, Pink, Teal or Purple), or Custom to open the colour picker.

- Colour 1 can always be set.
- Colour 2 is used by Ombre, Mastery, Colour pulse, Comet, Chasing lights and Twin comets.
- Colour 3 is used by Mastery and Colour pulse.
- A colour nothing you've picked uses is greyed out.

With Skill category, the rows are Combat, Gathering, Artisan, Support and Elite. Invention is the only Elite skill. Colour by picks the card colours on the Cards tab too.

Default colours by Milestone:

| Milestone | Colour 1 | Colour 2 | Colour 3 |
| --- | --- | --- | --- |
| 99 | Silver | #D3D8DD | #646A70 |
| 110 | Copper | #E1BD9F | #744926 |
| 120 | Gold | #EAD49E | #7F6524 |
| 150 | Violet | #CDB5EB | #5D4080 |
| 200m XP | Blue | #9EC6F0 | #245586 |

Default colours by Skill category:

| Category | Colour 1 | Colour 2 | Colour 3 |
| --- | --- | --- | --- |
| Combat | Red | #F0A4A4 | #862B2B |
| Gathering | Green | #AEE1AE | #377437 |
| Artisan | Gold | #EAD49E | #7F6524 |
| Support | Blue | #9EC6F0 | #245586 |
| Elite | Violet | #CDB5EB | #5D4080 |

### Cards

| Setting | What it does | Default |
| --- | --- | --- |
| Card style | What fills the card behind each skill. | Off |
| Card animation | What moves on the card. | None |

The card styles:

| Card style | Description |
| --- | --- |
| Off | The game's own card. |
| Solid | One flat colour. |
| Ombre | A smooth blend of two colours. |
| Edge | The game's card, glowing in from its edges. |

The card animations:

| Card animation | Description |
| --- | --- |
| None | The card stays still. |
| Twinkle | Little white glints sparkle across the card. |
| Shimmer | A bright sheen sweeps across the card every few seconds. |

Card animation works with every card style, Off included, and only at the milestones ticked in Animate at.

**Card colours.** Each milestone, or each skill category, has two card colours, following Colour by on the Style tab. Card colour 1 is used by Solid, Ombre and Edge. Card colour 2 is used by Ombre only. Under the card settings the page reminds you: "A boosted or drained skill always shows the game's own card."

Default card colours by Milestone:

| Milestone | Card colour 1 | Card colour 2 |
| --- | --- | --- |
| 99 | #3B4148 | #6B737C |
| 110 | #4A2B14 | #8A5228 |
| 120 | #4D3D12 | #8F7122 |
| 150 | #36234F | #6B4AA0 |
| 200m XP | #13345A | #2A65A8 |

Default card colours by Skill category:

| Category | Card colour 1 | Card colour 2 |
| --- | --- | --- |
| Combat | #511A1A | #943030 |
| Gathering | #214621 | #3D803D |
| Artisan | #4D3D12 | #8F7122 |
| Support | #13345A | #2A65A8 |
| Elite | #36234F | #6B4AA0 |

## How milestones work

A skill reaches a milestone at this much XP:

| Milestone | Standard skills | Invention |
| --- | --- | --- |
| 99 | 13,034,431 | 36,073,511 |
| 110 | 38,737,661 | 56,412,678 |
| 120 | 104,273,167 | 80,618,654 |
| 150 | None | 194,927,409 |
| 200m XP | 200,000,000 | 200,000,000 |

- A skill shows its highest ticked milestone at or below the one it reached. Untick 110, and a skill at 110 shows its 99 border while a skill at 120 still shows 120.
- Invention has 150 and standard skills don't.
- The border's look, colours, card and icon all follow the milestone the skill shows. A skill with no border gets no card or icon either.
- Icons follow the old game rules. The gold Max level icon shows at max level, which is 120, or 150 for Invention. The ice blue 200m XP icon shows at 200m XP and replaces it.
- An icon set to None shows nothing at that milestone. With 200m XP set to None, a skill at 200m XP shows no icon at all, not the gold one.
