# Art and audio guide

Current visual and audio direction for Bell & Brine. Items marked **(proposal)** are not decided yet. Per-class art direction is in [art/class-visuals.md](art/class-visuals.md).

## 1. Project status

- The repository holds a Godot 4.8 project with typed GDScript, GUT tests and CI (see [architecture.md](architecture.md) and [data-formats.md](data-formats.md)). UI art (logo, title screen, theme, HUD textures, icons) and the UI fonts are in place (section 13). Placeholder sprites, telegraphs, tiles, VFX and SFX for the first playable slice are in place (section 14), and so are placeholder sprites for all ten classes, Move effects, guard effects and drawback markers (section 15). The game-feel layer and the Night 1 monsters and boss are in place (section 16), wired to their intents and phases with the Night 1 music (section 17). Push and skid path overlays are in place (section 18), and so are the Night 1 story panels and a showcase pose for each class (section 19), and so are the routine tells (section 20). The tabletop HUD has its table, dice-group spots, dice sprites, face icons and dice sounds (section 21), and the hero Fuse telegraph is in place (section 22). Every class has a card frame, and every card in `data/cards/` has painted art (section 23). The dice bag groups are in place (section 24), and so is the Answer feedback (section 25), and so is the lobby look (section 26), and so is the Road at Dusk look (section 27), and so are the Fall Back effect and the fight objective art, with mockups of Night select and the bag pool (section 29). Projectiles have their bodies, path pieces and sounds (section 28), cards have element badges (section 33) and layered statuses have their pop (section 34). Every Night 1 intent has a wind-up pose, an attack-kind glyph and the final-0.75 s escalation (section 35). Every Night 1 intent also has a wind-up sound, and every class a hit-confirm (section 36). The Night 1 story intro has eight panels and its own 60 s music cue, the outro ends on the Scrap Shepherd, and the boss approach has its wrong-toll cue (section 19). Menus and fights have recorded music, and the Bell and dice rolls play recorded variants (section 37). Night 2 (the Brewery Wharves) has its art and sound (section 38). Night 3 (the Chancery Cut) has its art and sound (section 39). Night 4 (the Foundry Locks) has its art and sound (section 40). Nights 2 to 5 have painted dusk vignette shots (section 41). Night 5 (the Constant) has its art and sound (section 42). Combat juice, telegraph readability and painted screen backdrops are in place (section 43). There is no hand-painted or commissioned art yet.
- Rendering settings in `project.godot`: GL Compatibility renderer, base viewport 1920 × 1080, stretch mode `canvas_items`, aspect `expand`.
- Combat rules live in a pure simulation in `res://core/` with no nodes, run by the host at 30 ticks per second with a seeded RNG. Scenes and UI only send commands and render the events that come out.
- The design is written down: [vision.md](vision.md), [rules/core-rules.md](rules/core-rules.md), [rules/elements.md](rules/elements.md) (8 elements) and [classes/overview.md](classes/overview.md) (10 classes). The city is Lockhaven.
- Stan's decisions: **painterly, hand-drawn art style**; **grim night city with playful, punchy feedback**; **each player zooms their own view**.
- Engine decisions: pointy-top hexes 128 px wide at 1×, authored at 2× (256 × 296); sprites are PNG at 2× on a 256 × 296 canvas per hex footprint, anchored at the hex centre; files live in `res://assets/<type>/`; music is OGG, SFX are WAV; each player's camera is a local `Camera2D` that is not synced over the network; the HUD sits on a `CanvasLayer` that zoom does not affect; telegraph line width and icon scale are counter-scaled against zoom.
- Asset test result: hand-written SVG cannot reach painterly quality, and Godot's SVG importer drops `feTurbulence` filters. Painterly hero, monster and card art is therefore raster (see section 12).

## 2. Pillars

1. **Readability first.** With up to 6 players on a hex grid, a player must read at a glance who is who, which hexes are threatened, in what order and when, and which dice and cards are ready.
2. **Juicy feedback.** Every roll, hit, status, Turnabout and Jackpot gets a clear visual and sound response. Juice never hides a telegraph.
3. **Originality.** The elements are what Lockhaven runs on (brine, cheese, milk, steam, ink, rust, gaslight, ferment), not fire, water, earth and air. Kitchen magic gets the same craft and impact as anything grim.
4. **Never colour alone.** Every gameplay signal (element, telegraph, player identity) also has a shape, pattern or icon.
5. **Claude first.** Assets are made in the Claude project where Claude can reach the quality bar; outside sources are used where it cannot (section 12).

## 3. Theme and tone

- **Setting:** Lockhaven, a steampunk canal city at night. Gas lamps, brass pipes, riveted iron, clockwork, fog, wet cobbles and black canal water.
- **Threat:** horrors rise from the canals: wet, barnacled, too many joints. They attack buildings and corrupt citizens.
- **Heroes:** working people with tools. Every class is a trade of the city turned into a way of fighting.
- **Touchstones:** *Magicka* (element combinations, readable spell effects, co-op chaos), *Slay the Spire* (card frames, icons, clean UI hierarchy), *Blades in the Dark* (ghost-lit, occult, industrial mood).
- **Tone:** the city is dark and moody; the hits are bright and joyful.

## 4. Colour

Colours fall into two sets. **World colours** are painted, low in saturation, and never carry gameplay meaning. **Signal colours** (elements, telegraphs, player rings) are crisp, saturated and reserved: no world asset uses them at full saturation.

### 4.1 World palette

| Role | Name | Hex |
|---|---|---|
| Night sky, deepest shadow | Ink blue | `#0E1420` |
| Cobbles, ground | Wet slate | `#2A3140` |
| Canal water | Deep teal | `#12343B` |
| Brass, steampunk trim | Brass | `#B08D46` |
| Ambient lamp light | Lamp glow | `#D9B98A` |
| Fog, UI text | Bone | `#E6E0D2` |
| Witchcraft props, runes | Dusk plum | `#4A3A6B` |
| Eldritch growths and glow | Canal bile | `#4F8A3A` |

Lamp glow, Brass and Canal bile sit close to some signal colours under colour-blind simulation. That is acceptable only because they stay painted, soft-edged and desaturated; if a world colour ever needs a crisp keyline or icon, it must be checked against the signal set first.

### 4.2 Telegraph and danger colours

These follow [core rules section 6](rules/core-rules.md#6-monsters-and-telegraphs) and [section 7](rules/core-rules.md#7-friendly-fire).

| Signal | Hex | Shape that carries it without colour |
|---|---|---|
| Hostile red: ally-in-danger outline while aiming, damage you would take | `#E5484D` | Double outline plus the damage number |
| Aimed orange: aimed intents, joined to the monster by a line | `#FC6E0A` | Diagonal hatch fill plus the tether line |
| Marked violet: marked intents, fixed sigils on the ground | `#A861F2` | Rune sigil in each hex, no tether |
| Signal teal: summon intents and friendly signals | `#42B6CB` | Dotted outline |

### 4.3 Elements

Each element has a signature colour, an icon (from [elements.md](rules/elements.md)), a VFX shape language and an SFX family. Element colours are used for effects, card banners and status pips. Dice faces never carry an element. A class costume may carry a muted version of its element colour (see [art/class-visuals.md](art/class-visuals.md)), never the full signature.

| Element | Signature | Hex | Icon | VFX shape language | SFX family |
|---|---|---|---|---|---|
| **Brine** | Sea-foam green | `#5BE99B` | Salt crystal | Hard cubic crystals and white salt rings; sharp, angular shards that crust over targets | Crackling salt crystallising, a cold wave slap, a granular hiss |
| **Cheese** | Butter yellow | `#F6E329` | Wedge | Heavy round wheels, drips and stretchy strings; shapes that land with weight and stick | Soft wet thuds, a rubbery stretch, a dull rind knock |
| **Milk** | Cream white | `#FAF6E9` | Droplet | Smooth droplets, soft rippling rings and slow arcs; nothing sharp | A gentle pour, a lullaby music-box note, a warm hum |
| **Steam** | Pale grey | `#BEC6CB` | Piston | Straight jets and expanding puffs; gauge needles and pressure rings for Pressure stacks | Valve hiss, piston thump, a rising whistle into a vent blast |
| **Ink** | Deep indigo | `#28309A` | Quill | Spreading blots with a Bone edge, calligraphic strokes and curling script; rotation drawn as a pen sweep | Wet quill scratch, a blot splat, a low inkwell gulp |
| **Rust** | Iron oxide | `#7E3315` | Flaking gear | Flaking chips that fall away, pitted cracks spreading across the target, cogs grinding to a stop | Grinding metal, a creaking hinge, brittle flakes scattering |
| **Gaslight** | Lamp amber | `#F8AF3E` | Flame in a mantle | Narrow beams, lens flares and a spotlight cone; Exposed drawn as a tight halo above the target | A gas tap hiss into a soft whump, a glass mantle ring |
| **Ferment** | Olive | `#677327` | Rising bubble | Rising bubbles that swell and pop, dough-like bulges; Proving stacks drawn as growing bubbles | Gloopy bubbling, a cork pop, a slow yeasty creak |

Rules for element effects:

- The three dark elements (Ink, Rust, Ferment) always draw with a Bone (`#E6E0D2`) keyline or a light inner glow, because they sit close to the ground in brightness.
- A monster carrying several statuses shows every pip in a row; the third different status on one monster gets a short brass flare around the row, because layering is the payoff (there are no element combos).
- Statuses show as small pips over the unit using the element icon, with the stack count for Pressure, Corroded and Proving.

### 4.4 Colour check

The element and telegraph colours above were chosen by search and checked with the `colorspacious` Python package: each pair was converted to CAM02-UCS under normal vision and simulated protanomaly, deuteranomaly and tritanomaly (severity 100), and the smallest ΔE across all four was kept.

- Smallest element-to-element and element-to-telegraph distance under any simulation: **11.0** (Cheese and Gaslight, deuteranomaly). With normal vision every such pair is at least **18**.
- Closest pairs to watch: Cheese and Gaslight; Gaslight and Aimed orange (11.3, deuteranomaly); Ferment and Hostile red (11.1, protanomaly); Steam and Signal teal (12.0, protanomaly); Cheese and Milk (12.0, tritanomaly). In each pair the icon or telegraph pattern separates them, which is why section 2 pillar 4 is a hard rule.
- Distance from Wet slate ground: Ink is lowest at 20.5, Rust 35.7, Ferment 39.8, all others above 59. This is why the dark elements need a keyline.

Repeat the check whenever a signal colour changes.

### 4.5 Player identity

Each player slot has a ring colour, a shape mark and a number. The ring is a solid line at the hero's feet; the shape mark sits on the front of the ring and the player number sits beside it, so colour is never the only cue. Summons and objects carry their owner's ring in a thinner line with the same mark. The same colour and mark appear on that player's HUD panel, off-screen arrows and cursor.

| Player | Ring colour | Hex | Shape mark |
|---|---|---|---|
| 1 | Ivory | `#FBFFCE` | Dot |
| 2 | Lime | `#BAE810` | Cross |
| 3 | Sky | `#A4E0F5` | Diamond |
| 4 | Steel blue | `#3E8AA8` | Bar |
| 5 | Tan | `#CFA780` | Chevron |
| 6 | Berry | `#A4596F` | Star |

Ring colours come from the player slot, not the class. Steel blue and Berry are the darkest rings and get a Bone keyline, like the dark elements.

Checked with the same method as section 4.4:

- Ring to ring: smallest ΔE **14.8** under any simulation (Ivory and Lime, tritanomaly), at least **26** with normal vision. The closest pairs (Ivory and Lime, Steel blue and Berry, Lime and Sky) carry very different marks.
- Ring to telegraph colour: smallest ΔE **14.3** (Steel blue and Marked violet, deuteranomaly).
- Ring to Wet slate ground: at least 36.
- Rings are not separated from element colours: Lime is close to Cheese and Ivory to Milk. They never share a surface: rings only appear at feet, on the HUD panel and on arrows, and elements only on effects, faces, banners and status pips, which always carry the element icon.

## 5. Art style: painterly, hand-drawn

- **Medium:** digital painting that looks hand-made: visible brush strokes, soft blended edges, canvas or gouache grain, painted light.
- **Value structure:** each layer uses its own value range so layers separate by brightness:
  - Ground and hex tiles: dark, low contrast, about 10 to 30% lightness. No busy texture on floor hexes, because telegraphs draw on them.
  - Props and buildings: mid values, about 25 to 45%.
  - Units: the widest range, with lit faces and a strong rim light.
  - VFX, telegraphs and UI: the brightest and most saturated layer.
- **Light:** one night key light from the upper left, a warm Lamp glow rim on the upper-left edge of units, a cool teal fill on the shadow side.
- **Silhouettes:** no drawn outlines on painted art. Units read by contrast: a darker outer edge plus the rim light, against ground at least 25% darker or lighter than the unit's edge.
- **Detail budget:** big shapes first, brush detail second. Brush texture must not create small shapes that look like gameplay markers.
- **Crisp signals over painted art:** effects, telegraphs, damage numbers and icons are clean, sharp-edged shapes with a dark 1 to 2 px keyline or soft drop shadow and additive glow. Painterly softness is only for ambient effects (fog, smoke, steam clouds).
- **Consistency:** one style sheet per asset type (brush size, palette, light direction, rim strength). New sprites are checked side by side with existing ones at 1× and at minimum zoom.

## 6. Shape language and silhouettes

- **Heroes:** upright, mostly symmetric silhouettes built from straight lines and brass highlights, each with one oversized signature tool. Each class's silhouette is specified in [art/class-visuals.md](art/class-visuals.md).
- **Summons and objects:** about 60% of hero height, simpler shapes, the owner's ring in a thinner line. Lamps, cheese wheels, lock gates, cauldrons and lambs each have one dominant shape (pole, disc, bar, bowl, oval).
- **Canal-born monsters:** asymmetric, curved, wet, barnacled, with too many joints. No straight brass lines.
- **Drowned and corrupted citizens:** human silhouettes that are visibly wrong: hunched, stretched, with Canal bile growths. They read as "was a person".
- **Test:** every unit is identifiable as a flat black shape at 64 px tall and at minimum zoom (0.6×).

## 7. Grid, sizes and camera

- **Hexes:** pointy-top, 128 px wide at 1×, so about 148 px tall. Authored at 2× (256 × 296).
- **Sprites:** PNG at 2× on a 256 × 296 canvas per hex footprint, anchored at the hex centre, in `res://assets/<type>/`.
- **Units (proposal):** a hero fills most of its canvas height, with its feet near the lower half of the hex so the tile and telegraphs stay visible. Large monsters keep one footprint marker; whether they use a larger multi-hex canvas is open.
- **Camera:** each player moves and zooms their own view with a local `Camera2D`. The HUD is on a `CanvasLayer`.

### Per-player zoom (proposal)

- **Range:** 0.6× to 1.5×, default 1.0×, about 0.1× per wheel tick, smoothed.
- **Minimums at 0.6×:** a hex is about 77 px wide on screen. Silhouettes, player rings with their marks and numbers, telegraph shapes and order badges stay distinguishable. Health bars keep at least 4 px on screen.
- **Counter-scaled signals:** telegraph outlines stay 2 to 3 px wide on screen and intent icons keep a constant on-screen size at every zoom. Damage numbers and pop words have a minimum on-screen size.
- **Off-screen warnings:** an edge arrow in the player's colour points to a telegraph or an ally in danger outside the view.
- **Detail:** sprites are authored at 2×, so 1.5× stays sharp.

## 8. VFX language

**Hits**
- 1 to 2 frame white flash on the target, a knockback nudge of 4 to 6 px, an element-coloured impact burst in that element's shape language, a floating damage number.
- Damage numbers: Bone for plain damage, element colour with a dark keyline for elemental damage, Brass and larger for hits boosted by Exposed or Corroded.

Per-event hit-stop, shake tiers, damage number styles, pop escalation and the 6-player readability caps are tabled in [game feel](campaign/first-night.md#1-game-feel); they stay inside the limits below.

**Turnabouts, Doubles and Jackpots**
- Each has its own on-screen word and sound (vision pillar "bursts of joy"). "TURNABOUT" uses Brass; "DOUBLES" and "JACKPOT" pop out of the dice tray.
- A pop word scales to 1.3× and settles. Big moments add a short hit-stop (40 to 80 ms) and a radial burst.

**Screen shake budget**
- Light hit 2 px, 80 ms. Heavy hit or a Proving burst 5 px, 150 ms. Overheat, Jackpot or elite strike 8 px, 250 ms.
- Never more than 10 px or 300 ms. Overlapping shakes take the maximum, not the sum.
- Telegraph hexes never move with shake: shake applies to the world layer under them. Shake can be reduced or turned off in settings.

**Telegraphs** (they draw above everything except the UI)
- Aimed intents: Aimed orange hexes at 35% fill with a diagonal hatch and a bright outline, tethered to the monster by a line. They move when the monster is pushed or rotated.
- Marked intents: Marked violet rune sigils on fixed hexes, no tether.
- Every intent shows its hexes, damage number, push arrow if any, an order-number badge and a ring that fills as it approaches. In the last 1 s the hexes pulse and a rising tick plays. Slow intents (10 s) show a second, outer ring; Snap intents (2.5 s) use a jagged ring.
- While a hero aims a card, allies in the area get a Hostile red double outline with the damage they would take. Summon intents are drawn in Signal teal.
- Wellsprings bubble one Bell before a monster surfaces: a ring of rising bubbles on the canal hex with a pulsing Bone outline.
- **Guards** sit over the monster as icons and under it as a ground aura: **Riposte** is crossed steel blades (aura with blades at the hex corners), **Barnacle** a ribbed shell with its value in a dark window (aura of small shell fans). Aiming at a guarded monster shows a red return arrow beside the reflected damage. A parry is a white counter-flash with sparks thrown back at the hitter; a shell absorb is a dull clack and chips, a shell break a burst of shards.
- **Card drawbacks**: a notched Hostile red corner badge on the card, a keyword icon per drawback, and aiming tints that never reuse the ally outline alone: red fill with a dashed rim and inward chevrons where the drawback hurts you, a double outline with red cross-hatch on allies it hits, and a red ring around you where a Backfire will land. A Fall Back, which is not a drawback, shows its landing as a plain arrow and ring in the caster's colour.
- **Hero Fuses** (core rules 5.9) are hero telegraphs: the same per-hex outlines, area shapes, push arrows, path previews and landing rings as monster telegraphs, tinted in the caster's player colour with their shape mark (section 4.5) instead of an anchor colour, and never in Hostile red alone. The countdown is a fuse cord burning round the badge, draining like the Bell bar, with no number; in the last 1 s the hexes pulse and a rising hiss plays, ending in the effect's own sound. A Set Fuse sits on its hexes, a Carried Fuse rings the caster, and a Clung Fuse rides its unit on a short cord. Heroes it would hurt, push, pull or swap, the caster included, get the usual red double outline. Open sockets are empty notches on the badge that light when filled; an empty charge socket in the final second shows a guttering spark. A delayed drawback (Backfire ring, Recoil) or a fused Fall Back (landing ring) shows on the caster's telegraph with the same countdown.

**Cooldowns and the Bell**
- Dice groups and locked hand slots show a radial fill as they recharge, with a glow and a click when ready.
- The HUD Bell bar is full when the Bell rings and drains until the next one, with no count and no time. The Bell itself gets a deep toll and a brief pulse along every telegraph.

**Flashes:** full-screen flashes stay under 3 per second and can be reduced in settings.

## 9. Dice and cards

- **Dice:** every die is a d6, drawn flat and top-down on the table HUD ([the table HUD](design/ui-table.md), section 21): one rounded-square body, tinted to its bag's colour with its bag's pattern (section 24), around a plain Bone window. The face icon sits in the window, upright, so a face reads the same on any die. A face shows symbols only, never a number ([dice](rules/dice.md#1-symbols-and-faces)): each symbol icon as many times as its count, so `force x3` is three pistons. Faces: Force (a brass piston), Motion (teal arrow), Ward (steel shield), Spring (a coiled clock spring), Blank (a faint dashed ring) and the four rare symbols (section 9.1). A bright face (a rare symbol, or 2 or more of one common symbol) has a thin brass rim inside the window, so a player sees which faces can weld. A roll tumbles for `tumble_seconds` (0.5 s in `data/ui/table_hud.tres`; the painted tumble is four frames at 8 fps). The face is readable the moment the tumble ends, with no settle wobble, and the rolled faces also go into the Tray. A waiting Blank stays on its die with a dashed ring that fills as the rest of its roll is spent.
- **Die types** differ only in their faces, not their shape: the themed names (Cog, Brass, Copper, Witchbone, Moon, Bent Coin, Clockwork, Grapnel, Fork, Poppet, Lockpick) are for menus and the Codex. Between games a die is drawn as a 2 × 3 grid of its six face pictures in its bag's look. The die's material (`iron`, `brass`, `copper`, `bone`, `moonstone`, `coin`) only picks its dice sounds.
- **Cards:** each class has its own frame (section 23): brass and leather in the class colour with the class motif, a large art window, and slots for cost, name, cooldown, category and rules text. The placeholder category frames (**Arts** pointed, **Rites** rounded with a duration clock, **Calls** riveted) remain for a class without its own.
- **Card art:** painterly raster illustrations with the same light direction and rim light as the units. Frames, banners, sockets and icons are crisp SVG so rules text and costs stay readable.

### 9.1 Symbol icons

Force (in brass), Spring (in brass) and the rare symbols (in Bone) are drawn as line icons with an Ink keyline, each with its own silhouette so it reads in greyscale at Tray size. Up to three copies of one icon fit in the window in a row; a face with two symbols puts the common one left and the rare one right.

| Symbol | Icon |
|---|---|
| Force | Brass piston, rod up |
| Spring | Coiled clock spring, three turns, tail out to the right |
| Hook | Iron grapnel with three tines |
| Fork | Tuning fork with two short sound arcs |
| Poppet | Stitched doll with cross-stitched eyes |
| Key | Long key with a skull bow |

The symbol face glyphs (section 32) follow the same silhouettes, with Spring in copper and each rare symbol in its own accent colour.

## 10. UI look

- Steampunk instrument panels: dark iron plates, brass rivets, glass gauges. Panels can carry painted texture; buttons, icons and text stay crisp and high contrast.
- Class gauges (Boiler, Corruption) are glass gauges with a needle and numbered ticks, readable without colour.
- Witchcraft touches: runes, wax seals and chalk lines for Rites and their durations.
- Layout for 1 to 6 players: each player has their own Tray, dice groups and hand on the HUD; other players' status is compact.
- **Fonts:** Cinzel (display: titles, headings, pop words) and Atkinson Hyperlegible (UI, numbers and rules text), both under the SIL Open Font License 1.1, which allows commercial use and embedding. Details in section 13.
- Minimum rules-text size: 18 px at 1080p.

## 11. Audio direction

**SFX families**

| Family | Character |
|---|---|
| Dice | Clatter on the wooden table, one timbre per material (iron clank, brass ring, copper tap, bone click, moonstone chime, coin spin), three variants each of a 0.5 s tumble and a landing (section 21); rising tick when a dice group or hand slot recharges |
| Faces | Spring: a short wind-up click. A Blank rerolled by a card: a soft single rattle |
| Cards | Paper flick for Arts, wax seal stamp for Rites, leather snap and brass latch for Calls |
| City | Steam hiss, gear clicks, boiler pressure, distant whistles, canal lapping |
| Elements | One family per element (table in section 4.3) |
| Hits and moments | Punchy transients, a low thud on heavy hits; each Turnabout, Doubles and Jackpot has its own sting |
| Telegraphs and the Bell | A deep bell toll every Bell; a rising tick in the last 1 s of an intent; an impact sting when it resolves |
| Eldritch | Wet gurgles, sub-bass rumbles, reversed whispers; Wellspring bubbling |
| Bags | A reveal sting per rarity class, rising in chimes, layers and loudness (section 24.7) |

Mix: telegraph ticks, the Bell and cooldown-ready cues always sit above combat noise. Voice caps limit overlapping hit sounds.

**Music**
- Each night's music is a set of stems on one tempo, key and length, so layers are volume fades rather than track changes. Night 1 is 96 BPM in D minor with a Phrygian edge: one Bell (5 s) is 8 beats, 2 bars of 4/4, and every stem marks the Bell downbeat (a tubular bell in the night stem, a cracked bell in the boss stem). The loop is 20 Bells (100 s).
- Night 1 layers: ambience (canal water, wind, creaks and drips), night (drone, plucked bass, clockwork ticks, soft brass and a whole-tone "witch" voice), boss (toms, brass stabs and the cracked bell, while Old Gloam is up) and peal (fast bell arpeggios and tremolo strings, in its Last Peal phase). Short stings mark each phase break and the boss's death.
- Music sits on the Music bus with its own volume, on sound layer 5 ([The First Night](campaign/first-night.md) section 1.10): it is ducked by warnings, heavy-attack declares and your own sounds, and a phase break drops it to the ambience for one Bell. Section 17 has the files and the player.

## 12. Asset pipeline

- **Painterly raster (PNG):** hero, monster and summon sprites, card illustrations, key art and dice bodies. Hand-written SVG cannot reach the painterly bar, and Godot's SVG importer drops `feTurbulence` filters, so these come from an AI image service or an illustrator, then are cleaned up to the style sheet (section 5). The prompts in [art/class-visuals.md](art/class-visuals.md) are the starting point for concept art.
- **SVG:** player rings, hex tiles, UI panels and buttons, card frames, icons, die faces and telegraph shapes. These are flat or lightly textured with no SVG filters, and are imported at 2×.
- **Shaders and particles:** Godot shaders (`.gdshader`, GL Compatibility) for telegraph fills, water, fog and flashes; `GPUParticles2D` or `CPUParticles2D` for element effects.
- **Audio:** procedural or code-generated SFX (for example Python synthesis) where it reaches the bar, recorded or licensed sounds where it does not. Music stems as OGG, SFX as WAV.
- **Formats and paths:** PNG at 2× on a 256 × 296 canvas per hex footprint, anchored at the hex centre, in `res://assets/<type>/` (`sprites/`, `tiles/`, `ui/`, `sfx/`, `music/`). Scenes are `.tscn`.
- **Rendering from events:** visuals and sounds react to simulation events (roll, hit, status, intent declared, intent resolved, Bell). Effects never change game state.
- **Source of painted art:** painted art comes from an AI image service or an illustrator, to be chosen once there is a playable slice. No sign-up or payment without Stan's yes.

## 13. Menus and UI

Mockups of every screen in [ui/menus.md](ui/menus.md) and the Codex layout in [ui/codex.md](ui/codex.md) are in `docs/art/mockups/` (1920 × 1080 PNG). Names, flags, stats and numbers in them are sample data. The title screen mockup is a screenshot of the Godot scene; the others are drawn with the same SVG textures and fonts in a browser (sources and scripts below).

### 13.1 Logo and icon

- **Wordmark:** `res://assets/ui/logo/bell_and_brine_logo.svg` (1600 × 480) and `bell_and_brine_logo@2x.png` (3200 × 960). "BELL" and "BRINE" in tarnished brass with Cinzel Decorative initials and Cinzel Black capitals; between them a brass bell carries the ampersand, a verdigris tentacle rises behind it from the water and curls over its shoulder; the words stand in a wavy waterline, and verdigris creeps up from the bottom of every letter as if the brine were rising. A dark keyline around everything keeps it readable on any background. It reads at 64 px tall and at full width on the title screen.
- **App icon:** `bell_and_brine_icon.svg` (512 × 512) with `bell_and_brine_icon_256.png` and `bell_and_brine_icon_512.png`. The bell and tentacle on a dark plate with a brass rim and water across the base. It is the Godot project icon (`config/icon`).
- The letterforms are outlines, so the logo needs no font at runtime.

### 13.2 Fonts

| Use | Font | Files |
|---|---|---|
| Display: titles, headings, title buttons, tabs, pop words | Cinzel (variable, used at weight 700) | `res://assets/fonts/cinzel/` |
| UI: buttons, labels, numbers, rules text | Atkinson Hyperlegible Regular and Bold | `res://assets/fonts/atkinson_hyperlegible/` |

Both are under the SIL Open Font License 1.1; each folder holds its `OFL.txt`. Cinzel Decorative (OFL, kept in `tools/art/fonts/` for regeneration only) supplies the logo's initials.

### 13.3 Theme

`res://assets/ui/theme/bell_and_brine_theme.tres` styles every Control: default font Atkinson Hyperlegible 22 px, Bone text on dark velvet, brass frames. Texture styles use SVG 9-slices in `res://assets/ui/theme/`, imported at 1× so the margins are screen pixels at 1080p.

| Texture | 9-slice margins | Used for |
|---|---|---|
| `panel.svg` | 32 | Panel, PanelContainer, TabContainer panel |
| `button_normal/hover/pressed/disabled.svg` | 18 | Button, OptionButton, PopupMenu hover |
| `focus_brackets.svg` | 16 | Focus on every focusable control |
| `tab_selected/hover/unselected.svg` | 14 sides, 12 to 14 top, 6 bottom | TabContainer, TabBar |
| `scroll_track_v/h.svg`, `scroll_grabber*_v/h.svg` | 10 along the bar | VScrollBar, HScrollBar |
| `tooltip.svg` | 12 | TooltipPanel, PopupMenu |
| `slot_frame.svg` | 22 | SlotFrame variation: card slots, class tiles, Codex entries |
| `line_edit_normal/focus.svg` | 10 | LineEdit (IP field, search, chat) |
| `slider_track.svg`, `slider_fill.svg`, `slider_grabber*.svg` | 8 | HSlider |
| `checkbox_on/off(_disabled).svg`, `arrow_down.svg` | icons | CheckBox, OptionButton |

**States never rely on hue** (see `docs/art/mockups/theme_states.png`, which repeats every state in greyscale):

- Normal: a raised plate with a dark lip along the bottom and a brass frame.
- Hover: brighter frame, a Lamp glow inner line and lit rivets.
- Pressed: a sunk plate with shadow along the top, no lip, and the text 2 px lower.
- Disabled: a dashed iron frame, a hatched fill and dim text.
- Focus: Bone corner brackets over any state.
- Tabs: the selected tab is taller and joins the panel; unselected tabs are lower and darker.
- Check boxes: an empty recess or a filled plate with a tick.

**Type variations:** `TitleButton` (Cinzel 34), `TitleLabel` (Cinzel 64), `HeaderLabel` and `HeaderMedium` (Cinzel 36), `HeaderLarge` (Cinzel 56), `HeaderSmall` (Cinzel 26), `RulesText` (20 px), `DimLabel` (18 px, dim), `SlotFrame` (PanelContainer).

Text contrast: Bone `#E6E0D2` on the panel fill `#17131D` is about 14:1; dim text `#8F897C` is about 5:1 and is used only for secondary text.

### 13.4 Title screen

`res://scenes/ui/title_screen.tscn` with `title_screen.gd`:

- Background: six SVG layers in `res://assets/ui/title/` (`title_bg_sky`, `_far`, `_mid`, `_fog`, `_canal`, `_near`), each 2048 × 1152 so they can shift 64 px either way. Back to front: night sky with moon and plum clouds; distant roofs and the bell tower with its lit bell and clock; mid-distance houses with lit windows, a footbridge and gas lamps; two fog bands; the canal with lamp reflections and bile-lit eyes under the surface; the foreground quay with a railing, a large gas lamp and a tentacle over the edge. A vignette darkens the corners.
- Motion: layers shift with the pointer up to 4 to 48 px by depth, smoothed, and the fog drifts on an 18 s cycle. `motion_enabled` turns both off for reduced motion.
- Logo at the top; a brass panel with **Play**, **Codex**, **Settings**, **Credits**, **Quit** (`TitleButton`); `%VersionLabel` bottom right and `%NoticeLabel` bottom left.
- The scene holds art only. The screen router in `ui/` connects the buttons and fills the labels.
- The background is placeholder vector art. At the playable slice it may be repainted by an AI image service or an illustrator as painted layers with the same names and sizes.

### 13.5 Fight HUD

HUD textures are in `res://assets/ui/hud/`, shared icons in `res://assets/ui/icons/`. Mockups: `fight_hud.png` and `pause_menu.png`.

| Element | Files | Behaviour |
|---|---|---|
| Hand slot | `hand_slot_frame.svg`, `hand_slot_frame_keepsake.svg` (wax seal on top) | One per class hand slot (4 to 6), each with its key prompt below. |
| Card frames | `card_frame_arts.svg` (pointed), `card_frame_rites.svg` (rounded, clock), `card_frame_calls.svg` (riveted) | Placeholder frames, 150 × 210; the banner takes the element colour in engine. |
| Locked slot | `hand_slot_empty.svg`, `cooldown_shade.svg`, `cooldown_ring_under/fill.svg`, `cooldown_sweep_hand.svg` | The slot holds nothing: a dark recess with a dashed outline. A shade and a ring fill clockwise (radial `TextureProgressBar`), a bright hand marks the leading edge, and the seconds left sit in the middle. |
| Answer lock | `cooldown_answer_mark.svg` | A notch on the ring shows the slot is locked for half the card's cooldown. |
| Drawing | `draw_pop_burst.svg`, `hand_slot_ready_outline.svg` | When the slot unlocks it draws at once: a burst behind the slot, the card pops from 0.85× to 1.08× and settles, a ready outline flashes and the ready click plays. |
| Deck and discard | `deck_counter.svg`, `discard_counter.svg`, `counter_plate.svg` | Card counts beside the hand. |
| Table | `table_surface.svg` | Flat plank under the hand and the dice trays. A missing file is a drawn plank. See [the table HUD](design/ui-table.md). |
| Dice groups | `dice_group_frame.svg`, `dice_group_timer_fill.svg`, `dice/d6/<face>.svg` | One tray per group beside the cards: the class group with its dice seen from above, each bag by its name only (hover shows its dice as 2 × 3 face grids), a timer bar and the key. Face files are under the one category `d6`, by face (`force_1` to `force_3`, `motion_1`, `ward_1`, `spring_1`, `blank` and rare faces, as in the landed-face row of section 21). A missing face is a drawn shape with its symbols written on it. |
| Tray | `tray_face_frame.svg`, `tray_face_drain_ring.svg` | Each face shows its icon in its ring. Faces never expire. |
| Bell bar | `bell_dial_frame.svg`, `bell_dial_fill.svg`, `bell_dial_enemy_badge.svg` | Top centre. The ring is full when the Bell rings and drains until the next Bell. No count and no time ([fight HUD](ui/hud.md)). It sits apart from the player's own clocks. |
| Gloam clapper | `gloam_clapper_icon.svg`, `gloam_clapper_icon_clapper.svg`, `sprites/enemies/old_gloam/clapper.png` | A 48 px icon beside the Bell bar, and a clapper layer on Old Gloam (pivot top centre, 0° straight down, rims at −35° and +35°). Same pendulum swing. The icon shows only while Old Gloam is alive and off the screen. A missing file is drawn as a shape. The art and its pivots are in section 16.2. |
| Ghost ally view | No art of its own yet; it reuses the hand slot, cooldown ring, dice group, Tray face and HP pieces | Shown while the player's hero is a Lantern Ghost. **Default:** one compact strip per ally, in that player's ring colour and mark, with HP, an icon per dice group lit when ready and dimmed when on cooldown (no numbers), and a short need hint such as "Low HP", "Out of dice" or "Card ready". **Detail:** hovering over a strip opens that ally's full view: every Tray face, hand cards, and exact dice group and hand slot timers. Clicking a strip pins its detail open until it is clicked again. To Gift, the player drags a face from the Ghost's Tray onto an ally's strip (or picks the ally with a key). A strip that has already taken a face from the current roll is greyed out and refuses a second one. A **Drop all** button with its key prompt sits beside the Ghost's Tray, and the Satchel timer shows as waiting while faces are held. |
| Pause | `pause_plaque.svg`, `pause_icon.svg`, `resume_ring_under/fill.svg` | The world dims, a brass plaque reads "Paused by <host name>" and the host's pause menu opens. On resume a 1 s ring countdown shows to everyone, then every clock restarts together. |
| Player identity | `icons/player_ring.svg`, `player_ring_keyline.svg`, `player_mark_{dot,cross,diamond,bar,chevron,star}.svg` | White shapes tinted with the player colour (section 4.5); the keyline ring sits under Steel blue and Berry. |
| Elements | `icons/element_{brine,…,ferment}.svg` | Icons in signature colours, with a dark keyline, or a Bone keyline for Ink, Rust and Ferment. |
| Codex | `icons/codex_lock.svg` | Lock badge on locked entries, which show as dark silhouettes named "???". |

### 13.6 Sources

All UI art is generated by scripts in `tools/art/` (Python with `fonttools` and `numpy`; Playwright for PNG exports and browser mockups). The folder has a `.gdignore`, so Godot does not import it.

| Script | Writes |
|---|---|
| `gen_logo.py` | Logo and icon SVGs |
| `gen_title.py` | Title screen layers |
| `gen_theme.py` | Theme textures and `bell_and_brine_theme.tres` |
| `gen_hud.py` | HUD textures and icons |
| `gen_mockups.py`, `render_mockups.sh` | Browser mockups (`tools/art/mockups/*.html`) to `docs/art/mockups/*.png` |
| `render.js`, `render_batch.js` | Any SVG or HTML page to PNG (`render_batch.js` renders many SVGs in one browser session) |
| `gen_sprites.py`, `gen_board.py`, `gen_vfx.py`, `gen_sfx.py`, `gen_slice_preview.py`, `gen_manifest.py` | Slice placeholders (section 14) and the asset manifest |
| `gen_moves.py`, `gen_signals.py`, `gen_classes_preview.py` | Move effects, guards and drawback markers (section 15) |

All SVGs use flat fills and gradients only (no filters, no text), so Godot's importer renders them as a browser does. `docs/` also has a `.gdignore`, so the mockups are not imported.

## 14. Placeholder slice assets

Placeholder art and sound for the first playable slice (solo, Stoker or Kitchen Witch, with the Affineur as an alternative, against the standard encounter). It follows this guide's palette, silhouettes, telegraph colours and 2× hex sizes, and will be replaced by painted art. Every file, with its size, pivot and trigger event, is listed in the [asset manifest](art/asset-manifest.md). Preview: `docs/art/mockups/slice_sprites.png`.

- **Sprites:** `res://assets/sprites/heroes/{stoker,kitchen_witch,affineur}/` and `res://assets/sprites/enemies/{spawnling,drowned_citizen,lamprey,choir_singer,bell_jar_abbess}/`. Each folder has PNG frames at 2× (256 × 296, feet at (128, 232)) and a `<id>_frames.tres` SpriteFrames with the animations idle, move, attack, hit and down. Frames are drawn from poses in `tools/art/gen_sprites.py`, with displacement and grain filters for a hand-drawn edge. Enemy tiers read by size: the minion is half height, the standards are hero height, and the elite is the tallest, with a glowing bell-jar head.
- **Telegraphs:** `res://assets/ui/telegraphs/`. Each anchor (Aimed, Marked, Summon, ally in danger) has a per-hex outline and a fill that grows over the delay, plus composed line, cone and flower shapes, an impact flash, an order badge, a warning ring and a push arrow. The pattern always carries the meaning: hatch and tether for Aimed, rune sigil for Marked, dots for Summon, a double outline for ally danger.
- **Tiles:** `res://assets/tiles/`. Cobbled floor, canal water, wall (a raised block with brass rivets), bile hazard (with Bone chevrons), hover, selected and reachable highlights, and the Kitchen Witch's butter trail, fresh and melting.
- **VFX:** `res://assets/vfx/`. `CPUParticles2D` scenes with no scripts, for the hit spark, heal pop, status puff (tinted per element), death puff and card play flash. A damage number scene uses three LabelSettings (plain, element, boosted) in Atkinson Hyperlegible Bold. Movement effects: step dust, dash trail, teleport blink out and in, swap flash, butter glide (allies on the trail), enemy skid and skid collision.
- **SFX:** `res://assets/sfx/`. Procedural WAVs for card play, dice land, slot draw pop, light and heavy hits, telegraph warning, enemy strike, hero hurt, enemy death, and the win and lose stings. `dice_roll.wav` and `bell_toll.wav` are copies of the first recorded variants (section 37) and are the fallbacks when no variant is on disk.

## 15. Classes, Moves and guards

Placeholder art and sound for the rest of the rules: all ten classes, their Moves ([core rules section 3.1](rules/core-rules.md#31-moves)), guards (section 6.5) and card drawbacks (section 5.8). It follows the same conventions as section 14 and is listed file by file in the [asset manifest](art/asset-manifest.md). Preview: `docs/art/mockups/classes_moves.png`.

- **Sprites:** every class has `res://assets/sprites/heroes/<class_id>/` with the five animations, drawn to the silhouettes in [class visuals](art/class-visuals.md): the Bellringer's bell on a yoke, the Lamplighter's tall pole, the Lockkeeper's crank and sou'wester, the Notary's arcing quill and pooled scroll, the Scrap Shepherd's crook and lamb, the Underwriter's inverted triangle and ledger, and the Half-Drowned's lean and tentacle arm. The objects Moves use are in `res://assets/sprites/summons/` (lamp, tin lamb, rusted lock gate, cheese wheel), and the Dredger (Barnacle 4, heavy Undertow) joins the enemies.
- **Moves:** one effect and one sound per Move, at `res://assets/vfx/moves/<move_id>.tscn` and `res://assets/sfx/moves/<move_id>.wav`, each in its class's element language (steam for the Steam Dash, flame for the Wick Jump, brine for the Lock Swim, ink for Substitution and Drag Under, bronze for the Bellringer, tin for the Shepherd, gold for the Underwriter, cheese for the Affineur). Reach previews in `res://assets/ui/telegraphs/moves/` are Bone and Lamp, so they never look like an intent: chevrons along a path, a ring with ticks on a jump target, arrows and a link between swapped hexes, and a hatched hex where the Move will hit.
- **Guards:** `res://assets/vfx/guards/`, the guard and status icons in `res://assets/ui/icons/`, and their sounds (`sfx/guards/`). Section 8 describes how they read.
- **Drawbacks:** `res://assets/ui/hud/drawback_*.svg`: the card badge, keyword icons for Enrage, Recoil and Corruption, and the aiming tints in section 8.
- Drawbacks add no new signal colour: they reuse Hostile red, the anchor colours, Bone and Ink, and carry their meaning in pattern and shape, so the colour check in section 4.4 still holds.

## 16. Game feel and the First Night

The game-feel rules are in [The First Night](campaign/first-night.md) section 1; this section says where they live and what art and sound goes with them. Every file is listed in the [asset manifest](art/asset-manifest.md). Preview: `docs/art/mockups/first_night.png`.

- **GameFeel layer:** `ui/feel/game_feel.gd` (`GameFeel`) is a node the fight screen creates. It reads the fight's events and drives hit-stop, screen shake and the camera punch, damage numbers, pops and their chains, card, slot and dice juice, kill and room-clear payoff and the five sound priority layers. Every number is in `data/feel/game_feel.tres` (`GameFeelTuning`), one field per value in sections 1.2 to 1.11; change the tuning file, not the code. The screen-shake slider, flash reduction and reduced motion settings scale or turn off shake, flashes, hit-stop and the pop overshoot.
- **Night 1 monsters:** `res://assets/sprites/enemies/brinebloat/` (a small round gas sac with Ferment-green blisters; it swells before it bursts) and `res://assets/sprites/enemies/toll_taker/` (a hunched corrupted toll collector holding a brass toll-pole forward with a lit toll-lamp at its end, so its line attack reads from the pose). The Toll-Taker is drawn 1.2× the standard silhouette, with lifted values, a warm lantern rim light and bright coins, so it stands out on the night canal tiles. Both use the usual canvas and five animations.
- **Old Gloam:** `res://assets/sprites/enemies/old_gloam/` has one SpriteFrames per phase, on a 512 × 592 canvas with the feet at (256, 380). The bell stands on one hex in the canal and leans over its neighbours; `ui/telegraphs/old_gloam/boss_footprint.svg` marks the hex it really holds. Through a torn split in its flank shows its bell heart, which carries the Gloam Bell (section 16.2). Phase 1 (Muffled) is dull bronze, phase 2 (Cracked) is verdigris with a crack and barnacles, phase 3 (Last Peal) is hauled higher out of the water with the ringer's eyes open. The bell body holds still in every animation except `down`, so the heart's clapper stays on its hinge; the motion is in the tentacles, the drowned ringer, the water and the toll rings. In `down` the bell sinks. The boss bar uses `ui/hud/boss_phase_icon_<n>.svg` and a `boss_hp_notch.svg` at 65% and 30%.
- **Boss telegraphs and effects:** the Toll Ring is a marked ring of 6 around a safe centre drawn with a Bone ring and no hatch; the Clapper Swing is an aimed line of 3 with two push chevrons; the Clapper Snap uses the jagged `warning_ring_snap.svg` on its badge; the Undertoll reuses the marked 7-hex flower with `warning_ring_slow_outer.svg`. Phase breaks have their own effects and sounds in `vfx/bosses/` and `sfx/bosses/`: a crack, shards and rising water into phase 2, a surge into phase 3, and gold rings and bubbles as it sinks.
- **Feel effects and sounds:** kill effects by tier in `vfx/feel/` (brine droplets for fodder, a canal splash for standard monsters, a ring of light for elites and bosses, and for a saved citizen black water running out and a faint figure walking home). Stings for each pop, the Answer stamp, drawbacks, rejected presses, kills, the room-clear chord and the low-HP heartbeat are in `sfx/feel/`.
- **Generators:** `tools/art/gen_sprites.py` (the three monsters and Old Gloam's body with its heart, `--only` to redo one), `tools/art/gen_gloam_heart.py` (the heart's clapper, strike flashes, HUD icon and strike sounds), `tools/art/gen_night1.py` (boss and checklist telegraphs, HUD icons, all Night 1 VFX and SFX, the art table) and `tools/art/gen_night1_preview.py` (the preview).

### 16.1 Telegraph readability checklist results

Every telegraph file was checked against the 13 points in [The First Night](campaign/first-night.md#18-telegraph-readability-checklist). The art covers points 1 to 6, 8, 10, 11 and 13; points 7, 9 and 12 are sound and layout rules for the fight screen.

| Check | Result |
|---|---|
| 1 Shape, 11 Zoom | Every bright outline is at least 7 px at 2× over a 12 px Ink band, so it stays 2 px on screen at 0.6× zoom. Summons use 14 px dots. A test checks the stroke widths of every `*_outline.svg`. |
| 2 Anchor by pattern, 3 Colour | Aimed hatch and tether, Marked rune, Summon dots, ally danger double outline. Old Gloam's attacks reuse these anchors and add no new colour. |
| 4 Damage and push | `push_arrow.svg`; the Clapper Swing outline draws its own push chevrons. |
| 5 Order | `order_badge.svg` plus `order_link.svg` for a chained intent. |
| 6 Countdown | `warning_ring_fill.svg` on the badge, `warning_ring_slow_outer.svg` for Slow intents, `warning_ring_snap.svg` for Snap intents, and in the last 0.75 s the pulsing escalation rim and the final ticks (section 35). |
| 8 Subtitle | `ui/icons/offscreen_arrow.svg` for an intent on your hero that is off screen. |
| 10 Enemy-on-enemy hint | `turnabout_hint.svg`, a Brass curling arrow. |
| 13 No juice on top | `GameFeel` fades its numbers, pops and effects to 60% over live telegraph hexes and moves pops off those hexes, so no badge is hidden. |

### 16.2 The Gloam Bell

Old Gloam's off-sync Gloam Bell is read from his body, not from the HUD. A bell heart sits on his body, seen through a torn split in the bronze: a smaller cracked bell, open at the front, with a clapper hanging inside it. The clapper swings from one side to the other once per Gloam period (8/3 of a Bell) and rings when it hits the rim. The swing slows a little near the rim but still hits at about 70 to 80% of its peak speed, then strikes sharply and swings straight back. The motion is driven in code from the Gloam timer's phase; the art only supplies the pieces. Nothing on screen shows a number or countdown for the Gloam Bell. Every file and its placement is in the [asset manifest](art/asset-manifest.md#the-gloam-bell).

| Need | Files | Rules |
|---|---|---|
| Bell heart | Drawn into every Old Gloam frame (`old_gloam`, `old_gloam_phase2`, `old_gloam_phase3`) | The small bell's dark mouth sits behind a Bone keyline and a thick bronze wall, with a sickly bile glow in the cavity that brightens each phase. Bright worn patches on both inner walls mark where the clapper strikes. The hinge pin is on the same pixel in every frame of a phase (`clapper_hinge` in the art table). The heart takes most of the bell's front so it reads from the top-down camera at 0.6× zoom. In `down` a still clapper is drawn in and the separate one is hidden. |
| Clapper | `sprites/enemies/old_gloam/clapper.png` | Bone with an Ink keyline: a ring at the hinge, a tapering shaft and a heavy ball. One image for all phases, at the boss sprite's 2× scale. Its pivot is the top centre, pixel (112, 0) on a 224 × 128 canvas. Code rotates it: 0° hangs straight down, and the rim hits are at −35° and +35° (Godot turns clockwise for positive angles, so +35° is the left rim). |
| Strike flash | `sprites/enemies/old_gloam/clapper_strike_l.tres` and `clapper_strike_r.tres` | A 3-frame flash of about 120 ms, played on each hit: the ball lights up, a white star and sparks burst off the rim and a bright stroke runs along the wall. Drawn for the ball already at the rim, on the same canvas and hinge as the clapper, and never rotated. |
| Off-screen icon | `ui/hud/gloam_clapper_icon.svg` (bell outline, 48 × 48) and `gloam_clapper_icon_clapper.svg` (clapper, 16 × 32) | Shown beside the Bell bar only while Old Gloam is off your screen, swinging in step with the heart. The clapper hangs from its own top centre at the outline's hinge pixel (24, 8) and meets the outline's walls at the same −35° and +35°. Bone on Ink, no text, number or ring; it reads by shape, so it adds no signal colour. |
| Strike sound | `sfx/bosses/old_gloam_clapper_strike.wav`, plus `_l` and `_r` | A cracked, off-key toll: a quarter-tone flat of the city Bell, with a buzzing crack partial, a dry tail and a wet gurgle under it, so it is never mistaken for the Bell. A hard clack starts at sample 0, so the sound lines up with the hit. The left and right variants ring a shade lower and higher, so the ear hears the swing change sides. Sound layer 1 (warning), 3 dB under the Bell toll. |

## 17. Night 1 wiring and music

Every Night 1 intent id and boss phase id in `data/enemies/` has its own art and sound, through one table per night. The [asset manifest](art/asset-manifest.md#night-1-wiring) lists each mapping.

- **Art table:** `data/art/night1_art.tres` (`NightArt`, `ui/fight/night_art.gd`), generated by `tools/art/gen_night1.py`. Intents map to a per-hex telegraph outline and fill, an optional safe-centre file and badge ring, and declare and resolve sounds and effects. Phases map to a sprite set, a HUD icon, a transition effect and sound, a music layer and a sting. Monsters map to surfacing, burst, swell and death effects. A missing entry or file falls back to the generic art, and a test checks that every id in the enemy data resolves to files that exist.
- **Telegraphs:** `res://assets/ui/telegraphs/night1/<intent id>_hex_outline.svg` keeps its anchor's outline and pattern (Aimed or Marked) and adds a small Bone mark low in the hex naming the attack: bubbles for the Brinebloat's bite, a coin for the Toll-Taker's line, a clapper, a jagged burst for the Snap, a bell for the Toll Ring (with sound arcs at full peal) and waves for the Undertoll. The Snap and the Undertoll also get the Snap and Slow badge rings; both Toll Rings draw the Bone safe centre.
- **Effects:** the board draws the table's telegraphs. `NightArtDirector` (`ui/fight/night_art_director.gd`), which the fight screen feeds each event, plays the rest. It swaps Old Gloam's sprite set on each phase change, plays declare and resolve effects (line attacks turned down the line) and adds surfacing (bubbles for a Brinebloat, black water and coins for a Toll-Taker, a dome of water as Old Gloam rises). It also plays Brinebloat swells and bursts, and the boss's death.
- **Music:** `res://assets/music/night1/` holds the four stems (`ambience`, `night`, `boss`, `peal`, OGG Vorbis stereo, 100 s each) and the stings (`sting_cracked`, `sting_last_peal`, `sting_defeated`), all generated by `tools/art/gen_music.py`. `NightMusic` (`ui/audio/night_music.gd`) starts the stems together and keeps them in sync. It fades the boss layer in and out over 2 s, cuts to the ambience for one Bell at a phase break and comes back on a Bell downbeat. It drops to the ambience when the room clears. The tempo and Bell length are constants in both the generator and `NightMusic` (`BPM`, `BELL_SECONDS`): if the Bell changes, change both and regenerate the stems.
- Standard fights without Night 1 monsters play no night music.

## 18. Push and skid paths

When a push, pull, Fall Back or butter skid will move a unit, the board shows the route before it happens: on a monster's telegraph, and in your card's aiming preview. The files are in `res://assets/ui/telegraphs/paths/` (listed in the [asset manifest](art/asset-manifest.md)), generated by `tools/art/gen_night1.py`.

| Variant | Used for | Colour | Pattern |
|---|---|---|---|
| `enemy` | A monster's intent will push, pull or make a unit skid | Aimed orange, the enemy telegraph colour | Long dashes; solid arrowhead |
| `player` | Your card or Move preview while aiming | Signal teal (cool verdigris) | Round dots; open chevron arrowhead |
| `ally_hit` | Any path that lands a hero in harm: pushed into a telegraph, bumped, or friendly fire | Hostile red, the friendly-fire colour (section 8) | Dashes with cross ticks; arrowhead with an Ink notch |

- **Pieces:** `path_step_<variant>` is one hex step from one hex centre to the next (256 px at 2×, pivot at its left end), so a 3-hex push is three rotated steps. `path_arrow_<variant>` sits on the final hex, turned to the last step. `bump_<variant>` is a jagged starburst on the edge where the path stops against a unit, wall or object; the bump damage goes in its round slot as a Label ("+2"). `canal_splash` marks a path that ends in the canal (the unit climbs out and takes 3 damage); `canal_drowned` adds a skull when the unit will drown (core rules section 8).
- **Layering, bottom to top:** tiles, then telegraph fills and outlines, then path steps, then the arrowhead, bump and splash markers, then units, then order badges and numbers. The path never covers a badge or the damage number, and no effect is drawn over it at more than 60% (checklist item 13).
- **Colours and textures for code:** `res://assets/ui/theme/path_overlay_theme.tres` is a Theme with the type `PathOverlay`, generated alongside the SVGs from the same values. Colours: `enemy`, `player`, `ally_hit`, `outline` (Ink), `splash_ring` (Bone) and `splash_water` (canal water). Icons: `step_<variant>`, `arrow_<variant>`, `bump_<variant>`, `canal_splash` and `canal_drowned`. Overlay code reads them with `theme.get_color(&"enemy", &"PathOverlay")` and `theme.get_icon(&"step_enemy", &"PathOverlay")` rather than hard-coding colours or paths. A test checks that each colour matches its SVG.
- **Checklist (first-night.md section 1.8):** each variant carries its meaning in pattern as well as colour (dashes, dots, dash-and-tick; solid, open and notched arrowheads), so they read apart in greyscale (items 1 and 2). It uses only existing signal colours plus Bone and Ink, and the splash uses the canal's own water colour behind a Bone ring, so the colour check in section 4.4 still holds (item 3). The arrowhead shows direction and the bump slot shows damage (item 4). Lines are 9 px over a 16 px Ink band at 2×, so they stay 2 px on screen at 0.6× zoom; a test checks this (item 11). Paths only appear for intents and previews that move a unit, so they add at most one path per intent to the clutter budget (item 12).

## 19. Story panels and class poses

The Night 1 story sequences ([The First Night](campaign/first-night.md) sections 3.1, 3.2 and 3.7) have thirteen painted panels, and every class has a showcase pose. The intro and the boss approach have their own music cues. The [asset manifest](art/asset-manifest.md#story-panels-and-class-poses) lists the files and the lookup.

| Panel | Sequence | Picture |
|---|---|---|
| `panel_01`, `panel_02`, `intro_leviathan`, `panel_03`, `panel_04`, `intro_choir`, `intro_precentor`, `panel_05` | Intro (`night1_intro`), in that order | Lockhaven at dusk from the bell tower; the great Bell and its keeper; a cutaway of the city with the canals running down like veins into the sleeping Leviathan, its eye closed, under the Constant's toll rings; Spawnlings climbing a quay as the canal bulges; the weeping toll collector; grey Choir singers hauling a rooftop belfry's bell off true, its ring wobbling in sickly teal while the Constant rings clean far off; a hooded figure on a cathedral ledge raising a baton against the moon over a street of upturned Choir faces, seen from behind; the bridge where the party stands |
| `panel_06` | Boss approach (`night1_approach`) | The Sunken Steps going down into a dark ring, a bell faint under the water |
| `panel_07` to `panel_10` | Outro (`night1_outro`) | The party hauling the ringer out of the basin; the ringer pointing upriver to the brewery chimneys; a second ring upriver and the hooded watcher on a rooftop; Lamp Quay at dawn-grey, the Scrap Shepherd (her sprite with a patched apron) behind a yard gate of scrap planks, a bedstead, a cartwheel, a cog and a kettle, and her tin lambs bleating round the Stoker's and Kitchen Witch's feet |

- **Panels:** `res://assets/story/night1/panel_NN.png`, 1920 × 1080, generated by `tools/art/gen_story.py`, `panel_10` (the outro's last panel), generated by `tools/art/gen_story_outro.py` with the same scene kit, and the intro's `intro_leviathan`, `intro_choir` and `intro_precentor` (`res://assets/story/night1/intro_<name>.png`), generated by `tools/art/gen_story_intro.py` with the same scene kit. A panel names its painting in `StoryPanelData.art` (`night1/intro_choir`); panels without one use the sequence's numbered files (`AssetLookup.STORY_SEQUENCES`). Each is an SVG scene in the canal-city-at-night palette (ink-blue sky, canal teal, Lamp-gold windows and gas lamps, bronze bells and brass clockwork) under the same paint filter as the sprites (displacement and grain), with a vignette. Monsters and heroes in the panels use the fight sprites' draw functions, so they match the board. The PNGs are quantised to 256 colours with dithering, which the grain hides.
- **The bridge (panel 5):** the panel is the empty bridge, with soft lamp pools where the party stands. The story screen stands the party's class poses on it, so every party sees itself.
- **Poses:** `res://assets/sprites/classes/<class id>/pose.png`, generated by `tools/art/gen_poses.py`. Each pose is the class's sprite design in a held stance at 1.7 times the sprite size, with a warm Lamp rim on the upper left and a soft shadow. The canvas is 512 × 592 with the feet at (256, 464), the sprite canvas and feet anchor doubled. Steam and smoke fade out before the top edge.
- **Intro timing and camera:** every intro panel has its own time (7 to 9 s, 60 s in all) and a slow camera move (zoom between 1.0 and 1.2 and a drifting centre, eased, never showing past the picture's edge); the screen moves the painting and the bridge poses together. The contact sheet `docs/art/mockups/night1_intro.png` (`gen_story_intro.py --sheet`) shows the eight panels in order with their narration, times and moves, and the bridge with a Stoker and a Kitchen Witch on it.
- **Intro music:** `res://assets/music/night1/intro.ogg`, 60.0 s stereo, generated by `tools/art/gen_intro_music.py` from `gen_music.py`'s instruments. It is 12 Bells of 5 s at 96 BPM in D minor, the Night 1 loop's tempo, key and Bell grid: a low bronze toll on D on every Bell downbeat (the Constant); a D1 and A1 drone with a sub rumble breathing on a 10 s swell, full from 15 s (the Leviathan); from 24 s small bells 45 cents sharp, struck off the beat and drifting later each Bell, with a hummed cluster from 34 s, loudest from 39 to 54 s (the Quiet Choir); then on the bridge (54 to 60 s) the Choir drops out and the Night loop's plucked bass and clockwork ticks come in on an A chord, the dominant of the loop's first chord, D minor. Its last Bell is level-matched to the Night 1 night stem (about -22 dB RMS) and it fades over its last 0.6 s. The story screen plays it from the first panel on the Music bus and fades it out over 1 s when the intro ends or is skipped. `AssetLookup.story_music(sequence_id)` returns it for `night1_intro`, and null for any other sequence or a missing file.
- **Outro timing:** the four outro panels stay 10 s each (40 s) and turn by themselves, with no camera move. The contact sheet `docs/art/mockups/night1_outro.png` (`gen_story_outro.py --sheet`) shows them in order with their narration and times.
- **Boss-approach music:** `res://assets/music/night1/approach.ogg`, 25.0 s stereo (5 Bells at 96 BPM in D minor), generated by `tools/art/gen_approach_music.py` from `gen_music.py`'s instruments, under `panel_06`. The Constant's low D toll with the boss stem's cracked, detuned partials, about a quarter of a semitone flat, low-passed as if heard through the canal and sagging in pitch, strikes 0.4 s behind the Bell grid on the first Bell and 0.22 s later each Bell after, with two smeared echoes; under it the intro's Leviathan drone and muffled canal water. On the last Bell the toll comes out of the water onto the beat, a low open brass A swells and the boss stem's toms play their pickup, so the cue ends on the dominant of `boss.ogg`'s first chord on the Bell grid. Its last Bell is level-matched to the night and boss stems together (about -16 dB RMS). The story screen plays it like the intro cue (`AssetLookup.story_music(&"night1_approach")`, null for a missing file) and fades it out when the approach ends.
- **Fallback:** `AssetLookup.story_panel` and `AssetLookup.class_pose` return null for a missing file. The story screen then shows the picture's description in place of the painting and leaves a pose off the bridge. Tests check that every Night 1 panel and every class pose resolves (`test_story_art.gd`) and that the intro is eight timed panels of about 60 s with about 150 words of narration, a camera move each, the bridge last and its 60 s cue (`test_story_intro.gd`), and that the outro ends on `panel_10` with four equal times and the approach cue is whole Bells (`test_story_outro_approach.gd`).
- **Captions** are text on the story screen, never in the pictures.

## 20. Routine tells

Monsters fight in routines ([core rules section 6.6](rules/core-rules.md#66-routines)), and each routine opens with a **tell** so experienced players can recognise it. The brief for every tell (pose and sound) is the Tell column of the [monster roster](rules/monsters.md): 27 in all (Spawnling 2, Brinebloat 2, Drowned Citizen 2, Toll-Taker 3, Lamprey 3, Choir Singer 3, Dredger 3, Bell-Jar Abbess 3, Old Gloam 6).

| Need | Files | Rules |
|---|---|---|
| Tell pose | A `tell_<routine id>` animation in the monster's SpriteFrames, 2 frames, on the usual canvas (the boss canvas for Old Gloam, in the SpriteFrames of the routine's phase) | Played when step 1 is declared and held 0.6 s, then back to idle; replayed on each wind-up step. The tells of one monster must differ in silhouette, not only in detail: up, down, wide, coiled, arms out. Each reads at 0.6× zoom and in greyscale (checklist items 1 and 11). |
| Tell sound | `res://assets/sfx/routines/<routine id>.wav`, 0.3 to 0.6 s, mono | Positioned at the monster, on sound layer 3, Threats ([first-night section 1.10](campaign/first-night.md#110-sound-layering-and-priority)). Because routines start on a Bell, each tell starts one eighth note (0.31 s at 96 BPM) after the Bell toll so the toll never masks it. Tells of one monster differ in rhythm or pitch contour (a rising call against a falling one), not only in pitch, so they can be told apart on small speakers. |
| Caption | `RoutineData.tell_caption` | With subtitles on, a short caption at the monster ("Lamprey coils"), and at the screen edge if the routine's first step covers your hero (checklist item 8). |
| Step pips | `res://assets/ui/telegraphs/routine_pip_{empty,filled}.svg`, `routine_pip_lulled.svg` | Up to 4 Bone pips with an Ink keyline in a row under the order badge, the current step filled; a milk drop replaces the pip of a step delayed by Lulled. Pips never show what the next step is. |
| Quiet steps | `res://assets/ui/telegraphs/quiet_windup_badge.svg`, `quiet_winded_badge.svg` | A quiet step has no hexes, so its badge stands alone over the monster: a coiled spiral for a wind-up, a broken breath curl for Winded, with the Corroded icon beside it. |
| Leap arc | `res://assets/ui/telegraphs/paths/leap_arc_enemy.svg` | A dotted arc in the `enemy` path style (section 18) from the monster to its landing hex, drawn with the leap's marked hexes. |
| Boss routine name | `res://assets/ui/hud/boss_routine_plate.svg` | A small plate under the boss bar showing the routine's name for one Bell when it starts. |

- Routines add no new signal colour: pips, badges and arcs use Bone, Ink and the existing anchor colours, so the colour check in section 4.4 still holds.
- The Codex draws each routine the player has seen as a strip of small hex diagrams, one per step, with the tell's pose and a play button for its sound ([Codex](ui/codex.md#enemies-and-telegraphs)).
- **Files and lookup:** all 27 tells are in place, generated by `tools/art/gen_tells.py`, and listed in the [asset manifest](art/asset-manifest.md#routine-tells). Each pose is the monster's own sprite with its pose curves set for the tell and the whole body squashed, stretched, widened or tipped about the feet, plus a small Bone accent (sound arcs, clicks, ripples, a glint). Frame 0 is the wind-up (0.2 s), frame 1 the held pose (400 ms); the animation plays once. Every pose fits its canvas at 0.8 of normal size or more; a pose that would need more shrinking is redrawn to fit. Each sound is generated in code: clicks, wet noise, bells and tones with a different rhythm or pitch contour per tell. The pips, quiet-step badges, Exposed icon, leap arc and boss routine plate are generated by `tools/art/gen_fuse.py`.
- **Lookup table:** `data/art/routine_tells.tres` (`RoutineTellArt`, `ui/fight/routine_tell_art.gd`) maps each routine id to its monster, SpriteFrames, animation and sound, and names the routine UI pieces. `RoutineTellArt.tell_anim(id)` gives `&""` and `tell_sound(id)` gives null when anything is missing, so the monster stays in idle and the tell is silent. The table also holds the sound delay after the toll (0.3125 s) and the hold time (0.6 s). A test checks that every routine id in the monster roster resolves, and that the held poses of one monster differ from each other and from idle in silhouette.

## 21. Tabletop HUD: table, dice and dice sounds

The bottom of the fight HUD is a workbench seen from above: the hand lies on it and each dice group rolls in its own tray beside the cards (layout and behaviour: `docs/design/ui-table.md`). All files are found through `AssetLookup` at the paths the table HUD loads; the [asset manifest](art/asset-manifest.md#tabletop-hud) lists them. Preview: `docs/art/mockups/tabletop.png`.

| Need | Files | Rules |
|---|---|---|
| Table | `res://assets/ui/hud/table_surface.svg`, 1920 × 320 at 1× | Worn dark walnut planks with brass straps every 480 px, a riveted brass rail along the top edge where the board ends, and faint chalk circles, cup rings and wax drips. Quiet and dark so cards and dice read on it. Painted, then embedded as a JPEG in the SVG (Godot's importer reads it). Seamless left to right, so it can tile past 1920 px or stretch. |
| Dice tray | `res://assets/ui/hud/dice_tray_<group id>.svg`, 240 × 240 at 1×; `dice_tray.svg` without a glyph | A dark green baize well in a riveted brass ring with a faint chalk circle, and a brass tag at the bottom stamped with the pattern glyph of the group's bag (section 24.1), so a tray, its bag and its dice share one symbol. Holds up to four dice at 80 px. The group's name and key prompt are UI labels, not art. |
| Landed face | `res://assets/ui/hud/dice/d6/<face>.svg`, 160 × 160 | The d6 body with the face in its window, upright: flat vector, no filters, crisp at any HUD size. The body is drawn white and tinted to the group's colour, with the group's pattern overlay on top (section 24), so one set of face files serves every bag. Face is the face's symbols joined by `+`, each as `<id>_<count>`: `force_1` to `force_3`, `motion_1` and `motion_2`, `ward_1` and `ward_2`, `spring_1` and `spring_2`, `blank`, and rare faces such as `force_1+hook_1`. Every single-symbol face up to a count of 3 has art, so etched or welded faces still have art; a weld above 3 shows its count as a small number beside one icon. |
| Tumble | `res://assets/ui/hud/dice/d6/tumble_0.png` to `tumble_3.png`, `landed.png` and `frames.tres` (`tumble`: 4 frames, 8 fps, once; `landed`: 1 frame), 160 × 160 at 2× | The material and outline of the section 9 table, painted with the sprite paint filter. The die's centre is the canvas centre in every frame. Tumble frames turn and foreshorten the body, lift it off a smaller shadow and blur its window, so no face can be read mid-roll. `landed.png` is the painted body with an empty window. |
| Face icon | `res://assets/ui/hud/dice/faces/<face>.svg`, 80 × 80 at 2× | The face alone, for Tray faces or on top of `landed.png`, centred on the die. |
| Dice sounds | `res://assets/sfx/dice/<material>_tumble_<1-3>.wav` (0.6 s), `<material>_land_<1-3>.wav` (0.35 s); `res://assets/sfx/dice_tumble.wav` (generic) | Materials (`DiceData.material`): `iron` (Cog, Grapnel), `brass` (Brass, Clockwork, Plain), `copper` (Copper, Fork), `bone` (Witchbone, Poppet), `moonstone` (Moon), `coin` (Bent Coin, Lockpick). The tumble is a run of bounces on wood that get quicker and softer over 0.5 s (the coin also spins down); the landing is one firm knock, a tiny rattle and the material ringing out, played as the face shows. Pick a variant at random per die; several dice landing together get a short stagger (about 30 ms) so they rattle rather than stack. |

- **Faces:** Force is a brass piston, repeated for its count; Motion a teal arrow; Ward a steel shield; Spring a coiled clock spring; Blank a faint dashed ring; rare symbols as in section 9.1. Bright faces carry the thin brass rim. Each has an Ink keyline and a distinct shape, so it reads in greyscale and the instant the die lands.
- **Scale:** tumble frames, `landed.png` and face icons are 2×: draw at `AssetLookup.DIE_ART_SCALE` (0.5). Landed-face SVGs, the table and trays are drawn at whatever size the layout gives them.
- **A roll:** play `die_frames("d6")` `tumble` (0.5 s) while the die hops across its tray, with the material's tumble sound; then show `d6/<face>.svg`, play the landing sound and pop the face into the Tray.
- **Lookups and fallbacks:** `table_surface()` and `dice_face(category, label)` give the table and landed faces; `dice_tray`, `die_frames`, `die_tumble`, `die_body`, `face_icon` and `dice_sound` the rest. `face_art_name(label)` turns a face's symbol list into its file name (`force:1,hook:1` into `force_1+hook_1`). A missing file gives null and the HUD draws its plain shapes and writes the face as text. A group without its own tray gets `dice_tray.svg`; a die category without a material, or a missing sound, plays `dice_tumble.wav` or `dice_land.wav`.
- **Sources:** `tools/art/gen_tabletop.py` (table, trays, dice, faces; `--finish` makes the table seamless and wraps it, `--tres` writes the SpriteFrames), `gen_tabletop_preview.py` (the preview) and `gen_dice_sfx.py` (sounds). `tests/unit/test_tabletop_art.gd` checks that the table loads, that every face of every die type has landed art, that every face label in the dice data has an icon, that every dice group has its own tray and every material its sounds, and that missing files fall back.

## 22. Hero Fuse telegraph

A lit Fuse ([core rules section 5.9](rules/core-rules.md#59-fuse-delayed-effects)) is drawn with its own set of files, in the caster's player colour, so it reads as a hero's promise rather than a monster's threat. The files are in `res://assets/ui/telegraphs/fuse/`, generated by `tools/art/gen_fuse.py`, with a mockup in `docs/art/mockups/fuse_telegraph.png` (top in colour, bottom in greyscale).

| File | Use |
|---|---|
| `fuse_hex_outline`, `fuse_hex_fill` | Per-hex area preview on every hex the Fuse will affect (Set: on its hexes; Carried: around the caster; Clung: around its unit) |
| `fuse_ring_under`, `fuse_ring_fill` | The countdown around the badge: a track and a braided cord fill for a radial `TextureProgressBar` that drains from full to empty over the Fuse, like the Bell bar; no numbers |
| `fuse_spark` | The burning end of the cord, placed on the fill's leading edge |
| `fuse_badge` | The badge in the ring; the caster's shape mark (`icons/player_mark_<mark>`) sits on it |
| `fuse_socket_empty`, `fuse_socket_filled`, `fuse_gutter_spark` | Open sockets as notches on the ring's rim; a guttering spark on an empty charge socket in the last second |
| `fuse_cord` | A Clung Fuse's short cord from the badge to its unit (stretch along x) |
| `fuse_carried_ring` | A Carried Fuse's dashed ring at the caster's feet |

- **Colour:** the files are white over an Ink keyline, and the board tints them with `modulate` set to the caster's player colour, so the white takes the colour and the Ink stays dark. Heroes the Fuse would hurt still get the Hostile red double outline (section 8), drawn on top.
- **Pattern:** the outline is a braided cord (long dash, short dash) and the fill a scatter of small sparks, so a Fuse reads apart from the solid Aimed band, the Marked runes, the Hostile red double outline and Signal teal summons in greyscale and for colour-blind players. No new signal colour is used: the tints are the player ring colours, already checked against telegraph colours in section 4.5.
- **Last second:** the hexes pulse as monster intents do, and `res://assets/sfx/fuse/fuse_hiss.wav` (a rising hiss with crackle, 1.0 s) plays, ending where the effect's own sound starts.
- **Theme:** `res://assets/ui/theme/fuse_telegraph_theme.tres` is a Theme of type `FuseTelegraph`. Colours: `player_1` to `player_6`, `outline` (Ink), `spark` (Lamp) and `ally_hit` (Hostile red). Constants: `final_pulse_ms` and `socket_close_ms` (1000 each). Icons: every file above by its short name (`hex_outline`, `ring_fill` and so on) and `mark_1` to `mark_6`. Code reads them through `AssetLookup.fuse_icon(name)` and `AssetLookup.fuse_colour(slot)`, which give null and white when the theme is missing. A test checks that every piece resolves and that the tints match the table in section 4.5.

## 23. Card frames and card art

Every class has its own card frame, and every card in `data/cards/` has painted art: the Night 1 cards (the starters, Stoker and Kitchen Witch) and the cards of the other eight classes, plus Flash Powder and Second Wind. The [asset manifest](art/asset-manifest.md#card-frames-and-card-art) lists the files. Previews: `docs/art/mockups/card_frames.png` (frames and the Night 1 cards) and `docs/art/mockups/card_art_classes.png` (the other classes' cards in their frames) and `docs/art/mockups/card_art_b.png` (the 14 newer Stoker and Kitchen Witch cards).

| Need | Files | Rules |
|---|---|---|
| Class frame | `res://assets/ui/hud/cards/frame_<class id>.svg`, 300 × 420 (2× of the 150 × 210 card) | Leather in the class's body colour under a brass border with stitching, an inner line in the class's accent colour, the class motif on a brass medallion at the left of the category strip and small at the bottom corners. Crisp SVG, no filters and no text. The art window is a hole through the frame. |
| Card art | `res://assets/ui/hud/cards/art/<card id>.png`, 512 × 360 (2× of the art window) | Painted like the class poses (section 19): the fight sprites' draw functions in held poses, under the same paint filter and Lamp rim, on a canal-night backdrop (ink-blue sky, rooftops with lit windows, a gas lamp, wet cobbles, fog) with a vignette. Effects use the element and signal colours (Steam white, Ward steel, Milk, Cheese and Ferment for the supper, Gaslight amber, Brine teal, Ink indigo, Rust). Each picture shows the card's effect with the class's own prop or summon (lamp, cheese wheel, lock gate, bell, tin lamb, symbol dice and coins, quill and ink, tentacles and brine), in big shapes that read at HUD size and in greyscale. No text in the art. |

Slots, in frame pixels (`AssetLookup.CARD_SLOTS`, scaled with the frame); the HUD writes every label:

| Slot | Rect (x, y, w, h) | Holds |
|---|---|---|
| `cost` | 10, 10, 52, 52 | Cost or gauge need, on a dark gem in a brass setting |
| `name` | 66, 16, 168, 40 | Card name, on a dark plate |
| `cooldown` | 238, 10, 52, 52 | Cooldown seconds, on a clock dial |
| `art` | 22, 66, 256, 180 | The card art, drawn under the frame |
| `category` | 62, 256, 216, 22 | Arts, Rites or Calls, on a strip in the accent colour |
| `text` | 26, 284, 248, 120 | Rules text and sockets, on a dark panel (Bone text, at least 18 px at 1080p) |
| element badges | 236, 228, 48, 48 and 192, 228, 48, 48 (`AssetLookup.CARD_ELEMENT_RECTS`) | The card's element badges, first then second, over the right end of the category strip (section 33) |

- **Class colours** (body, accent) come from the class palettes in [art/class-visuals.md](art/class-visuals.md): Kitchen Witch olive and mustard, Lamplighter steel and amber, Lockkeeper sea-green and rust, Notary indigo and brine green, Bellringer night blue and bronze, Stoker boiler iron and rust, Affineur cellar green and rind gold, Scrap Shepherd rust brown and tin, Underwriter ink and star gold, Half-Drowned indigo and olive. Motifs are each class's signature prop.
- **Night 1 cards:** each class's own deck (core rules 16.3). Stoker: the ten cards on [his page](classes/stoker.md). Kitchen Witch: the ten cards on [her page](classes/kitchen-witch.md). No card is shared between classes, so every card is painted in its class's palette.
- **Other classes' cards:** every keepsake and deck card of the Lamplighter, Affineur, Lockkeeper and Bellringer (open from the start in the [campaign roster](classes/overview.md#campaign-roster)), the Scrap Shepherd (unlocked by winning Night 1), the Underwriter, the Notary of the Deep and the Half-Drowned, and the two cards in no deck (Flash Powder, Second Wind).
- **Fallbacks:** `AssetLookup.card_frame(class_id)` and `card_art(card_id)` return null for a missing file; the HUD then uses `card_category_frame(group)` (the placeholder Arts, Rites or Calls frame, 150 × 210 with its own layout) and leaves the art window dark. A new card added to `data/cards/` without a painting keeps the dark window until its art is made. Subpoena and Witness (Notary of the Deep) are not in `data/cards/` yet and have no art; they get painted art once their data lands.
- **Sources:** `tools/art/gen_cards.py` (frames and art), `gen_cards_b.py` (the 14 Stoker and Kitchen Witch deck cards `gen_cards.py` does not paint, section 30, and the `card_art_b.png` sheet), `gen_cards_classes.py` (the other classes' cards and the `card_art_classes.png` sheet, `--only a,b` redoes single cards, `--sheet` the sheet), `gen_cards_preview.py` (the preview). `tests/unit/test_card_art.gd` checks that every class has a frame with an open art window, every Night 1 card has art, the slots match the generator, and missing files fall back; `tests/unit/test_card_art_classes.gd` checks that every card `gen_cards_classes.py` paints has its file, every card in `data/cards/` has art, and `card_art` returns null for a missing file.

## 24. Dice bags

Each bag is a cloth pouch on the hero's belt, one to three dice each, at most four bags to a hero. A bag and its dice must be traceable to each other at a glance, so every bag has a visual identity of two parts: a **colour** and a **pattern**. The bag's cloth and **every die in it** are drawn in that colour with that pattern, so a die on the table, its faces in the Tray and its bag all match. A class dice group has a colour and pattern too, drawn the same way. Bags 1 to 6 on the belt, in order, answer keys 1 to 6, and the bag's tag shows that number small on a plate.

### 24.1 Colours and patterns

Colours and patterns are chosen separately, so there are 8 × 8 = **64** looks. Any one cue tells two bags apart: the colours are checked for colour-blind players (24.2), and the patterns differ in shape, so they also read in grayscale.

| Colour (id) | Cloth | Hex | Okabe-Ito source |
|---|---|---|---|
| Soot (`soot`) | Charcoal | `#353435` | black |
| Russet (`russet`) | Tanned brown | `#8D4A10` | vermillion |
| Ochre (`ochre`) | Ochre | `#B6710E` | orange |
| Mustard (`mustard`) | Mustard | `#B1AA50` | yellow |
| Moss (`moss`) | Sage green | `#57845B` | bluish green |
| Woad (`woad`) | Faded blue | `#639AB8` | sky blue |
| Prussian (`prussian`) | Deep blue | `#0A4E79` | blue |
| Mulberry (`mulberry`) | Dusty purple | `#835E7B` | reddish purple |

| Pattern (id) | Drawn as | Tag glyph |
|---|---|---|
| Checks (`checks`) | Square checks, two tones | Key |
| Stripes (`stripes`) | Diagonal stripes | Rook |
| Chevrons (`chevrons`) | Stacked chevrons | Crescent |
| Dots (`dots`) | Polka dots | Trefoil |
| Waves (`waves`) | Horizontal waves | Fish |
| Diamonds (`diamonds`) | Diamond lattice | Bell |
| Crosshatch (`crosshatch`) | Fine crosshatch | Anchor |
| Scales (`scales`) | Overlapping scales | Crown |

- The colours are the Okabe-Ito colour-blind-safe hues, darkened and desaturated into dyed canvas and leather tones for the brass and canal look. Patterns are drawn in a lighter tone on dark colours and a darker tone on light ones, so they show in grayscale.
- Each pattern has its own glyph, stamped on the bag's brass tag, as a third cue at small sizes. The same glyph is stamped on the group's dice tray tag (section 21). Glyphs avoid the element icons, the player ring marks and the symbol icons.
- **Assigning looks.** A bag's colour and pattern are stored with it (`BagData.colour`, `BagData.pattern`) and set when the bag joins a loadout: the naming prompt offers the first look, in table order, whose colour **and** pattern both differ from every other dice group the hero carries, and the player can change either part there ([menus](ui/menus.md#naming-a-bag)). A hero's first eight groups can therefore all differ in both parts.
- **In a party.** At the start of a fight the party's dice groups are walked in hero order (class group, then bags in belt order). A group whose look an earlier group already has is shown, for that fight, with the same colour and the next pattern not yet used with it (the next colour if all eight are used). Its stored look does not change. With 64 looks, no two groups in a party of six share a look.
- Class dice groups have default looks in `data/art/dice_bag_art.tres`, keyed by group id; the starter classes (Stoker, Kitchen Witch) and the starter bag differ in both parts. The starter bag is Soot with checks.

### 24.2 Colour check

Checked with the same method as section 4.4 (`tools/art/check_dice_bags.py`, which also renders `docs/art/dice_bag_check.png`: all eight styles, with key numbers 1 to 6 in belt order, as normal, grayscale, deuteranopia, protanopia and tritanopia):

- Colour to colour: smallest ΔE **12.8** under any simulation (Prussian and Mulberry, protanopia), at least **16.5** with normal vision.
- Grayscale: lightness J′ runs Soot 24, Prussian 32, Russet 42, Mulberry 48, Moss 53, Ochre 58, Woad 63, Mustard 71; the smallest gap is **5.0** (Ochre and Woad), so in grayscale the pattern and glyph do most of the work.
- Bag to signal colours (elements, telegraphs, rings): smallest ΔE **5.9** (Ochre and Aimed orange, protanopia); others near are Russet and Ferment (6.0, deuteranopia) and Woad and the Steel blue ring (6.7, tritanopia). Bag colours are muted cloth and edge bands and never fill a hex, an effect or a ring, and signal colours never appear on bags, so the two sets do not share a surface.

Repeat the check whenever a bag colour or a signal colour changes.

### 24.3 Dice of a bag

- **Body:** every die is a d6, and every die in a bag is drawn with the **bag's colour and pattern** on its body, so the dice of one bag look alike and match their pouch. The pattern is clipped to the body outside the face window. The rim keeps an Ink keyline and a thin Bone line so the body reads on the walnut table in every colour.
- **Face window:** plain Bone, so the face's symbols keep their own colours and read on every bag colour. Faces in the Tray keep a band of the group's colour and pattern on their edge.
- **Corner glyph:** the pattern's glyph, small, sits upper left between the face window and the rim.
- **No key number** on dice: the key belongs to the bag, and a die's face shows only its symbols.
- **Between games** a die is shown as a 2 × 3 grid of its six face pictures, framed in the die's bag colour and pattern ([menus](ui/menus.md#naming-a-bag)).

### 24.4 Key numbers

- The bag's key is stamped like the glyph, in Atkinson Hyperlegible Bold, on a recessed plate at the foot of the tag: about 6 px tall on a 64 px bag icon, 12 px on the bag sprite at 1×. The keys are Q, W, E and R in belt order ([core rules 5.5](rules/core-rules.md#55-sockets-dice-modify-cards)); the tag art in the repository stamps the digits 1 to 6, and only 1 to 4 are used.
- It is an overlay (`assets/dice/keys/`), not part of the bag art, because it follows belt order: reordering bags moves the numbers, not the styles.

### 24.5 Wear

Bags and dice have three wear levels. Wear is an overlay drawn over the bag or die body; it stays in the outer band of the shape and never covers the pattern's centre, the tag glyph, the corner glyph or the face.

| Level | Bag | Die |
|---|---|---|
| New | No overlay | No overlay; symbols at full opacity |
| Used | Light scuffs on the outline, a few frayed threads on the ruffle, faint grime at the bottom | A few nicks on the rim; symbols at 90% opacity |
| Battered | More scuffs, a darned patch (stitches only, the pattern shows through), loose threads on the bottom seam, scratches on the tag rim, more grime | More nicks, a chipped corner at the lower right, grime along the rim; symbols at 80% opacity |

### 24.6 Files

All bag and wear art is generated by `tools/art/gen_dice_bags.py` (bag sprites rendered by `render_batch.js`); the files and their sizes are listed in the [asset manifest](art/asset-manifest.md#dice-bags). Bag icons, tags, key numbers, glyphs, patterns and wear overlays are SVG; bag sprites are 2× PNG. A bag or die is drawn as its body tinted to the colour with the pattern overlay on top, so the 64 looks need 8 colours and 8 pattern overlays per body, not 64 sets of art. Every die is a d6, so die patterns share the one d6 body canvas (160 × 160 at 2×, centred), matching the table HUD's dice.

### 24.7 Rarity

A bag's rarity class ([dice 8.5](rules/dice.md#85-rarity-classes)) is drawn on its **tag and drawstring only**. Colour and pattern belong to the player and tell groups apart, so rarity never tints the cloth or the dice. The tag's material and its rivet count carry the class; the rivets make it readable in grayscale and for colour-blind players, and the material makes it read at a glance.

| Class | Tag | Drawstring | Rivets | Reveal sound |
|---|---|---|---|---|
| Hedge | Waxed card, corner punched, string-tied | Plain twine | 1 | Paper flick, one low chime |
| Tinkered | Stamped tin, rolled edge | Waxed cord | 2 | Tin tick, two chimes |
| Hexed | Blackened iron, a hex ring scratched round the glyph | Braided cord with a knot charm | 3 | Iron clink, three chimes, a faint whisper |
| Gilded | Gilt brass, filigree edge | Gold cord | 4 | Brass ring, four chimes, a short flourish |
| Aetherbound | Brass frame round a glass lens with a faint aether glow behind the glyph | Thread that glows faintly | 5 | Glass ring, five chimes, a soft bell toll |
| Eldritch | Black glass in a verdigris frame, the glyph a sigil lit from within, a tiny drowned bell hung below | Tarred cord knotted with witch's knots | 6 | Six chimes sinking in pitch, a deep underwater bell and a low hum |

- Rivets sit along the tag's top edge, evenly spaced, above the glyph and the key-number plate, and never cover either.
- The Aetherbound glow and the Eldritch sigil are the only moving parts: a slow pulse (4 s, Eldritch 6 s) at low strength, off with reduced motion and under the HUD's flash reduction. They use no signal colour (a warm pale gold, as the lamp light, and a cold pale grey-green for the sigil), so the 24.2 check still holds.
- The tag metal also sets the class's text style where the class name is printed (Satchel, bag pool, naming prompt): small caps in the tag's metal tone on Bone, with the rivet count drawn as dots before it.
- **Layers.** The class's drawstring covers the bag's leather drawcord and brass toggle, and its tag covers the brass tag. The bag's glyph is a separate overlay struck in the class's metal: stamped into card, tin and brass, scratched bright into iron, a dark silhouette on the Aetherbound lens and a lit sigil on the Eldritch glass. Draw, bottom to top: bag, drawstring, tag, glow (Aetherbound and Eldritch only), glyph, key number. On the dark tags (Hexed, Eldritch) the key plate is a pale inlay so the brass number reads.

**Reveal.** When a bag is revealed (a reward, or the bag pool's 2 × 3 face grid opening), a short flash plays on the bag with the class's sting. Both rise with rarity, so the class is felt before it is read.

| Class | Flash (one-shot particles on the bag) | Sting length |
|---|---|---|
| Hedge | Soft disc, a puff of dust and card flecks | 0.6 s |
| Tinkered | Disc and ring, tin sparks and a few glints | 0.75 s |
| Hexed | Disc and ring, iron sparks, dark smoke and a faint hex | 0.9 s |
| Gilded | Larger disc and ring, gold sparks and glints | 1.0 s |
| Aetherbound | Bright warm disc and ring, light rays, rising motes and glints | 1.15 s |
| Eldritch | Brightest cold disc and ring, motes drawn in then thrown out, bubbles, glints over a dark murk | 1.2 s |

- The stings follow the table above: each adds a chime and a layer to the class below, and each peaks 1 dB louder (Hedge at −6 dB, Eldritch at −1 dB). The chimes are on D minor pentatonic from D5, the key of the Night music; the Eldritch chimes go down the scale and bend flat as they ring.
- Flash colours are the tag's metal tones, the lamp gold and the sigil grey-green, never a signal colour. With flash reduction the flash can be skipped and the sting kept.

**Files.** All rarity art is generated with the other bag art by `tools/art/gen_dice_bags.py` (`--rarity-only` writes just these files) and listed in the [asset manifest](art/asset-manifest.md#dice-bags):

- `assets/dice/rarity/<class>/`: `tag.svg` (the tag alone, 72 × 120 at 2×: the tag fills the top 72 × 102 like the brass `tag.svg`, so `tag_key_<n>.svg` lines up; the Eldritch bell hangs below), `bag_tag.svg` and `drawstring.svg` (on the bag's 128 × 128 canvas), `tag_glyph_<glyph>.svg` and `bag_glyph_<glyph>.svg` for each of the eight glyphs, and `tag_glow.svg` and `bag_glow.svg` for Aetherbound and Eldritch.
- `assets/vfx/bags/reveal_<class>.tscn` (CPUParticles2D, no scripts; free after 1.5 s) and `assets/sfx/bags/reveal_<class>.wav` (at most 1.2 s).
- The bag reveal and the bag pool read them through `BagRevealArt` (`ui/bag/`), which draws a plain tag with a dot per rivet and stays silent for any file that is missing. Code finds them through `AssetLookup.rarity_tag(class, on_bag)`, `rarity_tag_glyph(class, glyph, on_bag)`, `rarity_drawstring(class)`, `rarity_glow(class, on_bag)`, `bag_reveal_vfx(class)` and `bag_reveal_sting(class)`, keyed by `BagData.rarity`; each gives null for a missing file, and the bag then keeps its brass tag and leather drawcord.

## 25. Answer feedback

When a play is an Answer (core rules 5.3), the fight shows it with two cues besides the ½ stamp on the slot; both are presentation only and read \`ANSWER_TRIGGERED\` and \`Battle.answer_eligible(hero, card)\` without changing the simulation.

- **Bell chime.** \`assets/sfx/feel/answer_chime.wav\` plays with the ½ stamp: 0.36 s, two glass-clean bell strokes (G6 then D7, near-harmonic partials), brighter and higher than the toll and every dice material. It plays on your layer for your hero and on the Party layer for others.
- **Eligible-card glow.** While \`answer_eligible\` is true for a ready card in hand, its slot draws \`assets/ui/hud/answer_glow_edge.png\` (300 × 400 at 2×, a hollow brass frame that fades inward) stretched over the card, pulsing between 25% and 60% alpha every 1.2 s. It stops as soon as the telegraph ends or the card's slot goes on cooldown (the query itself ignores cooldown, so the HUD adds that check). Reduced motion holds the glow at a steady 42%. With no texture the slot draws a Brass outline at the same alpha.

Files are looked up through \`AssetLookup.answer_glow()\` and \`sfx(AssetLookup.ANSWER_CHIME)\`; a missing file gives null and the fallback above. Both are generated by \`tools/art/gen_answer_feedback.py\` (needs numpy and Pillow); the manifest lists them under [Answer feedback](art/asset-manifest.md#answer-feedback).

## 26. Lobby

The multiplayer lobby ([menus](ui/menus.md#lobby)) shows up to six player slots, each with a class portrait, the player's name, ready state and a host mark, over a night canal city. The assets are for the lobby screen, which is wired separately; these are the assets and the `AssetLookup` accessors it uses. The preview `docs/art/mockups/lobby_look.png` shows a sample lobby built from them, and the [asset manifest](art/asset-manifest.md#lobby-look) lists every file. All art is 2× PNG and placeholder vector art, generated by `tools/art/gen_lobby.py` (needs numpy and Pillow, and `node tools/art/render_batch.js` to rasterise).

- **Slot plaques:** `lobby_slot_frame(player_slot)` returns the brass plaque for player slot 1 to 6, 2000 × 208 at 2× (1000 × 104 on screen at 0.5), and the empty plaque for 0 or any other number. Each plaque has a colour band on the left edge in that slot's player colour with the slot's shape mark in a round badge (section 4.5), so players read apart without colour; Steel blue (4) and Berry (6) get a Bone keyline. Next come a round portrait window, a dark name plate, a lamp socket on the right and room for the host mark in the top right corner. The portrait window is a hole through the plaque, so draw the portrait under it. The empty plaque is dim iron with a dashed portrait ring, a dashed name plate and no colour band: the screen writes "Waiting for a player…" on it. `AssetLookup.LOBBY_SLOT_RECTS` gives the portrait, name, lamp and host rectangles in 2× plaque pixels; scale them with the plaque.
- **Portraits:** `class_portrait(class_id)` returns a 256 × 256 square portrait, a head-and-shoulders crop of the class's showcase pose (section 19) on a lamp-lit velvet disc inside a brass ring. For `&""` or a class with no portrait it returns the "random / not picked" portrait, a Bone question mark with a plum witch's hat. Fit it into the portrait rectangle.
- **Ready state:** `ready_lamp(ready)` returns a brass hand lamp, 128 × 176 at 2×: dark glass when not ready, lit with a warm halo and a flame when ready. The lit and unlit lamps differ in brightness and in the flame, not only in colour. Put it in the lamp rectangle, and keep the word "Ready" or "Not ready" beside it.
- **Host mark:** `host_mark()` returns a brass crown with a keyhole, 96 × 72 at 2×, for the host's slot only.
- **Background and panels:** `lobby_background()` is the night canal city behind the lobby, 1920 × 1080: ink-blue sky, stars, a moon, the bell tower and rooftops with lit windows, gas lamps on the quay and canal water. `lobby_panel()` is a 256 × 256 dark panel with a brass frame and corner brackets, used as a nine-patch with `AssetLookup.LOBBY_PANEL_MARGIN` (64 px at 2×) on each side.
- **Sounds:** `sfx(AssetLookup.LOBBY_READY)` is a 0.26 s brass switch click into one short bright bell (A6), played when a player toggles Ready. `sfx(AssetLookup.LOBBY_START)` is a 0.76 s run of three rising handbell strikes (D5, A5, D6), played when the host presses Start. Both are 44.1 kHz 16-bit mono WAV at -3 dBFS peak, and differ from the Bell toll, the Answer chime and the dice sounds.
- **Fallbacks:** every accessor returns null when its file is missing. The screen then draws a brass rectangle for a plaque, an iron rectangle for an empty slot, the class name in place of a portrait, a filled or hollow circle for the lamp, and the word "Host"; a missing sound is silent.


## 27. The Road at Dusk

The Road at Dusk ([onboarding](campaign/onboarding.md), scripts in [campaign/road-at-dusk](campaign/road-at-dusk/README.md)) is each hero's solo walk from work to the meeting spot, walked by the whole party in parallel. This section is the art and sound for its intro cards, the party progress strip, spectating and emotes. The assets are for screens that are wired separately; these are the assets and the `AssetLookup` accessors they use (their code names still say `trial`). The preview `docs/art/mockups/class_trials.png` shows the strip, a spectator view, an intro card, the eight emotes, the pop and the heckle bubble over two enemies, and the [asset manifest](art/asset-manifest.md#road-at-dusk-look) lists every file. All art is 2× PNG, painted and inked in the game's steampunk-witchcraft look by `tools/art/gen_road_dusk_paint.py`: SVG lit by bevel, brushed-brass, verdigris, parchment and velvet filters, then a seeded grain (needs numpy and Pillow, and `node tools/art/render_batch.js` to rasterise; `--only cards,strip,chips,pips,spectator,emotes,bubble,preview` redoes some groups). `tools/art/gen_class_trials.py` makes the emote sounds and the placeholder art; run it first, then the paint pass. Nine-patches get grain only across their stretch (rows for the strip, distance from the edge for the spectator frame), and the bubble's middle is a flat fill, so stretching never smears texture. The class names, taglines and beat titles on the cards are read from the road scripts, so a changed script gives a changed card on the next run.

- **Intro cards:** `trial_intro_card(class_id)` returns a 1920 × 1080 card (960 × 540 on screen) for each of the ten classes: a weathered brass frame (bevelled, brushed, verdigris in the recesses, domed rivets) over an aged parchment sheet (mottling, fibres, foxing, a burnt edge, a filigree corner and a red wax seal with a bell), the class's showcase pose (section 19) on a stone sill in a riveted brass arch hung with lantern-lit velvet, "THE ROAD AT DUSK" and the class name in Cinzel, the class's tagline in quotes as the road script has it, then the heading "ACROSS TOWN" over the five beats of that hero's Across Town, one row each: the beat's number (a star for the final fight), its kind (Dice and Move, Signature card, Trait, Combo, Final fight) and its title from the script. A footer line reads "About 5 minutes - you walk it alone, on your own machine". All text is baked into the picture. A class with no card gives null.
- **Beat pips:** `trial_progress_pip(state)` returns a 32 × 32 pip for `&"done"` (brass disc with a tick), `&"current"` (Bone ring with a lamp-lit core and halo) or `&"upcoming"` (hollow iron ring); any other state gives the upcoming pip. They differ in fill, not only in colour. A chip shows one pip per beat of the road that player is walking ([the scripts](campaign/road-at-dusk/README.md#2-beats)); the pips carry no digits, so the row works for any number of beats. The current pip pulses between 100% and 115% scale and 70% and 100% alpha every 1.2 s; reduced motion holds it steady.
- **Strip:** `trial_strip_frame()` returns the backdrop bar, 256 × 112 at 2×, a nine-patch that stretches sideways only (`AssetLookup.TRIAL_STRIP_MARGIN_X` = 64 px at 2× on each side). It is 56 px tall on screen, sits along the top edge above the HUD and never covers a telegraph. Dark velvet with pile lines and a brushed brass lower edge; brass end brackets with rivets sit in the side margins.
- **Chips:** `trial_chip_frame(player_slot)` returns one player's chip for slot 1 to 6, 624 × 112 at 2× (312 × 56 on screen), so six chips fit across 1920 with gaps: a colour band in that slot's player colour with its shape mark in a round badge at its foot (section 4.5; Steel blue and Berry get a Bone keyline), a round class-icon window (a hole: draw the class icon under it, for example `class_portrait(class_id)`), a name plate, a pip rail, and room for the state word and the watcher eye. `AssetLookup.TRIAL_CHIP_RECTS` gives the icon, name, pips, state and eye rectangles in 2× chip pixels. The screen writes the player's name, the state (Walking, Paused, Arrived, Watching name, Replaying, Disconnected) and the watcher count, and places the pips. `trial_watch_eye()` is the 48 × 32 eye for a walker's chip, drawn in the eye rectangle with the count beside it.
- **Chip look:** a brushed brass rim with a little verdigris round a velvet plate, an enamel colour band with a gloss line, a riveted brass ring round the icon window and recessed wells for the name and the pips.
- **Collapsed chip:** while an intent is live within 2 hexes of the walker's hero the strip shows icons only: `trial_chip_badge(player_slot)` returns a 96 × 96 ring in the player's colour with the shape mark at its lower right and an open centre for the class icon.
- **Finished flourish:** `trial_finished_flourish()` returns a 256 × 128 brass laurel with a star. When a player clears their last beat it pops over their chip, centred on it and drawn at 0.5: the emote pop below for 0.4 s, a 1.2 s hold, then a 0.3 s fade, while the chip's state reads Done and every pip is done.
- **Spectator frame:** `spectator_frame()` returns a 256 × 256 nine-patch border (`AssetLookup.SPECTATOR_FRAME_MARGIN` = 96 px at 2×, so 48 px on screen), stretched over the whole view while a player watches a teammate's road. It is a verdigris "watching glass" band between Ink lines, shaded across its width, with Bone viewfinder brackets and a brass corner plate and rivet at each corner, and a soft Ink fade of at most 42% on the inside that ends inside the margin. The centre is open, so it never dims or covers the arena, a telegraph or the hint card. Verdigris, not brass, so a watcher can tell at a glance that this is read-only. `spectator_banner()` returns the 560 × 96 "Watching" plate with an eye in a brass socket; write the walker's name in `AssetLookup.SPECTATOR_BANNER_TEXT_RECT`. Put it at the top centre, below the strip.
- **Emotes:** `emote(emote_id)` returns a 128 × 128 icon (64 × 64 on screen) for the eight ids in `AssetLookup.EMOTE_IDS`, the order of the wheel: the cheers `bravo` (brass rosette medal), `lovely_answer` (card with a brass tick), `bells_on_your_side` (ringing brass bell) and `clap` (two hands with sparks), then the heckles `butterfingers` (dropped stick of butter), `yawn` (wide mouth and Zs), `rotten_tomato` (splatting tomato) and `wrong_way` (U-turn arrow with a cross). `AssetLookup.EMOTE_LABELS` holds the names as onboarding 4.2 writes them. Cheers sit on a round plum enamel medallion with an engraved sunburst, a beaded brass bezel and a gloss highlight; heckles on a spiked iron badge with canal-green hammered enamel and four rivets, so the two kinds read apart without colour. Each glyph keeps its thick Ink outline and a drop shadow, so it reads at 64 × 64. `emote_is_cheer(emote_id)` tells them apart in code. `emote_ring()` is a white ring: draw it over the icon with its modulate set to the watcher's ring colour (section 4.5), and put the watcher's shape mark beside it if there is room.
- **Heckle bubble:** `heckle_bubble()` returns the 256 × 128 speech bubble (draw at 0.5) for a watcher's line over the enemy they voice ([onboarding 4.3](campaign/onboarding.md#43-enemy-heckles)): a weathered bone fill for dark Ink text (over 7:1 contrast), an iron rim with a canal-green inner line and iron spikes at the four corners, the heckle badge's look, and a short pointer at the lower left. It is a nine-patch: `AssetLookup.HECKLE_BUBBLE_MARGIN` is (88, 40, 40, 62) for left, top, right and bottom in texture pixels. The pointer sits inside the left and bottom margins, so a long line widens the bubble but never the pointer, and the middle is flat. Put `HECKLE_BUBBLE_TIP` (50, 122) just above the enemy's head and the text inside `HECKLE_BUBBLE_CONTENT_MARGIN` (28, 22, 28, 44), with the watcher's ring-colour tag at the top right. Flip it sideways for a bubble on the enemy's left and upside down for one below it. A bubble never covers a telegraph or an intent icon: it moves to the nearest clear side, as onboarding 4.3 says.
- **Emote pop:** an emote appears with a scale punch of 0.4 s: scale 0.4 at 0 s, 1.25 at 0.16 s, 0.94 at 0.28 s and 1.0 at 0.4 s, smooth between the keys; `AssetLookup.emote_pop_scale(t)` gives the scale for t seconds after it appears and `EMOTE_POP_KEYS` holds the keys. The sound starts with the pop. It stays 3 s in all (`EMOTE_SHOW_SECONDS`, onboarding 4.2) and fades over its last 0.3 s. Reduced motion skips the punch and fades in over 0.15 s instead. Emotes stack at the edge of the walker's screen beside the strip, never over the play area.
- **Emote sounds:** `sfx(AssetLookup.EMOTE_BRAVO)`, `EMOTE_LOVELY_ANSWER`, `EMOTE_BELLS_ON_YOUR_SIDE`, `EMOTE_CLAP`, `EMOTE_BUTTERFINGERS`, `EMOTE_YAWN`, `EMOTE_ROTTEN_TOMATO` and `EMOTE_WRONG_WAY` (or `emote_sound(emote_id)` for the name). Each is 44.1 kHz 16-bit mono WAV at -3 dBFS peak and under 0.3 s: two rising brass-horn notes (0.28 s), three quick glassy plucks (0.28 s), a ding-dong of two small bells (0.29 s), three claps (240 ms), a falling slide-whistle and a dull drop (0.29 s), a breathy falling yawn (0.29 s), a wet splat and a drip (240 ms) and two falling buzzer notes (0.27 s). They differ from each other and from the Bell toll, the Answer chime, the dice and card sounds and the lobby sounds. An emote that is hidden by Mute heckles ([onboarding 4.3](campaign/onboarding.md#43-enemy-heckles)) also plays no sound.
- **Heckle bubbles on screen:** `HeckleBubble` draws `heckle_bubble()` at 0.5 as a nine-patch with the margins above, the line in dark ink inside the content margin and the watcher's ring-colour tag (section 4.5) at the top right; a line wraps past 280 px. It shows for 4 s beside the voiced enemy on the first clear side (above, right, left, below), off every telegraph hex and intent glyph; above or below, the pointer sits over the enemy, and the frame is mirrored on the left and turned upside down below. With no clear side it shrinks to a small speech icon. The look is `res://data/art/heckle_bubble_style.tres` (`HeckleBubbleStyle`): the frame texture (empty uses `heckle_bubble()`), its scale, margins and tip, the fallback panel for a missing painting (a pale rounded panel with a dark outline), the icon's frame and optional texture (otherwise "..."), font, size and colour, tag size, wrap width, gap and icon size. Reskinning is an edit of that file or the PNG; no code holds a colour of its own.
- **Fallbacks:** every accessor returns null when its file is missing, and `trial_chip_frame`, `trial_chip_badge` and `emote` also give null for a slot or id they do not know. The screen then draws a brass panel with the class name for a card, a filled, ringed or hollow circle for a pip, a dark bar for the strip, a brass rectangle with a band in the player colour for a chip, a teal outline for the spectator frame, the emote's label for an icon, the word "watching" for the eye and a pale rounded panel with a dark outline for the heckle bubble; a missing sound is silent.

## 28. Projectiles

Projectiles ([core rules 6.7](rules/core-rules.md#67-projectiles), [projectiles](rules/projectiles.md)) are slow shots that cross the board one hex every 2.5 s. A player must read, at a glance and in greyscale, where each one is, which way it faces, the hex it hits next, who it will hit, and when. `tools/art/gen_projectiles.py` makes the bodies, the path pieces and the sounds (Files, at the end of this section); the front hex, impact marker, clash star, edge pointer, effects and shooter tells have no files yet.

**Bodies.** One sprite per `ProjectileData` id, painted at 2× for a 128 px hex, about 56 to 72 px across on screen so it never hides the unit behind it. Each is drawn facing east with a clear front and a trailing smear or wake, so its facing reads when it is rotated to the six directions (rotate at draw time; the bodies are round enough not to need six paintings). Each has a 2-frame idle wobble and a short **lunge** (0.15 s) on each step from one hex to the next, so movement reads as a hop on the rhythm, not a glide.

| Id | Fired by | Look |
|---|---|---|
| `bilge_gob` | Bilge Spitter | A glossy black-green gob of canal sludge with a dripping tail |
| `corpse_light` | Lantern Angler | A pale blue-white wisp with a faint face in it and a curling tail; slightly see-through |
| `round_shot` | Hermit Carronade | A barnacled iron ball trailing smoke; for Chain Shot, two balls joined by a sagging chain that snaps when one is removed |
| `ember` | Lamplighter | A bright gaslight ember with sparks, in a white core that takes the player tint at its rim |
| `clinker` | Stoker | A white-hot clinker of slag, rolling, with a heat shimmer |
| `drift_log` | Lockkeeper | A short waterlogged log with a rope end, rolling end over end |
| `rolling_keg` | Vat-Mother (Night 2) | An iron-hooped oak keg rolling end-on with an Aimed orange and canal-sludge wake; once a hero turns it round it is `rolling_keg_reversed`, with a lamp-lit brass rim, brass hoops and a bright wake of sparks (section 38) |

**Path line.** Chevrons on each hex from the projectile to the end of its range or the first blocker, pointing along its facing, with the bend drawn as a turned chevron. Monster shots use Aimed orange with its diagonal hatch on the chevrons; hero shots are white art tinted to the player colour with their shape mark at the far end, like the Fuse telegraph (section 22). The line is thinner than an intent's tether and fades over its last two hexes, so a crowded board still shows which hexes are areas and which are paths.

**Front hex.** The hex a shot hits next: a filled hex in the path colour with a ring that fills over the 2 s step and pulses in its last 0.5 s. It must stand apart from intent hexes in greyscale: use a solid fill with a bright rim, not a hatch or runes.

**Impact marker.** On the first unit on the path: a crosshair in the path colour, the damage number, and one pip per step left (no digits). Heroes it would hit also get the Hostile red double outline. The marker is the most important piece: test it at 1 to 3 pips over every unit type.

**Clash star.** A small brass four-point star on the hex or hex edge where two paths meet on the same step. While aiming, it is drawn brighter.

**Edge pointer.** A 48 px arrow in the path colour with pips, for a shot outside the view whose path reaches a hero.

**Effects.** Each 0.2 to 0.4 s, drawn in the feel layer:

- **Launch:** a muzzle puff (sludge spray, a flare from the lure, cannon smoke, sparks from the lamp, a shovel scrape of embers, a splash) at the muzzle hex.
- **Hit:** a burst in the shot's material on the unit, plus the usual damage number.
- **Wall or building:** a splat or shatter on the blocker's face.
- **Fizzle:** at the end of its range the shot drops and dissolves (sludge drips, the wisp goes out, the ball thuds and rolls to a stop, the ember dies, the log sinks).
- **Clash:** the big one. Both shots burst into each other with a bright ring and sparks thrown sideways, a 0.1 s screen-shake at the "others" scale for other players' clashes, and the "Shot down!" callout when a hero's shot was one of them. It should be the most satisfying small effect in the fight.
- **Holding:** a short stutter of the body and stripes across the front hex for the grace step.

**Sounds.** 44.1 kHz 16-bit mono WAV at -3 dBFS peak, distinct from the Bell toll, the Answer chime, the dice and the Fuse hiss:

- **Step tick:** a very soft tick on every step, one for all projectiles on that step: low and woody when only monster shots step, higher and glassy when a hero's shot steps. It carries the rhythm (Bell, step, half-Bell, step) and must sit under the music, so it peaks at -15 dBFS, not -3.
- **Front-hex warning:** for a projectile whose next hex holds a hero, a short rising tick in the last 0.5 s, on that hero's layer only.
- **Launch, hit, wall, fizzle** per projectile id, under 0.4 s each.
- **Clash:** a bright double impact with a ring-out, under 0.6 s, played for everyone.

**Shooter tells.** The nine routine tells of the three shooters (Spitter: cheeks balloon, double throat pulse, belly-up roll; Angler: lure swells, lure dims to a pinprick, jaw unhinges; Carronade: ramming a stone, broadside swing, legs dug in) follow section 20: held poses no smaller than 0.8 of full size and a sound each.

**Colour check.** No new signal colour is used: Aimed orange, the player colours, Hostile red and brass are already checked (sections 4.4 and 4.5). The bodies are painted world art and must keep a contrast of at least 3:1 against both cobbles and canal water, and must not use Aimed orange or Signal teal as their main colour, so a shot never reads as a telegraph hex or a summon intent.

**Files.** Every file is listed in the [asset manifest](art/asset-manifest.md#projectiles); `tests/unit/test_projectile_art.gd` checks that each loads, and `docs/art/mockups/projectiles.png` shows every body's frames on cobbles and canal water and a small board in colour and greyscale. Each accessor returns null when its file is missing or the id or piece is unknown; the board then draws a plain dot for the body and a plain line for the path, and a missing sound is silent.

| Need | Files and accessor | Rules |
|---|---|---|
| Body | `res://assets/sprites/projectiles/<id>/<id>_frames.tres` via `AssetLookup.projectile_frames(id)` | 192 × 192 PNG frames at 2× (draw at `PROJECTILE_ART_SCALE`, 0.5), the body's centre at the canvas centre, facing east: rotate the node to the shot's facing. `idle` is the 2-frame wobble (4 fps, loops); `lunge` is 2 frames over 0.15 s, played once on each step. Painted with the card-art paint filter and a soft halo in a light tint of the body's own colour, so each reads on cobbles and canal water. `round_shot_chain` is Chain Shot: two balls one hex apart (192 × 448, the pivot halfway between them) joined by a chain that sags behind them. |
| Ember rim | `res://assets/sprites/projectiles/ember/ember_rim_frames.tres` via `projectile_rim_frames(&"ember")` | The ember's white rim, frame for frame with its body: draw it over the body and modulate it with the player colour. Null for every other id. |
| Path | `res://assets/ui/projectiles/path_<owner>_<piece>.svg` via `projectile_path(hero, piece)` | On the 256 × 296 hex canvas (draw at `HEX_ART_SCALE`), facing east; rotate to the path's direction on that hex. Owner `monster`: Aimed orange chevrons with the diagonal hatch and an Ink keyline. Owner `hero`: white chevrons with an Ink keyline, modulated with the player colour. Pieces: `straight` (two chevrons and a thin spine), `turn_left` and `turn_right` (the path leaves 60° anticlockwise or clockwise of the way it came in, with a turned chevron at the bend), `end` (the last hex: a bar for a monster, a ring for a hero, with the player's `player_mark_<mark>` icon drawn in it). Fade the last two hexes (60% and 30%). |
| Sounds | `res://assets/sfx/projectiles/<id>_<kind>.wav` via `projectile_sound(id, kind)`, kinds `launch`, `hit`, `wall`, `fizzle`; `step_tick_monster` and `step_tick_hero` via `projectile_step_tick(hero)`; `front_warning` via `projectile_front_warning()`; `clash` via `projectile_clash_sound()` | Procedural, fixed seeds. Bilge gob wet sludge, corpse light breathy glass, round shot iron and smoke, ember crackling sparks, clinker scrape, crunch and hiss, drift log hollow wood and water. The front-hex warning is four rising ticks over 0.48 s. |

## 29. Fall Back and fight objectives

Art and sound for Fall Back ([core rules 5.8](rules/core-rules.md#58-drawbacks)) and the fight objectives ([core rules 10.1](rules/core-rules.md#101-fight-objectives)), plus mockups of the Night select map and the bag pool. Everything is generated by `tools/art/gen_objectives.py` (needs numpy and fonttools; `--render` also renders the mockups with `node tools/art/render.js`). The assets are for screens that are wired separately; these are the files and the `AssetLookup` accessors they use. Every file is listed in the [asset manifest](art/asset-manifest.md#fall-back-and-fight-objectives), and `docs/art/mockups/objective_art.png` shows them on a board.

**Fall Back.** A Fall Back is an escape, so nothing in it uses Hostile red.

- **Effect:** `fall_back_vfx()` (`vfx/fall_back/fall_back.tscn`) plays at the start hex when the push resolves: grey dust and grit kicked back from the heel, Bone speed streaks and a thin arc running ahead. `fall_back_land_vfx()` (`fall_back_land.tscn`) is a small dust puff and skid at the landing hex. Both are `CPUParticles2D` with no scripts, last under 0.5 s and face +x: turn the node to the escape direction.
- **Sound:** `fall_back_sound()` (`sfx/fall_back/fall_back.wav`) is 0.38 s: a band-pass whoosh that sweeps up and down, then a heel thump and a dry gritty boot scuff at 0.17 s. 44.1 kHz 16-bit mono WAV at -3 dBFS peak, unlike the Bell toll, card, dice and Answer sounds.
- **Preview:** the path uses the player push pieces of section 18 (`fall_back_path_step()` and `fall_back_path_arrow()`, the `player` variant), one step per hex from the caster. `fall_back_landing()` is the landing ring on the end hex: a white ring with an Ink keyline, four inward ticks and a faint boot print; modulate it with the caster's player colour (section 4.5). When the landing is refused (a live enemy telegraph, a wall, an occupied hex or canal the hero cannot stand in), the preview draws no path and puts `fall_back_landing(true)` on the caster's own hex instead: a dashed white ring with a flat bar, "you stay where you are". A fused Fall Back shows the same pieces on the caster's hero telegraph (section 22).

**Objectives.** The board pieces are Bone, brass and Ink only, solid or dashed and never hatched, runed, dotted or double-outlined, so none can be read as a telegraph anchor (section 4.2) and the colour check in section 4.4 still holds. They draw over the tiles and under telegraph fills, paths and units.

| Objective | Files | How it reads |
|---|---|---|
| Defend, Hold | `building_hex(false)` on each building hex; `building_hp_badge()` with the HP as a Label in `AssetLookup.BUILDING_HP_TEXT_RECT`; `building_hp_bar(false)` and `building_hp_bar(true)` under it; `building_hex(true)` once a hex falls | A solid brass hex band with a rivet at every corner. The badge is a house glyph beside a dark number window (80 × 36 on screen). The bar has segment ticks so a low bar reads by length, and a brass notch at half, which is the Hold line. A fallen hex is dim dashed iron with rubble and Bone cracks. |
| Hold | `hold_zone_hex(true)` and `hold_zone_hex(false)` on each zone hex, `hold_zone_pennant()` once on its middle hex (pole foot at `AssetLookup.HOLD_PENNANT_FOOT`) | A faint brass wash with wide soft stripes rising to the right, under brass dashes. Wide and faint, so it never looks like the Aimed hatch. |
| Protect citizens | `citizen_protect_ring()` at each citizen's feet, `citizen_protect_badge()` over its head (32 × 32 on screen), `citizen_exit_hex()` on the exit | A Bone double ellipse with a lamp glow and three shield studs, unlike a hero's single player-colour ring. The badge is a Bone shield with a walking figure. The exit is an open lamp-lit arch with three chevrons leading in. |
| Destroy | `destroy_target_reticle()` round the target's hex; `destroy_timer_ring(false)`, `destroy_timer_ring(true)` and `destroy_timer_plate()` above the target and on the banner | Four Bone corner brackets with brass crosshair ticks. The timer is a radial `TextureProgressBar` that drains clockwise from the top, with eight ticks on its track; the plate holds a small bell and the Bells left as a Label. |
| Every fight | `objective_banner()` (nine-patch, `AssetLookup.OBJECTIVE_BANNER_MARGIN` = 48 px at 2×) with `objective_icon(id)` in its left margin | One 96 × 96 icon per id in `AssetLookup.OBJECTIVE_IDS`, each its own silhouette on a dark disc with a brass rim: Clear a tentacle struck through, Defend a house and shield, Hold a pennant on a hex, Protect citizens a shield and walking figure, Destroy a crosshair on a cracked bell. The banner text is written by the screen, for example "Defend the Lamp-house" or "Destroy the Tuning Fork · 6 Bells". |

**Fallbacks:** every accessor returns null when its file is missing, and `objective_icon()` also for an id it does not know. The screen then draws a plain hex outline in Brass, the HP as a bare Label, a circle for a ring, the objective's name without an icon, and no Fall Back effect; a missing sound is silent.

**Mockups.** Both are 1920 × 1080, drawn with the theme textures and fonts; names, numbers and bags in them are sample data.

- `docs/art/mockups/night_select.png` (`night_select.html`): the Campaign city map of Lockhaven ([menus](ui/menus.md#play)). Each Night is a district on an inked chart with a brass medallion: a lit medallion with a tick for a cleared Night (replay), a dashed glowing ring for an unlocked one not yet played, and a padlock in fog with "Clear Night N to unlock" for a locked one. The side panel names the selected Night, lists its fights in story order with their objective icons, and says what a clear awards.
- `docs/art/mockups/bag_pool.png` (`bag_pool.html`): the Bag pool before a Night ([menus](ui/menus.md#bag-pool-before-each-night), [dice 8.7](rules/dice.md#87-the-bag-pool)). Tabs by rarity class with each class's tag and rivets, and the Starter bag that never runs out. Each bag shows its bag art, name, class in small caps, tag, cooldown and its dice as 2 × 3 face grids in the bag's colour; a taken bag is greyed with the taker's name. The Loadouts panel gives each hero four slots on keys Q, W, E and R ([the table HUD](design/ui-table.md#keys)), the count out of 4 and the card cooldown slowdown (+10% per bag after the first, [dice 4.2](rules/dice.md#42-how-many-bags)). The face icons in the grids are placeholders until the symbol icons of section 9.1 exist.


## 30. Deck card art, play effects and key caps

Every card on the [Kitchen Witch](classes/kitchen-witch.md) and [Stoker](classes/stoker.md) pages has painted art, a play effect and a play sound, and every key the [UI pages](ui/menus.md) name has a key cap icon. The art comes from `gen_cards.py` (the six cards it already painted) and `gen_cards_b.py` (the other 14, using the draw helpers of `gen_cards_classes.py`); `tools/art/gen_cards_decks.py` makes the play effects, play sounds and key caps (needs numpy and fonttools). The [asset manifest](art/asset-manifest.md#deck-play-effects-and-key-caps) lists every file, and `tests/unit/test_deck_card_art.gd` checks that each one exists and loads.

| Need | Files | Rules |
|---|---|---|
| Card art | `res://assets/ui/hud/cards/art/<card id>.png`, 512 × 360 | Section 23's look: held sprite poses, the paint filter, the Lamp rim, the canal-night backdrop and the vignette, drawn under the class frame (`frame_kitchen_witch.svg`, `frame_stoker.svg`). Each picture shows the card's verb: Packed Lunch a tied bundle with a timer handed to an ally, Boil-Over a cauldron spitting milk onto buttered ground, Second Helping a ladle lifting a die into a bigger bowl, Rennet monsters set in Cheese curd, Bedtime Milk a warm cup and a monster asleep under the moon, Butter Churn a churn in a ring of butter, Soufflé a rising soufflé over its landing ring; Hot Coal in the Pocket a coal glowing in his coat inside burst rings, Shovel a Clinker a white-hot clinker flying at an Enraged monster, Shift Whistle a brass whistle bending Aimed tethers onto him, Tap the Slag a crucible pouring a molten line as he jumps back, Bleed the Line a valve venting into an ally's Ward, Coal Hook a chain hook dragging a monster, Riddle the Grate a grate shaking out ash and rerolled dice. |
| Play effect | `res://assets/vfx/cards/<card id>.tscn` via `AssetLookup.card_play_vfx(card_id)` | One-shot `CPUParticles2D` layers, some with an autoplaying ring or hex glow, no scripts. Instance at the hero's hex when the card is played and free after 1 s. Colours follow the card's element and signal: Milk cream, Cheese yellow, butter, Steam white, embers and slag, Rust, Ward steel; Shift Whistle's ring is Aimed orange and Shovel a Clinker shows a small Hostile red flash for its Enrage. |
| Play sound | `res://assets/sfx/cards/<card id>.wav` via `AssetLookup.card_play_sound(card_id)` | At most 0.6 s, 44.1 kHz 16-bit mono, -1 dBFS peak, synthesised from fixed seeds. Kitchen Witch cards are copper, bubbles, wet splats and soft milk bells; Stoker cards are iron thuds, coal, chain, valves and steam. Play it in place of `sfx/card_play.wav`. |
| Key cap | `res://assets/ui/hud/keys/<key>.svg` via `AssetLookup.key_cap(key)` | 72 px tall at 2× (draw at 0.5): a brass-rimmed dark cap on an iron skirt with the label outlined in Bone from Atkinson Hyperlegible Bold, no filters and no text. Letters and digits are square; Space, Shift, Enter, Tab, Esc and F1 are wider and arrows are drawn shapes. Keys: Space, Q, W, E, R, A, S, D, 1 to 9, Esc, Tab, F1, Enter, Shift and the four arrows. `key_cap` takes the key as written ("Space", "Q", "Esc") or a common alias ("Escape", "Return", "Arrow Up"). |

**Fallbacks:** each accessor returns null when the file is missing; the caller then plays the shared `card_play_flash` effect and `card_play` sound, and writes the key name as a Label in place of the cap. A rebound key with no cap file falls back the same way.

## 31. Card sockets

A selected card shows its sockets as drawn slots ([core rules section 5.5](rules/core-rules.md#55-sockets-dice-modify-cards)). `tools/art/gen_sockets.py` makes every file below; the [asset manifest](art/asset-manifest.md#card-sockets) lists them, `tests/unit/test_socket_art.gd` checks that each one exists and loads, and `docs/art/mockups/card_sockets.png` shows them on the table HUD with a Kitchen Witch and a Stoker card.

**Where they sit.** When a card is selected, a brass **rail** opens along its top edge, its hinges resting on the card's frame, and the card's sockets sit on it in a row, centred on the card: first the sockets the card needs, then the others in the order its rules text names them, then the **rare slot** last, after a small brass divider. Every card has a rare slot. The rail stretches past the card's sides when the row is wider than the card. A socket the card needs carries the **needs badge** on its top right. Nothing is drawn on an unselected card.

| Need | Files | Rules |
|---|---|---|
| Socket | `res://assets/ui/hud/sockets/<type>_<state>.svg`, 112 × 112 at 2× (draw at `AssetLookup.SOCKET_ART_SCALE`, 0.5, so 56 px) | A round riveted brass setting around a dark velvet well, with a bezel ring in the symbol's colour: Force and Spring brass, Motion teal, Ward steel. [Any] has a quartered bezel, one quarter per common symbol, and a compass rose. The rare slot is a claw setting with four Bone set stones and a cut gem. The well shows the symbol engraved, so each type reads by its icon in greyscale. Crisp SVG, no filters and no text. |
| Rail | `res://assets/ui/hud/sockets/rail.svg`, 200 × 72 at 1× | Dark iron bar with brass trim, a leather strip down the middle and a brass end cap at each side with a hinge hanging down to the card. A 9-slice: keep `SOCKET_RAIL_MARGIN` (28 px) on the left and right and stretch the middle. |
| Needs badge | `res://assets/ui/hud/sockets/needs.svg`, 36 × 36 at 2× | A brass ring around plum wax with a Bone mark. Shown until the socket is filled; the card's Fire button stays grey while any needs badge shows. |
| Fill effect | `res://assets/vfx/sockets/socket_fill.tscn` via `AssetLookup.socket_fill_vfx()` | A Lamp flash, brass sparks and a ring pop at the socket's centre, sized for the 56 px socket. One-shot `CPUParticles2D` with an autoplaying ring, no scripts; free it after 0.5 s. |
| Sounds | `res://assets/sfx/sockets/socket_fill.wav` and `socket_reject.wav` via `socket_fill_sfx()` and `socket_reject_sfx()` | At most 0.3 s, 44.1 kHz 16-bit mono, -3 dBFS peak, synthesised from a fixed seed. Fill is a brass latch: a tight click, a small ping and a soft seat. Reject is two dull wooden knocks, the second lower. |

**States.**

- **Empty:** brass rim, the symbol engraved dark into the well.
- **Valid:** a face that fits is hovered, or a dice key would add a face here. The rim brightens, a dashed Lamp halo rings it and the symbol shows bright in its colour with its Ink keyline. The dashes carry the state in greyscale.
- **Invalid:** the hovered face fits nothing here. The rim turns to iron, the bezel dims and a bar crosses the well. No signal colour is used, so it never reads as a threat.
- **Filled:** a Bone plate held by four brass claws covers the well, with a thin line in the socket's colour. The face icon (`res://assets/ui/hud/dice/faces/<face>.svg`, 80 × 80 at 2×) goes on top at `AssetLookup.SOCKET_FACE_RECT` (16, 16, 80, 80 in socket pixels). Clicking a filled socket takes the face back.

**Events.** A face going into a socket plays the fill effect and `socket_fill`. A dice key or a click that adds nothing (the group has no fitting face, every socket is full, or the face fits no socket) plays `socket_reject` and flashes the matching sockets invalid for 0.3 s.

**Lookups and fallbacks:** `AssetLookup.socket(type, state)` takes the type as the file names spell it or as the rules write it (`F`, `[M]`, `Any`, `rare slot`), the engine's `SocketData.Kind` names in lower case (`pips` is `force`, `star` is the rare slot) or a rare symbol's id (`hook`, `fork`, `poppet`, `key` all give the rare slot). `hover`, `lit` and `target` mean `valid`. An unknown type or state, or a missing file, gives null and the HUD draws a plain circle with the socket's letter; `socket_rail()`, `socket_needs_badge()`, `socket_fill_vfx()`, `socket_fill_sfx()` and `socket_reject_sfx()` give null when their file is missing, and the caller draws nothing or stays silent.

## 32. Symbol faces

Every face a symbol die can show has a landed d6 picture. `tools/art/gen_symbol_faces.py` draws one glyph per symbol (the ids in `data/symbols/`) and composes the faces from them; the [asset manifest](art/asset-manifest.md#symbol-faces) lists them, `tests/unit/test_symbol_face_art.gd` checks that every face of every data die, of the starter bag and of the bag generator has a file that loads, and `docs/art/mockups/symbol_faces.png` is the contact sheet (each glyph, its face at HUD sizes, its silhouette and greyscale, sample mixes and a bag grid).

- **Files:** `res://assets/ui/hud/dice/d6/<face file>.svg` and `.png`, 160 × 160 like the other landed d6 faces (section 21). The face file names the face's symbols in rules order (Force, Motion, Ward, Spring, Hook, Fork, Poppet, Key), each as `<id>_<count>`, joined by `+`: `force_2`, `force_1+hook_1`, `motion_1+ward_1+spring_1`. A Blank is `blank`.
- **Which faces:** every face in `data/dice/` and `data/bags/`, and every face the bag generator can build: 1 to 3 common symbols in any mix (`face_count_max` in `data/rules/bag_gen.tres`), with or without one rare symbol at a count of 1. That is 171 files. A welded face past these counts has no file.
- **Layout:** the d6 brass body with a Bone window. The window shows each symbol's glyph once per count, pip style, with the commons first and the rare last: one glyph fills the window, two sit side by side, three sit two over one, four in a square. A bright face (a rare symbol, or 2 or more of one common symbol) has a thin brass rim inside the window.
- **Look:** steampunk metal for the common symbols, witchcraft trinkets for the rare ones. Each glyph is lit from the upper left, has a thick Ink keyline and one bold silhouette unlike any other, plus its own colour accent, so it reads at bag grid size by shape alone and in greyscale. Crisp SVG with gradients only, no filters and no text.
- **Lookup and fallback:** `AssetLookup.symbol_face(face)` takes a face Dictionary (`{"force": 2}`, `{"blank": 1}`) and gives its picture, or null when its file is missing; the caller then writes the face as text. `AssetLookup.symbol_face_file(face)` gives the file name. The bag grids (`BagDiceGrid`) draw their faces through it.

| Id | Name | Glyph | Accent |
|---|---|---|---|
| `force` | Force | Brass piston, rod up, ribbed cylinder | Brass |
| `motion` | Motion | Arrow pointing right with two speed lines | Teal |
| `ward` | Ward | Heater shield with a brass boss and a scratched ward rune | Steel |
| `spring` | Spring | Clock spring, two and a quarter turns on a brass arbor, tail out to the right | Copper |
| `hook` | Hook | Iron grapnel with three tines curling up, a ring and a hemp rope | Iron |
| `fork` | Fork | Tuning fork, prongs up, with two sound arcs each side | Verdigris |
| `poppet` | Poppet | Stitched doll, arms out, cross-stitched eyes, a brass pin through it | Plum |
| `key` | Skeleton Key | Long key on the diagonal with a bone skull bow and a toothed bit | Bone |
| `blank` | Blank | Dashed grey ring around a small brass rivet: an empty face drawn on purpose, so it never reads as missing art | Grey |

## 33. Card element badges

A card shows the elements it hits with as small badges in its frame's corner. `tools/art/gen_element_badges.py` makes them; the [asset manifest](art/asset-manifest.md#card-element-badges) lists them, `tests/unit/test_element_badge_art.gd` checks that every element and every card element has a badge, and `docs/art/mockups/element_badges.png` shows each badge at 2×, 1× and card size, in greyscale, and on cards.

- **Files:** `res://assets/ui/hud/cards/elements/<element id>.svg`, 96 × 96, one per `ElementData` id in `data/elements/`. `AssetLookup.element_badge(element_id)` gives one, or null when it is missing; the card then shows no badge.
- **Which elements:** a card's elements come from its effects (`CardData.effects`, each effect's `element`), in order and without repeats: `AssetLookup.card_elements(card)`. Dice carry no element, so the badges are the only place a card's element shows before it is played.
- **Where:** in the 2× frame pixels of section 23, the first badge at `CARD_ELEMENT_RECTS[0]` (236, 228, 48 × 48), over the right end of the category strip, mirroring the class medallion at its left end; a second element at `CARD_ELEMENT_RECTS[1]` (192, 228), beside it over the art window's lower edge. On a 150 × 210 card a badge is 24 px.
- **Look:** a brass-rimmed coin filled with the element's signature colour (section 4.3), with the element icon cut large in Ink, or in Bone for the three dark elements (Ink, Rust, Ferment), which also get a Bone keyline inside the rim. The icon shape carries the element in greyscale, at 24 px. Crisp SVG with gradients only, no filters and no text.

## 34. Layered pop

The Layered pop of [The First Night](campaign/first-night.md) section 1.5 plays when a third different status lands on one monster: "LAYERED" in Brass over the monster's pip row, each pip flaring in turn with one short rising note, then the layer sting. Statuses never interact ([elements](rules/elements.md)), so layering them is the party's payoff and this is its reward. `tools/art/gen_layered_pop.py` makes the files; the [asset manifest](art/asset-manifest.md#layered-pop) lists them, `tests/unit/test_layered_pop_art.gd` checks that they load, and `docs/art/mockups/layered_pop.png` shows the pop over time on three, four and six statuses and in greyscale.

- **Scene:** `AssetLookup.layered_pop_vfx()` (`res://assets/vfx/layered/layered_pop.tscn`) is a Node2D with no scripts. Its origin is the centre of the monster's first status pip; `Flare0` to `Flare5` sit along +x every `AssetLookup.LAYERED_PIP_SPACING` (24 px at 1×), one per pip: hide the flares past the monster's pip count and set `Word.position.x` to the middle of the row. `Word` is "LAYERED" in Cinzel 700, Brass with an Ink outline, 40 px, 34 px above the row. Its AnimationPlayer plays `pop` once over the pop's 0.9 s life: the word scales up to 1.3× and settles at 1× (section 8), a brass four-point flare (`pip_flare.svg`) bursts on each pip in turn every 0.09 s from 0.08 s, and the word fades out from 0.7 s. Free the node after 0.9 s. The 60 ms hit-stop and the chain growth come from the game-feel layer, not the scene.
- **Notes:** `AssetLookup.layer_status_note(index)` (`res://assets/sfx/layered/layer_status_note_<0..5>.wav`) is the note for the pip at `index`, played as its flare goes off: 0.16 s soft glass mallets rising through D minor (D5, F5, G5, A5, C6, D6), in the Night 1 key (section 11). Null for an index outside 0 to 5.
- **Sting:** `AssetLookup.layer_sting()` (`layer_sting.wav`) is 0.55 s, a bright bell chord on D, played after the last note.
- **Sound rules:** 44.1 kHz 16-bit mono, notes at -6 dBFS peak and the sting at -3 dBFS. Pure partials with no noise and a fade to silence, so they stay clean when chain escalation raises them by up to 3 semitones (first-night.md 1.5).
- **Fallbacks:** each accessor returns null when its file is missing; the pop then shows the plain pop word and is silent.

## 35. Intent readability

Every Night 1 monster and boss intent must read within its warning: who attacks, which hexes and what kind of attack, all by 1.0 s, at 0.6× zoom, in greyscale and with six players' effects on the board. Warnings are at least 2.5 s ([core rules](rules/core-rules.md#23-off-sync-bells-the-gloam-bell)). `tools/art/gen_intent_telegraphs.py` makes the pieces below; `docs/art/mockups/night1_telegraphs.png` shows every intent at 0 s, 1 s and 2.5 s of a 2.5 s warning at 0.6× zoom. Every file is in the [asset manifest](art/asset-manifest.md#intent-readability).

**What the board draws, from the first frame.**

- **Hexes:** the whole area is filled with the anchor's fill (Aimed orange hatch, Marked violet, Summon teal) at 50% from frame 0; the inner fill still grows with the countdown on top. The outline is the NightArt one, except for `brinebloat_belch` and `toll_taker_coin`, Marked areas that had been given an Aimed outline: they use `marked_hex_outline`.
- **Kind:** an attack-kind glyph on every threatened hex. Eight kinds, told apart by shape alone (Bone on an Ink disc, strokes 7 px or more at 2×), so they read in greyscale and for every colour-vision type; the anchor colour stays on the fill and outline. Push and pull glyphs turn to point along the line from the attacker to its far hex.

| Kind | Glyph | Intents |
|---|---|---|
| `strike` | three claw slashes | a plain Aimed hit |
| `push` | double chevron, pointing away from the attacker | an Aimed hit that pushes |
| `pull` | a hook with chevrons pointing back to the attacker | any pull |
| `leap` | an arrow dropping into a landing ring | the monster lands on the area |
| `burst` | an eight-point burst | a Marked area |
| `snap` | a lightning zigzag | a Snap intent |
| `heavy` | a weight with down bars | a Slow intent |
| `expose` | an open eye | an intent that Exposes |

- **Who:** the same glyph floats over the attacker's head (over the bell for Old Gloam). Aimed intents keep their tether; a Marked area gets a dashed link in its anchor colour from the attacker to the area's first hex (not for Old Gloam, the only boss). A step with no hexes shows its routine badge over the monster (`quiet_windup_badge`, or `quiet_winded_badge` for Winded, section 20).
- **Pose:** the monster switches to its wind-up pose for that intent at the declare: frame 0 (anticipation, 0.15 s) then frame 1 held until the intent resolves or is cancelled. Each intent of one monster has its own silhouette (lean forward, rear back, coil low, stretch tall, arms wide), with a Bone accent naming the attack (a swoosh, chevrons, sound arcs, ripples). The Spawnling and Brinebloat, the two weakest silhouettes at 0.6× zoom, are drawn 15% larger in every wind-up with an Ink keyline round the body. Old Gloam's bell body never moves, because its clapper hangs on a fixed hinge; its wind-ups move the tentacles and ringer and add a large Bone accent (a swing arc and chevrons, rings on the water, concentric hush rings, weights, waves, a bolt), one set per phase that uses the intent.

**The last 0.75 s.** The intent escalates: `escalate_rim.svg`, a thick Bone rim over an Ink band, is drawn over every hex and pulses three times (alpha 0.55 to 1.0) while growing to 1.06×; the fill brightens from 50% to 85%. With reduced motion the rim is steady. `sfx/telegraphs/final_ticks.wav` plays three rising ticks at 0, 0.25 and 0.5 s that end on the impact, once per due moment however many monster intents share it, on sound layer 1. It replaces the older 1 s warning sound, which still plays when the ticks file is missing.

**Lookup and fallbacks.** `IntentTelegraphArt` (`ui/fight/intent_telegraph_art.gd`) reads `data/art/intent_telegraphs.tres`: `kind(intent)` (the table's kind, or one derived from the intent's fields for monsters it does not list: no hexes is quiet, then leap, Snap, Slow, pull, Exposes, an Aimed push, any Marked area, else strike), `kind_glyph(kind)`, `escalate_rim()`, `final_ticks()`, `windup(frames_name, intent_id)` (frames name is the SpriteFrames file without `_frames`, so `old_gloam_phase2` for the boss's second phase) and `outline_fix(intent_id)`. Each returns null, `""` or `&""` for a missing entry or file: the board then draws no glyph or rim, the monster keeps its idle pose and the screen plays its older warning. `TelegraphCues` (`ui/fight/telegraph_cues.gd`), created by the fight screen, swaps the wind-up SpriteFrames in on `TELEGRAPH_STARTED` and puts the monster's own back when it has no live intent (unless a boss phase break replaced them first), and plays the ticks. `tests/unit/test_intent_telegraphs.gd` checks that every Night 1 intent has an entry whose kind matches its data, every glyph, the rim, the ticks and all 40 wind-ups load, the wind-ups of one monster differ from idle and from each other (by silhouette, and for Old Gloam by image), the glyph strokes are thick enough, and every accessor gives null when its entry or file is missing.

### 35.1 Audit

Each Night 1 intent, before and after this work: the moment each of who, which hexes and what kind became unambiguous, and whether all three did by 1.0 s. Before, the board drew the outline at frame 0 with the fill growing from 5% of the hex, the damage number and the order badge, a 3 px tether for Aimed intents only, push and pull only in the text label, the Snap and Slow badge rings, nothing at all for a step with no hexes, and the monster stayed idle for the whole warning (the routine tell poses of section 20 were not played by the fight screen). After, every intent with hexes is unambiguous at 0 s, and every quiet step shows its badge at 0 s and its held pose from 0.15 s. 13 of 36 intents read by 1.0 s before; all 36 do now.

| Intent | Monster | Kind | Who (before) | Hexes (before) | Kind read (before) | By 1.0 s (before) | After (all by 1.0 s) |
|---|---|---|---|---|---|---|---|
| `spawnling_bite` | spawnling | strike | 0 s (3 px tether) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `spawnling_pounce_windup` | spawnling | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `spawnling_pounce` | spawnling | leap | never (no link) | 0 s (outline; fill 5%) | never (looks like any Marked hex) | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `citizen_swing` | drowned_citizen | strike | 0 s (3 px tether) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `citizen_backhand` | drowned_citizen | strike | 0 s (3 px tether) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `citizen_clutch` | drowned_citizen | pull | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `citizen_embrace` | drowned_citizen | strike | 0 s (3 px tether) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `brinebloat_bite` | brinebloat | strike | 0 s (3 px tether) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `brinebloat_belch_windup` | brinebloat | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `brinebloat_belch` | brinebloat | burst | never (no link) | 0 s (outline; fill 5%) | 0 s; Aimed outline on a Marked area | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `lamprey_lunge` | lamprey | push | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `lamprey_thrash` | lamprey | burst | never (no link) | 0 s (outline; fill 5%) | 0 s | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `lamprey_leap_windup` | lamprey | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `lamprey_leap` | lamprey | leap | never (no link) | 0 s (outline; fill 5%) | never (looks like any Marked hex) | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `lamprey_lash` | lamprey | pull | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `lamprey_hurl` | lamprey | push | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `choir_dirge` | choir_singer | burst | never (no link) | 0 s (outline; fill 5%) | 0 s | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `choir_echo` | choir_singer | burst | never (no link) | 0 s (outline; fill 5%) | 0 s | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `choir_lure` | choir_singer | pull | never (no link) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `choir_chorus` | choir_singer | burst | never (no link) | 0 s (outline; fill 5%) | 0 s | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `choir_hum` | choir_singer | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `choir_crescendo` | choir_singer | burst | never (no link) | 0 s (outline; fill 5%) | 0 s | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `toll_taker_line` | toll_taker | push | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `toll_taker_coin` | toll_taker | expose | never (no link) | 0 s (outline; fill 5%) | never (Exposed not shown); Aimed outline on a Marked area | no | 0 s: full fill, kind glyph, attacker glyph, dashed link |
| `toll_taker_lamp_windup` | toll_taker | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `toll_taker_lamp` | toll_taker | push | 0 s (3 px tether) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_clapper_swing` | old_gloam | push | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_backswing` | old_gloam | push | 0 s (only boss) | 0 s (outline; fill 5%) | text label only | no | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_toll_ring` | old_gloam | burst | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_hush` | old_gloam | burst | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_winded` | old_gloam | quiet | never | none (no hexes) | never (nothing drawn) | no | 0 s: wind-up badge over the monster and anticipation pose; held pose at 0.15 s |
| `gloam_undertoll` | old_gloam | heavy | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s (Slow ring) | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_backwash` | old_gloam | burst | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_toll_ring_peal` | old_gloam | burst | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_hush_peal` | old_gloam | burst | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s | yes | 0 s: full fill, kind glyph, attacker glyph |
| `gloam_clapper_snap` | old_gloam | snap | 0 s (only boss) | 0 s (outline; fill 5%) | 0 s (Snap ring) | yes | 0 s: full fill, kind glyph, attacker glyph |

## 36. Night 1 audio

A player can tell what is coming with their eyes closed: every Night 1 monster and boss intent has its own wind-up sound, and each class has a hit-confirm for its card hits. All are made by `tools/art/gen_night1_audio.py` (numpy, fixed seeds; `--only a,b` redoes single sounds, `--audit` prints the closest pairs by a spectrum-and-rhythm measure and flags any sound whose escalation is not louder). 44.1 kHz 16-bit mono WAV.

**Wind-ups** (`assets/sfx/windups/<monster>/<intent>.wav`, 2.5 s, peak -12 dBFS):

- **Timing.** The sound starts on the telegraph's first frame and runs until the intent resolves or is cancelled (then a 60 ms fade). The body (0 to 1.75 s) repeats exactly every 0.625 s, one beat at 96 BPM; the last 0.75 s escalates with the overlay (section 35): the pattern at twice the rate, rising 5 semitones, brighter and about 5 dB louder, ending on the hit. `WindupSounds` (`ui/fight/windup_sounds.gd`) keeps the play position at 2.5 s minus the time left, so the escalation starts as the rim does; a longer warning loops the body until 2.5 s remain, a pause holds the sound, and a drift over 0.1 s (game speed, a delayed intent) is corrected by a seek.
- **Mix.** Under the music: -12 dBFS files played 3 dB down, on their own players, outside GameFeel's layers and ducking. At most 8 play at once. Content stays mostly below 1.2 kHz with soft attacks, so it never sounds like the projectile step ticks, `front_warning` or the final ticks (sharp ticks at 1.5 to 2.5 kHz).
- **Pan.** Each sound plays from an `AudioStreamPlayer2D` on the board at the monster (moved with it each frame), with no distance fall-off; the board's viewport listens for 2D audio, so the engine pans it by the monster's place on screen.
- **Kind is the rhythm, monster is the voice.** Each attack kind (the glyph kinds of section 35, plus quiet) has its own rhythm family; each monster has its own register and timbre, so two wind-ups at once stay apart. Two intents of one kind on one monster differ by a rhythm variant and a pitch step.

| Kind | Rhythm family |
|---|---|
| `strike` | Melee: a lurching da-DUM, two hits a beat |
| `push` | Line: four even driving pulses a beat, each flicking up |
| `pull` | Pull: two reversed swells a beat, gliding down, cut short |
| `leap` | Leap: one rising octave sweep a beat |
| `burst` | Area: a sustained tremolo drone that swells each beat |
| `expose` | Mark: three ringing pings a beat (triplets), a fifth up |
| `snap` | Snap: a six-click ratchet creak |
| `heavy` | Heavy: one slow deep thud a beat over a sub drone |
| `quiet` | Quiet: one soft breath a beat, low and dull |

| Monster | Voice | Base pitch |
|---|---|---|
| Spawnling | High chitter: hollow square-ish tone with a fast flutter | 470 Hz |
| Drowned Citizen | Low human groan: buzzy voice with an 'aw' vowel | 147 Hz |
| Brinebloat | Gurgling bass: wobbling sine with bubbly low noise | 88 Hz |
| Lamprey | Wet nasal hiss: hollow reed tone in a hiss of water | 250 Hz |
| Choir Singer | Sung choir 'ah': three beating voices with vibrato | 432 Hz |
| Toll Taker | Brass and coin: inharmonic metal ring | 390 Hz |
| Old Gloam | Great bell: deep hum with bell partials | 65 Hz |

| Intent | Monster | Kind | Variant |
|---|---|---|---|
| `spawnling_bite` | spawnling | strike | base |
| `spawnling_pounce_windup` | spawnling | quiet | base |
| `spawnling_pounce` | spawnling | leap | base |
| `citizen_swing` | drowned citizen | strike | base |
| `citizen_backhand` | drowned citizen | strike | accents swapped, +3 st |
| `citizen_clutch` | drowned citizen | pull | base |
| `citizen_embrace` | drowned citizen | strike | extra off-beat pulse, -3 st |
| `brinebloat_bite` | brinebloat | strike | base |
| `brinebloat_belch_windup` | brinebloat | quiet | base |
| `brinebloat_belch` | brinebloat | burst | 4 tremolo beats a beat |
| `lamprey_lunge` | lamprey | push | base |
| `lamprey_thrash` | lamprey | burst | 4 tremolo beats a beat |
| `lamprey_leap_windup` | lamprey | quiet | base |
| `lamprey_leap` | lamprey | leap | base |
| `lamprey_lash` | lamprey | pull | base |
| `lamprey_hurl` | lamprey | push | accents swapped, +3 st |
| `choir_dirge` | choir singer | burst | 4 tremolo beats a beat; muffled drone |
| `choir_echo` | choir singer | burst | 3 tremolo beats a beat, +3 st; a sung ping with two fading echoes |
| `choir_lure` | choir singer | pull | base |
| `choir_chorus` | choir singer | burst | 6 tremolo beats a beat, -3 st |
| `choir_hum` | choir singer | quiet | base |
| `choir_crescendo` | choir singer | burst | 2 tremolo beats a beat, +5 st; each beat swells from soft to full |
| `toll_taker_line` | toll taker | push | base |
| `toll_taker_coin` | toll taker | expose | base |
| `toll_taker_lamp_windup` | toll taker | quiet | base |
| `toll_taker_lamp` | toll taker | push | accents swapped, +3 st |
| `gloam_clapper_swing` | old gloam | push | base |
| `gloam_backswing` | old gloam | push | accents swapped, +3 st |
| `gloam_toll_ring` | old gloam | burst | 4 tremolo beats a beat; a struck bell once a beat |
| `gloam_hush` | old gloam | burst | 3 tremolo beats a beat, +3 st; muffled drone |
| `gloam_winded` | old gloam | quiet | base |
| `gloam_undertoll` | old gloam | heavy | base |
| `gloam_backwash` | old gloam | burst | 6 tremolo beats a beat, -3 st; a noise wash swelling each beat |
| `gloam_toll_ring_peal` | old gloam | burst | 2 tremolo beats a beat, +5 st; a struck bell peal, three a beat |
| `gloam_hush_peal` | old gloam | burst | 8 tremolo beats a beat, -5 st; muffled drone, two struck bells a beat |
| `gloam_clapper_snap` | old gloam | snap | base |

**Hit-confirms** (`assets/sfx/hit_confirm/<class>.wav`, 0.18 to 0.28 s, peak -6 dBFS). The fight screen plays the hitting hero's class sound on every `DAMAGE` a card deals to a monster (`source_card` set), after the hit sound; your own on your layer, other players' on the quieter Party layer. Each is in the class motif and none uses a monster voice. The Spawnling's voice (470 Hz) and the Bellringer's handbell (E-flat 4) sit below the Layered pop's status notes (D5 to D6), so neither blurs with them: their spectra stay under 0.8 cosine similarity with the nearest note (`test_night1_audio.gd` checks both pairs).

| Class | Sound |
|---|---|
| Stoker | Shovel clank on iron with a puff of steam |
| Kitchen Witch | Ladle bonk on a pot, then a bubble |
| Affineur | Dull rind thwack with a cheese-wire twang |
| Lamplighter | Gas whoomp with a glass tink |
| Lockkeeper | Double latch clack, iron thump, splash of canal water |
| Bellringer | Bronze handbell ding (E-flat 4), short |
| Scrap Shepherd | Tin rattle of three quick clinks on a crook knock |
| Underwriter | Ledger stamp thump, paper snap, soft coin ching |
| Notary Of The Deep | Quill scratch, then an ink plip |
| The Half Drowned | Wet brine slap with a gurgle |

**Lookup and fallbacks.** `AssetLookup.monster_windup_sound(monster_id, intent_id)` and `class_hit_confirm(class_id)` return null for an empty or unknown id or a missing file; the fight is then silent for it (monsters past Night 1 have no wind-up sounds yet). `tests/unit/test_night1_audio.gd` checks that every Night 1 intent has a 2.5 s wind-up whose body repeats every beat, whose last 0.75 s is louder and which peaks at -12 dBFS; that every class has its own hit-confirm under 0.3 s; the null cases; the play-position rule; and that a fight played through the screen starts wind-ups and plays the Stoker hit-confirm.

**Listening test.** Before changing these sounds, listen on headphones and on laptop speakers with the music at its default level: (1) eyes closed, play each monster's wind-ups in random order and name the kind; every kind should be named within the first beat. (2) Play two wind-ups of different monsters at once, panned left and right, and name both monsters. (3) Check the escalation lands with the rim, and that nothing is mistaken for the final ticks or a projectile tick. (4) Play the ten hit-confirms in random order and name the class. Old Gloam's voice sits low (65 Hz with bell partials up to about 440 Hz): on small speakers it is the partials and the struck bells that carry it.

## 37. Menu and combat music, recorded Bell and dice

Recorded music for the menus and fights, four recorded church bells for the Bell and five recorded dice rolls. 44.1 kHz, peaks about -2 dBFS, no clipping. The music tracks are trimmed and crossfaded at the loop point and import with `loop=true`, `loop_offset=0`.

**Music** (`assets/music/`, OGG Vorbis stereo, on the Music bus):

| File | Length | Plays | Track |
|---|---|---|---|
| `menu.ogg` | 122.1 s | Every menu screen, looped | "Oppressive Gloom" |
| `combat_01.ogg` | 83.6 s | Ordinary fights: pulsing and driving | "Darkling" |
| `combat_02.ogg` | 115.7 s | Ordinary fights: a low, tense burn | "Constance" |
| `combat_03.ogg` | 112.9 s | Boss fights and the last tide at a node | "Ossuary 4 - Animate" |

- **MusicController** (`ui/audio/music_controller.gd`) belongs to `MenuApp`. Each time the screen stack changes it asks the top screen that is not an overlay for its `music_mode()`: menu, combat, intense combat, or its own music. The pause menu is an overlay, so the fight's track keeps playing under it.
- **Crossfades.** Two players on the Music bus: the new track fades in over 1.5 s while the old one fades out and then stops. Moving between menus keeps the menu track playing without restarting it.
- **Combat choice.** An ordinary fight plays `combat_01` or `combat_02`, never the same one as the fight before it. A fight with a boss on the board, or the last of several tides at a campaign node, plays `combat_03`.
- **Other music sources.** A fight whose monsters have a Night table with music (the Night 1 stems, `NightMusic`, section 17) and a story sequence with its own cue (section 19) return "own music": the controller fades out within 0.5 s, so two tracks never play together. A story sequence without a cue keeps the menu track. The menu track comes back when the screen closes.
- **Volume.** Everything plays on the Music bus, so the Music slider and mute in Settings apply.

**Bell and dice** (`assets/sfx/`, WAV, 16-bit):

- **Bell.** `bell_toll_01.wav` to `bell_toll_04.wav`: four French church bells, 6.0 s, stereo. Every Bell in a fight (`BELL` event) plays one, picked at random and never the same twice in a row, as a one-shot on the Bell bus (the Bell slider). The title screen and menus never toll; the Bell is heard only in fights.
- **Dice.** `dice_roll_01.wav` to `dice_roll_05.wav`: five recorded rolls, 0.57 to 1.57 s. Every dice roll (the `dice_tumble` sound when a tray starts) plays one, picked at random and never the same twice in a row.
- **Names stay the same.** The fight still records `bell_toll` and `dice_tumble` in `sounds_played`, and GameFeel's sound layers and repeat rules use those names. `SfxVariants` (`ui/audio/sfx_variants.gd`) picks the variant; `AssetLookup.bell_toll_variant(n)` and `dice_roll_variant(n)` return null for a missing file, and then the single `bell_toll.wav` or `dice_tumble.wav` plays.
- **Teardown.** Leaving a fight stops every sound it started (GameFeel's voices, the fight's own players and the night stems) at once.

**Credits**

The in-game Credits screen shows every row of this table with its licence (`tests/unit/test_credits.gd` checks it).

| Assets | Source | Licence |
|---|---|---|
| Dice rolls | Wuzzy and RPG (OpenGameArt.org), Kenney (kenney.nl) | CC0 |
| Church bells | Litlok (Wikimedia Commons), four French church bell recordings, edited | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| Music | "Oppressive Gloom", "Darkling", "Constance" and "Ossuary 4 - Animate" by Kevin MacLeod (incompetech.com) | [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/) |

Tests: `tests/unit/test_music_and_variants.gd` (files and loops, variant picks with no back-to-back repeats, the Bell bus, menu music, crossfades into and out of fights, track choice, yielding to the night stems and story cues, teardown) and `tests/unit/test_menu_smoke.gd` (no Bell on the title screen).

## 38. Night 2: the Brewery Wharves

The art and sound for Night 2 ([nights 2 to 5, section 2](campaign/nights-2-5.md#2-night-2-the-brewery-wharves)). Three generators make it: `tools/art/gen_night2_sprites.py` (monsters, boss, wind-ups, the keg), `tools/art/gen_night2_scenes.py` (tiles, backdrop, Quiet Choir, story panels, mockup) and `tools/art/gen_night2_audio.py` (sounds, wind-up sounds, story cues, combat stems and stings). They follow Night 1's conventions: 2× painted PNG with the sprite paint filter, Lamp rim upper left and teal shadow lower right, Ink keylines. The palette adds the brewery's own colours: cream froth, amber wort, oak and iron hoops, and the Choir's grey. `docs/art/mockups/night2_brewery_wharves.png` shows the arena at fight zoom with every unit, both kegs, four wind-ups and the nine story panels.

**The Vat-Mother** (`assets/sprites/enemies/vat_mother/`, boss canvas 512 × 592, feet at (256, 380), the base of the Great Vat). A towering figure of cream froth rising out of an iron-hooped oak vat. Barrel hoops ring her torso as ribs. The dented brass shift bell hangs in a dark hollow in her chest, with the Choir's verdigris tuning fork clamped to its lip. She has lamp-amber eyes under a cap of foam, a froth arm holding a ladle, and a keg cradled in the other arm. One SpriteFrames per phase:

- `vat_mother`: whole hoops, cream froth.
- `vat_mother_phase2`: one hoop bent outwards, darker froth, wort running from her chest, a sprung stave leaking.
- `vat_mother_phase3`: snapped hoops, sloughing froth, the bell cracked with a bile-green glow, green eyes.

The vat never moves. She bobs, is knocked back and swings her keg arm (attack: the keg rolls out forward). Dying, she sinks into her own vat (`down`) under a lid of froth, clipped at the rim.

**Monsters** (256 × 296, feet at (128, 232), five animations each):

| Id | Kind | Look |
|---|---|---|
| `drayman` | Corrupted citizen | A broad brewery worker in a leather apron and flat cap, black canal water welling at his collar, dark eyes, a hand-cask held over his head; a warm rim on his front so his dark clothes read on the planks |
| `hop_bine` | Canal-born, rooted | A tarred wharf pile in black water with a dark-green vine coiled round it, thorns, hop cones, a crown of tendrils and one hooked tendril that lashes out east to pull; `move` is a sway, `down` uproots it |
| `head_of_froth` | Canal-born | A heap of eldritch beer foam on a puddle of wort, bubbles, two small dark eyes and a gaping mouth |
| `head_of_froth_split` | Canal-born | The half left when it splits: the same foam at a little over half the size, with a torn seam; its wind-up adds an Ink keyline and grows 15% like Night 1's small monsters |

**Wind-ups** (`windups/<frames>_<intent>_{0,1}.png` and `.tres`, as in section 35): frame 0 anticipation, frame 1 held with a Bone accent; `idle` holds frame 1. `AssetLookup.night2_windup(frames, intent)` returns them, and `NIGHT2_WINDUPS` lists them. The intent ids are the monsters' own (`data/enemies/`). The Vat-Mother fights in two phases, Brewing and Boiling Over ([section 2.7](campaign/nights-2-5.md#27-the-vat-mother-and-her-kegs)): Boiling Over is drawn with `vat_mother_phase2` and takes the first phase's poses for its intents, and `vat_mother_phase3` and the `vat_keg_volley`, `vat_froth_surge` and `vat_last_orders` poses are not used yet. The split half is the monster `head_of_froth_split` (the Froth Dollop).

| Frames | Intent | Kind | Accent |
|---|---|---|---|
| `drayman` | `drayman_cask_lob` | leap | Dashed lobbed arc over cover |
| `drayman` | `drayman_shove` | push | Swoosh |
| `hop_bine` | `hop_bine_pull` | pull | Hook and an arrow back towards the bine |
| `hop_bine` | `hop_bine_lash` | strike | Swoosh |
| `head_of_froth` | `froth_slosh` | strike | Swoosh |
| `head_of_froth` | `froth_swell` | burst | Rings round its base |
| `head_of_froth_split` | `froth_spatter` | strike | Small swoosh |
| `vat_mother` | `vat_keg_roll` | push | Roll lines in front of the raised keg |
| `vat_mother` | `vat_ladle_sweep` | strike | Swoosh on the ladle side |
| `vat_mother_phase2` | `vat_keg_volley` | push | Two sets of roll lines |
| `vat_mother_phase2` | `vat_froth_surge` | burst | Rings round the vat |
| `vat_mother_phase3` | `vat_keg_roll` | push | Roll lines |
| `vat_mother_phase3` | `vat_last_orders` | heavy | Rings round the vat and an arc over her head |

**The Rolling Keg** is the projectile id `rolling_keg` (section 28), with the body `rolling_keg_reversed` for a keg a hero has turned round (`AssetLookup.rolling_keg_frames(reversed)`). Both are 192 × 192, centred and facing east: rotate to the keg's facing. The monster keg is dark oak with iron hoops and an Aimed orange and canal-sludge wake. The reversed keg has a lamp-lit brass rim, brass hoops and a bright wake of sparks, and is clearly brighter in greyscale. Its idle wobble turns the staves, so the keg reads as rolling. The keg's launch, hit, wall and fizzle sounds are the usual projectile sounds.

**Tiles** (`assets/tiles/night2/<name>.png`, 256 × 296 hex canvas at 2×, draw at 0.5; `AssetLookup.night2_tile(name)`): `wharf_planks` (the floor), `wort_canal` (canal water with an amber sheen and froth flecks), `barrel_wall` (stacked barrels, an obstacle), `vat_edge` (the Great Vat's oak rim with wort and froth beyond, for the boss's row) and `wort_spill` (spilt hot wort, a hazard with a bright edge).

**Backdrop and the Quiet Choir** (`assets/art/night2/`):

- `backdrop.png`, 1920 × 1080: night sky, malt houses with kiln roofs, chimneys and steam, cranes, and the Great Vat at the centre back under its gantry and shift bell, with the bell rope down into the wort. The lower part is a dark wharf edge that the board covers.
- `quiet_choir_watching.png` and `quiet_choir_turned.png`, 480 × 320 at 2×: three grey-robed figures standing still, mouths stitched into smiles, heads tilted towards the vat; turned, only their backs and hoods show. Draw them at `QUIET_CHOIR_SCALE` (0.5) with `QUIET_CHOIR_ANCHOR` on `QUIET_CHOIR_FEET`, the malt-house ridge on the right. Swap to the turned picture after each room clear (section 2.2 of the campaign doc). They never fight.

**Story panels** (`assets/story/night2/intro_01` to `intro_04` and `outro_01` to `outro_05`, 1920 × 1080, 256 colours, no text). `AssetLookup.night2_story_art(outro, index)` gives the name for `StoryPanelData.art` ("night2/intro_01"), and `night2_story_panel(outro, index)` the texture. The pictures follow the campaign doc's tables: the ringer pointing upriver at dusk; the shift bell over the Great Vat with its rope pulled taut into the wort; the drayman rolling a barrel at nobody, the night shift behind; the Choir on the malt-house roof; the bell hauled from the drained vat with the fork on its lip; the Constant's ring across the sky, askew; the five-stave score signed P; the Half-Drowned with their arm in a sling handing over a ledger page; the underwriter in a waxed coat snapping his ledger shut.

**Sounds** (44.1 kHz 16-bit mono WAV, peak -3 dBFS; `AssetLookup.night2_sound(name)` for the names in `NIGHT2_SOUNDS`):

- **Shift bell and fork.** The shift bell is a dented, flat E-flat with split partials; it rubs against the Constant's D. The Choir's fork hums a hair flat of D4. `bosses/vat_mother_shift_bell` (3.2 s) plays when the bell rings on its own off the beat. `bosses/vat_mother_fork_hum` (2.5 s, four beats) loops under the fight.
- **Kegs.** `bosses/vat_mother_keg_roll` (1.25 s, two beats, loops) plays while a keg is in flight, with eight stave knocks a loop. `bosses/vat_mother_keg_reverse` is the juicy wood-and-brass clank of a hero turning a keg. `bosses/vat_mother_keg_burst` plays when a keg bursts. The short projectile sounds are `rolling_keg_launch`, `_hit`, `_wall` and `_fizzle`.
- **Boss.** `vat_mother_rise` (her entrance), `vat_mother_phase2`, `vat_mother_phase3`, `vat_mother_approach` (sting) and `vat_mother_defeat` (the fork winds down, then the Constant rings clean).
- **Monsters.** `enemies/drayman_cask_lob`, `drayman_cask_land`, `drayman_shove` (shoulder thud and wood/leather scrape), `drayman_surface` (boots and black canal water), `hop_bine_pull`, `hop_bine_lash` (wet thorny whip-crack), `hop_bine_surface` (wet roots onto the wharf), `head_of_froth_split`, `head_of_froth_slosh`, `froth_swell` (viscous foam rising), `froth_spatter` and `head_of_froth_surface` (fermenting foam out of the wort).
- **Ladle.** `bosses/vat_ladle_sweep`: a brass-and-oak ladle through thick wort, with a metallic ring.
- **Wind-ups.** `assets/sfx/windups/<monster>/<intent>.wav`, one per intent above. They follow the section 36 rules: 2.5 s, the body loops every beat, the last 0.75 s escalates, peak -12 dBFS. Each monster has its own voice: the drayman a buzzy grunt, the bine a rustling creak, the froth a fizzing gurgle (an octave up for the split half), and the Vat-Mother the shift bell's deep flat hum.
- **Loops.** `vat_mother_fork_hum` and `vat_mother_keg_roll` import with forward looping (`NIGHT2_LOOPING_SOUNDS`). Every other sound is a one-shot.

**Story cues** (`assets/music/night2/`, OGG Vorbis stereo, 96 BPM in D minor on the 5 s Bell grid, through `AssetLookup.story_music(&"night2_intro")` and `&"night2_approach"`):

- `intro.ogg`, 30 s (6 Bells): the Constant on each Bell and the shift bell striking a little late and flat beside it. Under them are the wharf at night (water on the piles, the vat bubbling, a crane chain creaking) and a string pad. From panel 4 the fork's flat hum joins. The cue ends on A.
- `approach.ogg`, 25 s (5 Bells): the shift bell heard from inside the vat, later each Bell, over the fork's rising hum, with the Constant far off. The last Bell lands on the beat, a low brass A swells and the boss toms play their pickup, as in Night 1's approach.

**Combat music** (`assets/music/night2/`, OGG Vorbis stereo, 96 BPM, through `AssetLookup.night2_music`; `NightMusic` starts the stems together like Night 1):

- Four looping stems of 100 s (20 Bells), same length as Night 1: `ambience` (wort canal, vat bubbles, steam, a crane chain), `night` (wort drone, hop-pluck bass, barrel-hoop ticks, the shift bell on each Bell), `boss` (barrel toms, brass stabs, a flatter shift bell, the fork) and `peal` (Boiling Over: faster froth and bright brass). One shared gain keeps the stacked mix under 0 dBFS. The stems import with `loop=true`.
- Stings, `loop=false`: `phase_sting.ogg` (4 s, Boiling Over) and `boss_defeated.ogg` (5.5 s, the shift bell settling, then the Constant).

**Fallback.** Every accessor returns null for a missing file. Then draw Night 1's tiles, a plain dot or line for a keg, a plain backdrop colour, or stay silent.

Tests: `tests/unit/test_night2_art.gd` covers every animation and canvas size, the three phases, the split half's size, the wind-ups and their sounds, the two kegs (the turned one brighter), the tiles, backdrop and Choir, the panels and cues, the combat stems and stings (length, Bell grid, `.ogg.import` loop flags), looping, and null for missing files. `tests/unit/test_projectile_art.gd` covers the keg with the other projectiles.

## 39. Night 3: the Chancery Cut

The art and sound for Night 3 ([nights 2 to 5, section 3](campaign/nights-2-5.md#3-night-3-the-chancery-cut)). Four generators make it: `tools/art/gen_night3_sprites.py` (monsters, boss, wind-ups), `tools/art/gen_night3_scenes.py` (tiles, backdrop, Indemnity padlock, red-tape tether, story panels, mockup), `tools/art/gen_night3_audio.py` (sounds, wind-up sounds, story cues) and `tools/art/gen_night3_music.py` (combat stems and stings). They follow Night 1 and Night 2 conventions: 2× painted PNG with the sprite paint filter, Lamp rim upper left and teal shadow lower right, Ink keylines. The palette adds the Chancery's own colours: slate and marble, ledger brown, brass, and red tape. `docs/art/mockups/night3_chancery_cut.png` shows the arena at fight zoom with the Auditor, a Witness pair with red tape, the Repossessor, the Galley Press, the Indemnity padlock, wind-ups and the eight story panels.

**The Auditor** (`assets/sprites/enemies/auditor/`, boss canvas 512 × 592, feet at (256, 380)). A tall grey figure in a frock coat on the Exchange trading floor. The Closing Bell hangs in its ribcage. Eight arms, each holding a pen. One SpriteFrames per phase:

- `auditor`: Indemnity / co-signing; whole coat, lamp-amber eyes, the bell still.
- `auditor_phase2`: the Closing Bell ringing inside the ribcage, shutters fallen, harsher bell-glow, Riposte stance.

The figure stands on the floor. It bobs, is knocked back and writes with its pens (attack). Dying, it sinks (`down`) as the bell goes dark.

**Monsters** (256 × 296, feet at (128, 232), five animations each):

| Id | Kind | Look |
|---|---|---|
| `witness_clerk` | Corrupted citizen | A junior clerk in a dark ledger coat and ink-stained cuffs, holding a spool of red tape; two walk in step with the tape between them |
| `repossessor` | Corrupted citizen | A bailiff in a heavy brass-buttoned coat hauling a confiscated lamp-post, an iron seal in the other hand |
| `galley_press` | Object, immovable | A cast-iron printing press with ink rollers and a wet lead type bed; `move` is a mechanical shudder and ink roll, `down` is a jammed, cracked press |

**Wind-ups** (`windups/<frames>_<intent>_{0,1}.png` and `.tres`, as in section 35): frame 0 anticipation, frame 1 held with a Bone accent; `idle` holds frame 1. `AssetLookup.night3_windup(frames, intent)` returns them, and `NIGHT3_WINDUPS` lists them. Gameplay intent ids map onto these art names: `witness_tape` → `witness_tape_line`, `witness_poke` → `witness_blot`, `repossessor_stamp` → `repossessor_swing`, `galley_wet_type` → `galley_press_type_line`, `auditor_row` → `auditor_ledger_row`, `auditor_closing_row` → `auditor_closing_bell`, `auditor_pen_snap` → `auditor_cosign`. The Witness enemy id `witness` loads `witness_clerk` frames.

| Frames | Intent | Kind | Accent |
|---|---|---|---|
| `auditor` | `auditor_ledger_row` | strike | Bone row lines wall to wall |
| `auditor` | `auditor_cosign` | pull | Red tape line |
| `auditor_phase2` | `auditor_ledger_row` | strike | Longer row lines |
| `auditor_phase2` | `auditor_closing_bell` | heavy | Rings round the bell |
| `witness_clerk` | `witness_tape_line` | strike | Red tape line |
| `witness_clerk` | `witness_blot` | burst | Swoosh |
| `repossessor` | `repossessor_foreclose` | heavy | Rings at the feet |
| `repossessor` | `repossessor_swing` | strike | Swoosh on the lamp-post |
| `galley_press` | `galley_press_type_line` | push | Row lines in front of the type bed |

**Tiles** (`assets/tiles/night3/<name>.png`, 256 × 296 hex canvas at 2×, draw at 0.5; `AssetLookup.night3_tile(name)`): `exchange_floor` (slate and marble), `chancery_canal` (straight black canal), `ledger_wall` (ledger stacks and a brass railing, an obstacle) and `counting_house` (counting-house / Exchange building, for Hold fights).

**Backdrop and props** (`assets/art/night3/`):

- `backdrop.png`, 1920 × 1080: counting-houses leaning over the straight black canal, late-lit clerks' windows, the Exchange clock and brass Closing Bell silhouette. The lower part is a dark quay that the board covers.
- `indemnity_padlock.png`, 256 × 256 at 2×: a brass padlock badge for the Auditor's health bar while co-signed (`AssetLookup.night3_art(&"indemnity_padlock")`).
- `red_tape_tether.png`, 512 × 64 at 2×: a tileable, stretchable red-tape ribbon connecting bound units (`AssetLookup.night3_art(&"red_tape_tether")`).

**Story panels** (`assets/story/night3/intro_01` to `intro_04` and `outro_01` to `outro_04`, 1920 × 1080, 256 colours, no text). `AssetLookup.night3_story_art(outro, index)` gives the name for `StoryPanelData.art` ("night3/intro_01"), and `night3_story_panel(outro, index)` the texture. The pictures follow the campaign doc's tables: counting-houses over the black canal; the Exchange floor with the Closing Bell over the clock; two clerks walking in step with red tape; a bailiff carrying off a lamp-post and a front door; the quiet Exchange with the cracked Closing Bell; the ledger with one line circled in red; the Foundry Locks casting a glowing bell; the Notary of the Deep stepping out with her quill.

**Sounds** (44.1 kHz 16-bit mono WAV, peak -3 dBFS; `AssetLookup.night3_sound(name)` for the names in `NIGHT3_SOUNDS`):

- **Boss.** `auditor_rise`, `auditor_phase2`, `auditor_closing_bell`, `auditor_cosign`, `auditor_tape_snap`, `auditor_ledger_row`, `auditor_approach` and `auditor_defeat` (the Closing Bell cracks, then the Constant rings clean).
- **Monsters.** `witness_tape_snap`, `witness_blot`, `witness_surface`, `repossessor_foreclose`, `repossessor_swing`, `repossessor_surface`, `galley_press_roll`, `galley_press_type_line` and `galley_press_surface`.
- **Wind-ups.** `assets/sfx/windups/<monster>/<intent>.wav`, one per intent above. They follow the section 36 rules: 2.5 s, the body loops every beat, the last 0.75 s escalates, peak -12 dBFS. Each monster has its own voice: the clerk a thin paper rustle, the repossessor a low brass-button grunt, the press a mechanical rumble, and the Auditor the Closing Bell's civic hum.

**Story cues** (`assets/music/night3/`, OGG Vorbis stereo, 96 BPM in D minor on the 5 s Bell grid, through `AssetLookup.story_music(&"night3_intro")` and `&"night3_approach"`):

- `intro.ogg`, 30 s (6 Bells): the Constant on each Bell and the Closing Bell striking at the wrong hour. Under them are clerks' paper, the black canal and a string pad. The cue ends on A.
- `approach.ogg`, 25 s (5 Bells): the Closing Bell heard from the trading floor, later each Bell, with the Constant far off. The last Bell lands on the beat, a low brass A swells and the boss toms play their pickup, as in Night 1's and Night 2's approach.

**Combat music** (`assets/music/night3/`, OGG Vorbis stereo, 96 BPM in D Dorian with a minor colour, through `AssetLookup.night3_music`; `NightMusic` starts the stems together like Night 1):

- Four looping stems of 100 s (20 Bells), same length as Night 1: `ambience` (Chancery canal rain, distant counting-house clockwork, wet-ink stone hum), `night` (dry escapement ticks, bowed low strings and harmonium, sparse brass scale chimes), `boss` (the Auditor's march: press-thump percussion, dissonant brass ledger chords, mechanical ostinato) and `peal` (Closing Bell: bell-tower counter-rhythm, driving strings and percussion). One shared gain keeps the stacked mix under 0 dBFS. The stems import with `loop=true`.
- Stings, `loop=false`: `phase_sting.ogg` (4.0 s, brass stamp and Closing Bell swell) and `boss_defeated.ogg` (6.5 s, ledger-seal crack and resolving brass/bell cadence).

**Fight wiring.** `data/art/night3_art.tres` names the telegraph rows and the shipped resolve sounds. District `chancery_cut` maps the shared tiles onto `exchange_floor`, `chancery_canal` and `ledger_wall`; `counting_house` stays available for Hold buildings. The Auditor's Closing Bell phase shares `auditor_phase2_frames.tres`. Combat stems and stings are `assets/music/night3/{ambience,night,boss,peal,phase_sting,boss_defeated}.ogg`. NightMusic plays those stems; a missing stem falls back to Night 1, and a missing sting stays silent.

**Fallback.** Every accessor returns null for a missing file. Then draw Night 1's tiles, a plain backdrop colour, or stay silent.

Tests: `tests/unit/test_night3_art.gd` covers every animation and canvas size, the two phases, the wind-ups and their sounds, the tiles, backdrop and props, the panels and cues, and null for missing files. `tests/unit/test_night3_music.gd` checks that the six combat tracks load through `AssetLookup.night3_music`, that the stems are 100 s and loop, and that the stings are one-shots. `tests/unit/test_night3.gd` covers the gameplay id maps, district tiles and `night3_art.tres` keys.

## 40. Night 4: the Foundry Locks

The art and sound for Night 4 ([nights 2 to 5, section 4](campaign/nights-2-5.md#4-night-4-the-foundry-locks)). Three generators make it: `tools/art/gen_night4_sprites.py` (monsters, boss, wind-ups), `tools/art/gen_night4_scenes.py` (tiles, backdrop, accents, story panels, mockup) and `tools/art/gen_night4_audio.py` (sounds, wind-up sounds, story cues, combat stems and stings). They follow Night 1 and Night 2's conventions: 2× painted PNG with the sprite paint filter, Lamp rim upper left and teal shadow lower right, Ink keylines. The palette adds the foundry's own colours: glowing brass, cracked clay, molten slag, iron and steam. `docs/art/mockups/night4_foundry_locks.png` shows the arena at fight zoom with every unit, both Unrung phases, five wind-ups and the eight story panels.

**The Unrung** (`assets/sprites/enemies/unrung/`, boss canvas 512 × 592, feet at (256, 380), the casting pit). A bell-shaped mass of glowing brass wrapped in a cracked clay mould, with a crane hook above it. It cannot be moved. One SpriteFrames per phase:

- `unrung`: inside the cracked clay Mould, glowing seams, crane hook overhead.
- `unrung_phase2`: mould shattered, quenched and rung brass bell radiating near and far sonic rings, clay shards on the pit rim.

Dying, it cools and cracks in the quench tank (`down`), steam rising off the brass.

**Monsters** (256 × 296, feet at (128, 232), five animations each):

| Id | Kind | Look |
|---|---|---|
| `slag_hauler` | Corrupted citizen | A foundryman hauling a glowing crucible barrow, black eyes, steam rising off him |
| `riveter` | Canal-born | A barnacled creature with a heavy riveting hammer; plates neighbours with a Barnacle shell |
| `kiln_toad` | Canal-born | A steam-swollen toad that blasts every unit around it outward at once |

**Wind-ups** (`windups/<frames>_<intent>_{0,1}.png` and `.tres`, as in section 35): frame 0 anticipation, frame 1 held with a Bone accent; `idle` holds frame 1. `AssetLookup.night4_windup(frames, intent)` returns them, and `NIGHT4_WINDUPS` lists them. The intent ids are art names for the Engineer to adopt or rename: the monsters have no intent data yet.

| Frames | Intent | Kind | Accent |
|---|---|---|---|
| `slag_hauler` | `slag_hauler_charge` | push | Roll lines in front of the barrow |
| `slag_hauler` | `slag_hauler_dump` | burst | Pour arc of slag |
| `riveter` | `riveter_plate` | expose | Swoosh on the hammer |
| `riveter` | `riveter_hammer` | strike | Swoosh |
| `kiln_toad` | `kiln_toad_vent` | burst | Rings round its base |
| `kiln_toad` | `kiln_toad_slam` | heavy | Rings round its base |
| `unrung` | `unrung_mould_pour` | burst | Pour arc and rings round the pit |
| `unrung_phase2` | `unrung_near_ring` | burst | Near sonic rings |
| `unrung_phase2` | `unrung_far_ring` | heavy | Far sonic rings |

**Tiles** (`assets/tiles/night4/<name>.png`, 256 × 296 hex canvas at 2×, draw at 0.5; `AssetLookup.night4_tile(name)`): `foundry_floor` (iron and stone), `steaming_canal` (foundry water with steam), `slag_tile` (glowing molten slag, a hazard), `foundry_wall` (wall and crucible stack, an obstacle) and `lock_gate` (the lock gate, an obstacle).

**Backdrop and accents** (`assets/art/night4/`):

- `backdrop.png`, 1920 × 1080: foundries along a canal of locks, chimneys glowing orange, steam rising from slag-dumped water, and the giant casting pit silhouette. The lower part is a dark foundry floor that the board covers.
- `barnacle_shell.png` and `mould_crack.png`, 128 × 128: the plated-shell overlay and the shattered clay mould accent (`AssetLookup.night4_art(name)`).

**Story panels** (`assets/story/night4/intro_01` to `intro_04` and `outro_01` to `outro_04`, 1920 × 1080, 256 colours, no text). `AssetLookup.night4_story_art(outro, index)` gives the name for `StoryPanelData.art` ("night4/intro_01"), and `night4_story_panel(outro, index)` the texture. The pictures follow the campaign doc's tables: foundries along the locks at dusk; foundrymen hauling crucible barrows with black eyes and steam; barnacled Riveters plating a Lamprey on the lock gates; the house-high mould humming in the casting pit; the Unrung cooled and cracked in the quench tank; the Constant missing a beat; the Precentor and the grey Choir on the tower steps; the Half-Drowned with the hood pulled back, offering the party their hand.

**Sounds** (44.1 kHz 16-bit mono WAV, peak -3 dBFS; `AssetLookup.night4_sound(name)` for the names in `NIGHT4_SOUNDS`):

- **Boss.** `unrung_rise`, `unrung_mould_shatter`, `unrung_phase2`, `unrung_near_ring`, `unrung_far_ring`, `unrung_slag_pour`, `unrung_approach` and `unrung_defeat`.
- **Monsters.** `enemies/slag_hauler_charge`, `slag_hauler_dump`, `slag_hauler_surface`, `riveter_plate`, `riveter_hammer`, `riveter_surface`, `kiln_toad_vent`, `kiln_toad_slam` and `kiln_toad_surface`.
- **Wind-ups.** `assets/sfx/windups/<monster>/<intent>.wav`, one per intent above. They follow the section 36 rules: 2.5 s, the body loops every beat, the last 0.75 s escalates, peak -12 dBFS. Each monster has its own voice: the hauler a foundryman's heave over steam, the riveter a barnacle scrape and iron tick, the toad a steam-swollen croak, and the Unrung a dull D hum inside clay.
- **Loops.** Every Night 4 sound is a one-shot.

**Story cues and combat music** (`assets/music/night4/`, OGG Vorbis stereo, 96 BPM in D minor on the 5 s Bell grid, through `AssetLookup.story_music(&"night4_intro")`, `&"night4_approach"` and `AssetLookup.night4_music(track)`):

- `intro.ogg`, 30 s (6 Bells): foundry night, slag hiss, and the unrung hum under panel 4.
- `approach.ogg`, 25 s (5 Bells): the unrung bell later each Bell, then the pickup.
- Looping combat stems (`loop=true` on import): `ambience.ogg`, `night.ogg`, `boss.ogg`, `peal.ogg`, each 100 s (20 Bells).
- One-shot stings (`loop=false`): `phase_sting.ogg` (4 s) and `boss_defeated.ogg` (5.5 s).

**Fallback.** Every accessor returns null for a missing file. Then draw Night 1's tiles, a plain backdrop colour, or stay silent.

Tests: `tests/unit/test_night4_art.gd` covers every animation and canvas size, the two phases, the wind-ups and their sounds, the tiles, backdrop and accents, the panels and cues, combat stems and stings, and null for missing files.

## 41. Dusk vignette art

Nights 2 to 5 open with a dusk vignette ([onboarding 5](campaign/onboarding.md#5-every-night-opens-at-dusk)): one painted shot per hero in the party, then the party together at that night's meeting spot. `tools/art/gen_dusk_vignettes.py` paints them in the Night 1 and Night 2 story-panel style: 1920 × 1080 PNG, paper grain, Lamp rim upper left, teal and dusk-indigo shadow, Ink keylines, warm dusk-to-night light. Heroes reuse the sprite draw functions so they match the fight.

- **Hero shots** (`assets/art/dusk/hero_<class_id>.png`): one dusk preparation shot per class, shared by every night so any party composition has art. Affineur in the cheese cellar with a brine lantern; Bellringer in the belfry with rope and brass bell; Kitchen Witch at a steaming cauldron by a canal window; Lamplighter lighting a street gaslamp; Lockkeeper at the iron lock wheel; Notary of the Deep with wax seals, quill and damp ledger; Scrap Shepherd with clockwork lambs in a yard; Stoker at an ember-orange firebox; the Half-Drowned stepping up from canal stairs; Underwriter with monocle, ledger and brass stamp under a green-shaded lamp.
- **Together shots** (`assets/art/dusk/night{2,3,4,5}_together.png`): Night 2 the timber wharf at the Brewery Wharves; Night 3 the Chancery Cut under the clerks' lit windows; Night 4 the Foundry Locks under glowing chimneys and steam; Night 5 the foot of the Constant with glowing canals converging.
- **Wiring.** Each `data/dusk/night_<n>.tres` holds all ten class `shots`, that night's `together_shot`, per-class `captions`, and the existing `meeting_spot` line. The vignette screen shows the painting; a missing file still falls back to a plain title card.
- **Mockup.** `docs/art/mockups/dusk_vignettes.png` is the contact sheet.

Tests: `tests/unit/test_dusk_vignette_art.gd` loads every Night 2 to 5 dusk file and checks all ten class shots and the together shot.

## 42. Night 5: the Constant

The art and sound for Night 5 ([nights 2 to 5, section 5](campaign/nights-2-5.md#5-night-5-the-constant)). Three generators make it: `tools/art/gen_night5_sprites.py` (the Precentor, the monsters and the wind-ups), `tools/art/gen_night5_scenes.py` (tiles, backdrop, Tuning Weights, Leviathan eyes, Detune fork, story panels, mockup) and `tools/art/gen_night5_audio.py` (sounds, wind-up sounds, story cues and combat stems). They follow Night 1's and Night 2's conventions: 2× painted PNG with the sprite paint filter, Lamp rim upper left and teal shadow lower right, Ink keylines. The palette is the tower's: grey cassocks, worn stone, boiling moat water, brass and iron. `docs/art/mockups/night5_the_constant.png` shows the tower square at fight zoom with every unit, both Weights, the three eye states, the wind-ups and the eight story panels.

**The Precentor** (`assets/sprites/enemies/precentor/`, boss canvas 512 × 592, feet at (256, 380)). A gaunt man in a grey cassock with a black-water stain spreading from a ruined throat, holding a baton made from a bell clapper. One SpriteFrames per phase:

- `precentor`: conducting with the baton.
- `precentor_phase2`: the Choir's song audible, a rising dark-teal and brass chord aura, boiling moat glow at his feet.
- `precentor_phase3`: the baton cast aside on the stones, singing with his own ruined voice, a wide resonant glow.

He bobs, is knocked back and swings the baton on attack. At 0 HP he kneels and falls silent (`down`): he is brought home, not killed.

**Monsters** (256 × 296, feet at (128, 232), five animations each):

| Id | Kind | Look |
|---|---|---|
| `hush_acolyte` | Corrupted citizen | A Quiet Choir singer in a grey robe, mouth stitched into a smile, a verdigris tuning fork in one hand |
| `leviathan_tendril` | Canal-born, canal-bound | One grey-green finger of the Leviathan rising from the moat; `move` is a surge, `down` sinks it back under the water |

**Wind-ups** (`windups/<frames>_<intent>_{0,1}.png` and `.tres`, as in section 35): frame 0 anticipation, frame 1 held with a Bone accent; `idle` holds frame 1. `AssetLookup.night5_windup(frames, intent)` returns them, and `NIGHT5_WINDUPS` lists them. The intent ids are art names for the Engineer to adopt or rename.

| Frames | Intent | Kind | Accent |
|---|---|---|---|
| `hush_acolyte` | `detune` | expose | Tuning-fork mark |
| `hush_acolyte` | `call_the_deep` | summon | Rings and two summon marks |
| `leviathan_tendril` | `tendril_slam` | heavy | Rings round its base |
| `leviathan_tendril` | `tendril_sweep` | strike | Swoosh |
| `precentor` / phase 2 / phase 3 | `precentor_downbeat` | heavy | Downward baton mark |
| `precentor` / phase 2 / phase 3 | `precentor_detune` | expose | Tuning-fork mark |
| `precentor` / phase 2 / phase 3 | `precentor_choir_chord` | burst | Chord arcs; phase 3 adds rings |

**Tiles** (`assets/tiles/night5/<name>.png`, 256 × 296 hex canvas at 2×, draw at 0.5; `AssetLookup.night5_tile(name)`): `tower_stone` (the floor), `moat_canal` (boiling canal water), `bell_pillar` (a bell-tower pillar, an obstacle) and `tower_parapet` (the tower's parapet, an obstacle).

**Backdrop, Weights, eyes and fork** (`assets/art/night5/`):

- `backdrop.png`, 1920 × 1080: Lockhaven's great Constant bell tower at midnight, glowing canals converging on the moat, Quiet Choir silhouettes on the stairs.
- `brass_weight.png` and `iron_weight.png`: identical silhouette, differing only in metal, hanging still with no swing or glow. A hit on either plays the same clang.
- `leviathan_eye_closed.png`, `leviathan_eye_half.png`, `leviathan_eye_wide.png`: the Slumber meter.
- `detune_fork_icon.png`: the tuning-fork icon for a Detune over the singer and the stave note.

**Story panels** (`assets/story/night5/intro_01` to `intro_04` and `outro_01` to `outro_04`, 1920 × 1080, 256 colours, no text). `AssetLookup.night5_story_art(outro, index)` gives the name for `StoryPanelData.art` ("night5/intro_01"), and `night5_story_panel(outro, index)` the texture. The pictures follow the campaign doc's tables: the city from above with every canal leading to the tower; the great Bell, the keeper slumped at the winding gear, the grey choir on the stairs; the moat heaving with one vast eye half open; the party on the bridge to the tower square; dawn with the Constant swinging and the keeper winding; citizens coming out, the Precentor among them wrapped in a blanket; the moat flat at sunrise with the eye closing; the party on the tower walk as the lamps go out.

**Sounds** (44.1 kHz 16-bit mono WAV, peak -3 dBFS; `AssetLookup.night5_sound(name)` for the names in `NIGHT5_SOUNDS`):

- **Boss.** `precentor_rise`, `precentor_phase2`, `precentor_phase3`, `precentor_downbeat`, `precentor_detune`, `precentor_choir_chord`, `precentor_approach` and `precentor_defeat`. `leviathan_surge` and `leviathan_eye_close`.
- **Monsters.** `hush_acolyte_detune`, `hush_acolyte_call_deep`, `hush_acolyte_surface`, `leviathan_tendril_slam`, `leviathan_tendril_sweep`, `leviathan_tendril_surface`.
- **Weights.** `props/tuning_weight_clang`: the same deep bronze clang for either Weight.
- **Wind-ups.** `assets/sfx/windups/<monster>/<intent>.wav`, one per intent above. They follow the section 36 rules: 2.5 s, the body loops every beat, the last 0.75 s escalates, peak -12 dBFS.

**Music** (`assets/music/night5/`, OGG Vorbis stereo, 96 BPM in D minor on the 5 s Bell grid; `AssetLookup.story_music(&"night5_intro")` and `&"night5_approach"`, and `night5_music(cue)` for the stems):

- `intro.ogg`, 30 s (6 Bells), `loop=false`.
- `approach.ogg`, 25 s (5 Bells), `loop=false`.
- Looping combat stems (`loop=true`): `ambience.ogg`, `night.ogg`, `boss.ogg`, `peal.ogg` (the rising wrong Choir chord under the toll).
- One-shot stings (`loop=false`): `phase_sting.ogg`, `boss_defeated.ogg` (the Constant ringing in time and true, the fullest, warmest bell chord in the game).

**Fallback.** Every accessor returns null for a missing file. Then draw Night 1's tiles, a plain backdrop colour, or stay silent.

Tests: `tests/unit/test_night5_art.gd` covers every animation and canvas size, the three phases, the kneel, the wind-ups and their sounds, the tiles, backdrop, Weights (same silhouette), eyes and fork, the panels and cues, music lengths and loops, and null for missing files.

## 43. Combat juice and screen art

Presentation only: hit-stop, pops, status washes, telegraph urgency and painted menu backdrops. Simulation numbers stay in `core/` and `data/feel/game_feel.tres`. Reduced motion turns hit-stop, knock-bumps, burst particles and camera punch off; screen shake still follows the shake setting. Flash reduction skips the phase vignette.

**Hit-stop and impact.** `CombatJuice` weights sit beside the locked feel table: standard 30 ms, heavy 50 ms, crit 60 ms, friendly-fire 40 ms, collision 50 ms, boss phase 80 ms. A hit knocks the `UnitView` along the blow, squashes then stretches, and draws a radial ring with ink-outlined sparks. Reduced motion keeps the unit still.

**Combo pops.** Floating labels use Cinzel with an Ink outline and a scale-in from 0.55. Stacked pops rise by `font_size * 1.2` from y = -200 so they do not overlap. Copy: `COMBO xN` after two hero hits inside 1400 ms, `MISFIRE!` on hero friendly fire, `COLLISION!` on bump or skid hits, `GUARD N` when Ward or a shell absorbs, `DICE HIT` when a dealt bonus lands, and the status display name on application.

**Status and element cues.** Affected hexes and units carry a painterly wash plus a family mark (never colour alone): Cheese wedge, Milk droplet, Broth bubble, Brine crystal, Tallow drip, Steam puff, Soot blot, Bell-Resonance ring, Hold pennant, Indemnity seal, Detune fork. Hold fights also mark standing building hexes with the Hold pennant. Headless and `AssetLookup.enabled == false` still draw the wash and mark.

**Telegraphs.** Hex fill and outline brighten with the existing 0.75 s escalation. A second urgency window starts at 1.0 s left: fill pulses and aimed lines thicken. Aimed intents draw an Ink-backed aim line and arrowhead; cone intents add side guides. A telegraph hex that holds a hero gets a Hostile outline; a hex that holds another enemy (friendly-fire opportunity) gets a Lamp outline and ring.

**Boss phase flair.** All five bosses (Old Gloam, Vat-Mother, the Auditor, the Unrung, the Precentor) share the same beat: 80 ms hit-stop, tier 3 shake, radial shockwave, gaslamp vignette pulse, a banner with the phase name and boss name, and a frame-swap pop on the boss view.

**Screen paintings** (`assets/art/screens/`, 1920 × 1080 backdrops; banners are transparent PNGs). Every accessor returns null when the file is missing or `AssetLookup.enabled` is false; the title keeps its layered SVG, and menus keep the plain panel.

| File | Used for |
|---|---|
| `title_backdrop.png` | Title: Lockhaven canals at night, the great Bell tower, gaslamps, rising canal mist. `AssetLookup.title_backdrop()` |
| `long_night_rest_backdrop.png` | Long Night Rest sanctuary between Endless Watches. `AssetLookup.long_night_rest_backdrop()` |
| `long_night_rest_banner.png` | Long Night Rest header. `AssetLookup.long_night_rest_banner()` |
| `victory_backdrop.png` | Dawn over calm canals after a win. `AssetLookup.victory_backdrop()` / `outcome_backdrop(true)` |
| `victory_banner.png` | Victory header. `AssetLookup.victory_banner()` / `outcome_banner(true)` |
| `defeat_backdrop.png` | Rain, extinguished lamps, rising tide. `AssetLookup.defeat_backdrop()` / `outcome_backdrop(false)` |
| `defeat_banner.png` | Defeat header. `AssetLookup.defeat_banner()` / `outcome_banner(false)` |

The title, fight result and night summary screens dress these paintings when the lookup hits. The Long Night Rest screen reads the Rest accessors; this pass only paints and exposes them.

Tests: `tests/unit/test_combat_juice_and_screens.gd` loads every backdrop and banner, checks null when lookup is off, and runs the juice helpers headless. `docs/art/mockups/combat_juice_and_screens.png` is the contact sheet.

