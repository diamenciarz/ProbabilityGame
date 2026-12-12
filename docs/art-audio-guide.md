# Art and audio guide

Current visual and audio direction for Probability Game. Items marked **(proposal)** are not decided yet. Per-class art direction is in [art/class-visuals.md](art/class-visuals.md).

## 1. Project status

- The repository holds a Godot 4.8 project with typed GDScript, GUT tests and CI (see [architecture.md](architecture.md) and [data-formats.md](data-formats.md)). There is no gameplay, art or audio yet; `assets/` has empty `music/`, `sfx/`, `sprites/`, `tiles/` and `ui/` folders.
- Rendering settings in `project.godot`: GL Compatibility renderer, base viewport 1920 × 1080, stretch mode `canvas_items`, aspect `expand`.
- Combat rules live in a pure simulation in `res://core/` with no nodes, run by the host at 30 ticks per second with a seeded RNG. Scenes and UI only send commands and render the events that come out.
- The design is written down: [vision.md](vision.md), [rules/core-rules.md](rules/core-rules.md), [rules/elements.md](rules/elements.md) (8 elements) and [classes/overview.md](classes/overview.md) (10 classes). The city is Lockhaven.
- Stan's decisions: **painterly, hand-drawn art style**; **grim night city with playful, punchy feedback**; **each player zooms their own view**.
- Engine decisions: pointy-top hexes 128 px wide at 1×, authored at 2× (256 × 296); sprites are PNG at 2× on a 256 × 296 canvas per hex footprint, anchored at the hex centre; files live in `res://assets/<type>/`; music is OGG, SFX are WAV; each player's camera is a local `Camera2D` that is not synced over the network; the HUD sits on a `CanvasLayer` that zoom does not affect; telegraph line width and icon scale are counter-scaled against zoom.
- Asset test result: hand-written SVG cannot reach painterly quality, and Godot's SVG importer drops `feTurbulence` filters. Painterly hero, monster and card art is therefore raster (see section 12).

## 2. Pillars

1. **Readability first.** With up to 6 players on a hex grid, a player must read at a glance who is who, which hexes are threatened, in what order and when, and which dice and cards are ready.
2. **Juicy feedback.** Every roll, hit, combo, Turnabout and Jackpot gets a clear visual and sound response. Juice never hides a telegraph.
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

Each element has a signature colour, an icon (from [elements.md](rules/elements.md)), a VFX shape language and an SFX family. Element colours are used for effects, dice faces, card banners, status pips and combo words. A class costume may carry a muted version of its element colour (see [art/class-visuals.md](art/class-visuals.md)), never the full signature.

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
- A combo plays both elements' shapes and sounds merged, then a combo word in large text (for example "FONDUE") in the two signature colours.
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

Ring colours come from the player slot, not the class, so two heroes of the same class still read apart. Steel blue and Berry are the darkest rings and get a Bone keyline, like the dark elements.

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
- **Counter-scaled signals:** telegraph outlines stay 2 to 3 px wide on screen and intent icons keep a constant on-screen size at every zoom. Damage numbers and combo words have a minimum on-screen size.
- **Off-screen warnings:** an edge arrow in the player's colour points to a telegraph or an ally in danger outside the view.
- **Detail:** sprites are authored at 2×, so 1.5× stays sharp.

## 8. VFX language

**Hits**
- 1 to 2 frame white flash on the target, a knockback nudge of 4 to 6 px, an element-coloured impact burst in that element's shape language, a floating damage number.
- Damage numbers: Bone for plain damage, element colour with a dark keyline for elemental damage, Brass and larger for hits boosted by Exposed or Corroded.

**Combos, Turnabouts, Doubles and Jackpots**
- Each has its own on-screen word and sound (vision pillar "bursts of joy"). Combo words use the two element colours; "TURNABOUT" uses Brass; "DOUBLES" and "JACKPOT" pop out of the dice tray.
- A combo word scales to 1.3× and settles. Big moments add a short hit-stop (40 to 80 ms) and a radial burst.

**Screen shake budget**
- Light hit 2 px, 80 ms. Heavy hit or Vent 5 px, 150 ms. Overheat, Jackpot or elite strike 8 px, 250 ms.
- Never more than 10 px or 300 ms. Overlapping shakes take the maximum, not the sum.
- Telegraph hexes never move with shake: shake applies to the world layer under them. Shake can be reduced or turned off in settings.

**Telegraphs** (they draw above everything except the UI)
- Aimed intents: Aimed orange hexes at 35% fill with a diagonal hatch and a bright outline, tethered to the monster by a line. They move when the monster is pushed or rotated.
- Marked intents: Marked violet rune sigils on fixed hexes, no tether.
- Every intent shows its hexes, damage number, push arrow if any, an order-number badge and a ring that fills as it approaches. In the last 1 s the hexes pulse and a rising tick plays. Slow intents (8 s) show a second, outer ring; Snap intents (2 s) use a jagged ring.
- While a hero aims a card, allies in the area get a Hostile red double outline with the damage they would take. Summon intents are drawn in Signal teal.
- Wellsprings bubble one Bell before a monster surfaces: a ring of rising bubbles on the canal hex with a pulsing Bone outline.

**Cooldowns and the Bell**
- Dice groups and locked hand slots show a radial fill as they recharge, with a glow and a click when ready. Tray faces show a draining ring over their 8 s life.
- The HUD Bell dial always shows time to the next Bell; the Bell itself gets a deep toll and a brief pulse along every telegraph.

**Flashes:** full-screen flashes stay under 3 per second and can be reduced in settings.

## 9. Dice and cards

- **Dice:** painted bodies with crisp SVG face icons, shown top-down in 2.5D. Faces show icons: Pips (numbers), Essence (element icon in its signature colour), Motion (arrow), Ward (shield), Star (star), Blank (empty) and Crack (crack line in Hostile red). A roll tumbles for about 0.4 s, then the result snaps and pops into the Tray.
- **Die types:** each has its own material and outline so it reads at a glance:

| Die | Material | Outline |
|---|---|---|
| Cog d4 | Blackened iron gear | Triangle with cog teeth |
| Brass d6 | Polished brass | Square |
| Copper d8 | Green-patinated copper | Diamond |
| Witchbone d10 | Carved bone with scratched runes | Kite |
| Moon d12 | Pale moonstone with a silver rim | Pentagon |
| Bent Coin d2 | Dented old coin | Circle with a bent edge |

- **Cards:** frames in brass and dark leather, with an element-coloured banner, a large art window, sockets drawn as die-face slots, and a clear cooldown strip. Each card category has its own frame shape: **Arts** pointed, **Rites** rounded with a duration clock, **Calls** riveted.
- **Card art:** painterly raster illustrations with the same light direction and rim light as the units. Frames, banners, sockets and icons are crisp SVG so rules text and costs stay readable.

## 10. UI look

- Steampunk instrument panels: dark iron plates, brass rivets, glass gauges. Panels can carry painted texture; buttons, icons and text stay crisp and high contrast.
- Class gauges (Boiler, Corruption) are glass gauges with a needle and numbered ticks, readable without colour.
- Witchcraft touches: runes, wax seals and chalk lines for Rites and their durations.
- Layout for 1 to 6 players: each player has their own Tray, dice groups and hand on the HUD; other players' status is compact.
- **Fonts (proposal):** an open-licence display serif for titles and combo words, and a clean sans for numbers and rules text. Licence for commercial use to be confirmed.
- Minimum rules-text size: 18 px at 1080p.

## 11. Audio direction

**SFX families**

| Family | Character |
|---|---|
| Dice | Clatter on brass, one timbre per material (iron clank, brass ring, copper tap, bone click, moonstone chime, coin spin); rising tick when a dice group or hand slot recharges |
| Faces | Star: bright chime. Crack: glass snap and a low thud for Backlash |
| Cards | Paper flick for Arts, wax seal stamp for Rites, leather snap and brass latch for Calls |
| City | Steam hiss, gear clicks, boiler pressure, distant whistles, canal lapping |
| Elements | One family per element (table in section 4.3) |
| Hits and combos | Punchy transients, a low thud on heavy hits; each combo, Turnabout, Doubles and Jackpot has its own sting |
| Telegraphs and the Bell | A deep bell toll every Bell; a rising tick in the last 1 s of an intent; an impact sting when it resolves |
| Eldritch | Wet gurgles, sub-bass rumbles, reversed whispers; Wellspring bubbling |

Mix: telegraph ticks, the Bell and cooldown-ready cues always sit above combat noise. Voice caps limit overlapping hit sounds.

**Music**
- Adaptive layers on one tempo and key, phrased in 4 s bars so the Bell lands on the downbeat:
  1. Ambience: canal water, distant bells, fog drones.
  2. Calm: music box and accordion motifs, slow strings.
  3. Combat: percussion and brass.
  4. High intensity: full ensemble, eldritch choir and odd metres when many telegraphs are live or an elite is present.
- Intensity follows game state (live intents, monster count, party health), crossfading over 1 to 2 bars.

## 12. Asset pipeline

- **Painterly raster (PNG):** hero, monster and summon sprites, card illustrations, key art and dice bodies. Hand-written SVG cannot reach the painterly bar, and Godot's SVG importer drops `feTurbulence` filters, so these come from an AI image service or an illustrator, then are cleaned up to the style sheet (section 5). The prompts in [art/class-visuals.md](art/class-visuals.md) are the starting point for concept art.
- **SVG:** player rings, hex tiles, UI panels and buttons, card frames, icons, die faces and telegraph shapes. These are flat or lightly textured with no SVG filters, and are imported at 2×.
- **Shaders and particles:** Godot shaders (`.gdshader`, GL Compatibility) for telegraph fills, water, fog and flashes; `GPUParticles2D` or `CPUParticles2D` for element effects.
- **Audio:** procedural or code-generated SFX (for example Python synthesis) where it reaches the bar, recorded or licensed sounds where it does not. Music stems as OGG, SFX as WAV.
- **Formats and paths:** PNG at 2× on a 256 × 296 canvas per hex footprint, anchored at the hex centre, in `res://assets/<type>/` (`sprites/`, `tiles/`, `ui/`, `sfx/`, `music/`). Scenes are `.tscn`.
- **Rendering from events:** visuals and sounds react to simulation events (roll, hit, status, combo, intent declared, intent resolved, Bell). Effects never change game state.
- **Source of painted art:** painted art comes from an AI image service or an illustrator, to be chosen once there is a playable slice. No sign-up or payment without Stan's yes.
