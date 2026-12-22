# Data formats

Game content is stored as Godot `Resource` files (`.tres`). Each kind of content has a typed Resource class in `core/data/`, so designers can create and edit content in the inspector without writing code: in the FileSystem dock, right-click a folder under `data/`, choose **New > Resource**, and pick the class.

Every content type has an `id` (`StringName`). Ids are stable keys used in saves, network messages and references from other data, so do not rename one after it has shipped. File names match the id (`data/dice/brass_d6.tres` has id `brass_d6`).

Every rule number lives in data. The simulation in `core/battle/` reads numbers only from these resources; changing balance means editing `.tres` files, not code.

## Folders

| Folder | Class | Contents |
| --- | --- | --- |
| `data/rules/` | `RulesData` | `core_rules.tres`, the starting numbers from core rules section 16. |
| `data/symbols/` | `SymbolData` | The 9 face symbols, one file each, with their socket, basic use, card rule numbers and price. |
| `data/dice/` | `DiceData` | Die types: the twelve symbol dice, every one a d6, including `plain`, the balance baseline. |
| `data/dice_groups/` | `DiceGroupData` | Class dice groups and the starter Satchel. |
| `data/bags/` | `BagData` | The starter bag, the only bag written by hand. Every other bag is generated (`BagGenData`) and lives in the campaign save. |
| `data/cards/` | `CardData` | Cards. |
| `data/classes/` | `ClassData` | The 10 classes from the class overview, each with its fixed class deck (core rules 16.3). |
| `data/elements/` | `ElementData` | The 8 elements. |
| `data/statuses/` | `StatusData` | Element statuses, other statuses and terrain. |
| `data/moves/` | `MoveData` | Class Moves (core rules 3.1). |
| `data/enemies/` | `EnemyData` | Monsters and elites. |
| `data/guards/` | `GuardData` | Riposte, Barnacle and Mould guards (core rules 6.5). |
| `data/summons/` | `SummonData` | Units and objects placed by cards. |
| `data/projectiles/` | `ProjectileData` | Projectiles fired by Shoot intents and launched by cards ([projectiles](rules/projectiles.md)). |
| `data/encounters/` | `EncounterData` | Monster pools for a fight. |
| `data/arenas/` | `ArenaData` | Hex maps. |
| `data/roads/` | `RoadData` | Road at Dusk roads, one per file. |
| `data/dusk/` | `DuskVignetteData` | The dusk vignette before Nights 2 to 5, `night_<n>.tres`. |
| `data/campaign/` | `NightData` and the resources it points at, and `nights.json` | A campaign night: its fight sequence, tide list and story sequences. `nights.json` lists the campaign's Nights. |
| `data/long_night/` | `LongNightData` and `EliteAffixData` | `long_night.tres`: the wave curve, Watch length, Deepening, surfacing, mixing limits, boss rotation and score values. `affixes/`: the five elite affixes. |
| `data/modifiers/` | `ModifierData` | Omens, Easings, Burdens and Boons. |
| `data/lore/` | `LoreData` | Codex lore entries. |
| `data/progression/` | `StarterUnlocks` | `starter_unlocks.tres`: the six classes open from the start (Kitchen Witch, Stoker, Lockkeeper, Affineur, Lamplighter, Bellringer) and the base dice every player has. |
| `data/ui/` | `TableUiConfig` | `table_hud.tres`: presentation numbers for the table HUD. The simulation does not read them. |

## TableUiConfig

`ui/fight/table_ui_config.gd`, stored as `data/ui/table_hud.tres`. Presentation only. `tumble_seconds` (0.5) is how long a dice tray tumbles before it shows the faces the simulation already rolled. See [the table HUD](design/ui-table.md).

## RulesData

`core/data/rules_data.gd`, stored as `data/rules/core_rules.tres`. One resource holds every global number, grouped in the inspector:

- **Time**: `tick_rate` (30), `bell_seconds` (5.0), `half_bell_seconds`, intent delays in Bells (`standard_delay_bells`, `slow_delay_bells`, `snap_every_bells`), `step_cooldown_seconds` and `step_distance` (the step of a class with no Move of its own), `bot_aim_seconds`.
- **Game speed** ([game speed](design/game-speed.md)): `game_speed_steps` (100, 85, 72, 61, 52, 44, 38, 32, 27, 23, 20), `speed_vote_cooldown_seconds` (60), `speed_vote_seconds` (10), `speed_notice_seconds` (2). All real seconds.
- **Dice and Tray**: `auto_roll_dice` (true: dice groups and bags roll themselves when ready), `tray_size`, `socket_ward`, `jackpot_resets_per_bell` (1, how often a dice group's Jackpot skips its cooldown in one Bell), `sink_per_force` (1.0), `bright_count_min` (2, the count of one common symbol that makes a face bright, which welds) and `symbols` (the `SymbolData` list; every per-symbol number lives there, below). The fight reads the symbols' basic uses from it.
- **Cards**: `max_rites_running`; `answer_cooldown_percent` (50), the share of a card's cooldown its slot is locked for when the card answers a live enemy intent. An Answer emits `ANSWER_TRIGGERED` once, with the hero, the card and one hex of the answered intent; `answer_eligible(hero, card)` is the read-only query the hand uses to glow a card that would be an Answer while a telegraph is showing. The fight emits `TELEGRAPH_ANSWERED` once, the first time a telegraph becomes answered (the answering hero and that telegraph). Neither event is in the state hash. The sim bot's play policies: `bot_batch_cards` and `bot_batch_telegraph_seconds` (batch), `bot_keep_ready` and `bot_keep_extra_from_hand` (keep1); `max_bags` (4), the most bags a hero carries.
- **Decks**: `max_keepsakes`, `hand_size_min`/`hand_size_max`, `starting_deck`.
- **Fuse** (core rules 5.9, 16.10): `fuse_min_seconds` (1.5), `fuse_min_seconds_ally_risk` (2.5), `fuse_max_seconds` (6.0), `fuse_max_live_per_hero` (2), `fuse_socket_close_seconds` (1.0), `fuse_gutter_cooldown_percent` (50), `backfire_seconds` (3.0), `beat_seconds` (1.0), and `fuse_counts_for_attention_cap` (true: another hero's Fuse that would damage, push, pull or swap a hero counts as a telegraph on them).
- **Pause**: `resume_countdown_seconds` (1.0).
- **Combat**: Rind cap, Bump damage, canal and Surfacing damage, Turnabout numbers (`turnabout_force`, the Force of the face it grants), `building_hp` (12, the HP of each building hex in a Defend or Hold fight).
- **Leviathan Surge** (core rules 6.4): `surge_intent` (Slow heavy 7-hex flower, 8 damage) and `surge_every_bells` (6). Only Night 5's fights before the finale run it (`NightData.leviathan_surge`).
- **Butter** (core rules 8.1): `butter_bells` (3), `butter_max_hexes` (8 per hero; laying more melts the oldest), `skid_max_hexes` (5) and `skid_collision_damage` (2).
- **Downed** (core rules 10): `bleed_out_bells` (3), `revive_seconds` (2.0), `revive_hp` (6), `ghost_satchel_cooldown_percent` (200), `ghost_gifts_per_ally_per_roll` (1, the most faces from one bag roll a Lantern Ghost may Gift to any one ally), `ghost_rekindle_hp_fraction` (0.5, the share of max HP a Lantern Ghost returns with when it rekindles at a wave's breather; after the fight a Ghost has 0 HP and gets the usual `fight_heal_percent` heal), `last_breath_hp` (8) and `last_breath_push` (1).
- **Elements**: `elements` and `extra_statuses` (statuses not owned by an element).
- **Loud Bell** (Early Bell): `loud_bell_summon_damage` (2), added to every summon intent that resolves on a Loud Bell; statuses that grow at the Bell grow twice on it.
- **Scaling**: threat budget (`base_threat` × (`threat_base` + `threat_per_player` × N)), monster cap (`monster_cap_base` + `monster_cap_per_player` × N), elite HP (`elite_hp_base`, `elite_hp_per_player`), `wellsprings_by_players`, solo HP and Last Breath, start threat and Surfacing timing.
- **Fathom**: maximum level and per-level threat, HP and intent damage steps.
- **Projectiles** ([projectiles](rules/projectiles.md)): `projectile_step_bells` (0.5, one hex per step), `projectile_step_offset_bells` (0.25: steps at 0.25 and 0.75 of each Bell), `projectile_front_pulse_seconds` (0.5), `projectile_grace_steps` (1: a hero put in a front hex by a monster's push, pull, skid or leap, or by another hero's pull, is not hit for this many steps; the projectile holds), `projectile_toll_gap_seconds` (0.5: a step less than this after an off-sync toll waits until this long after it), `monster_projectile_cap_base` (2) and `monster_projectile_cap_per_player` (1), `hero_projectiles_max` (2), `shooters_max_base` (1) and `shooters_max_per_player` (1) for encounters, and `projectile_counts_for_attention_cap` (true).
- **Routines** (core rules 6.6): `routine_tell_seconds` (0.6, how long the tell pose is held; converted with `seconds_to_ticks`), `routine_wait_bells` (2, a routine ends after its next step has waited this many Bells in a row for the attention cap), `attention_new_per_bell` (2) and `attention_live` (3). The cap applies when a routine step chooses its target. `close_hp_percent` (25): at or below this share of max HP, a monster's step (routine or not) is to the closest reachable hex, even when a longer attack already hits. `gloam_toll_warning_percent` (70): a step marked `toll_big_hit` warns for this percent of its normal telegraph and resolves on that tick. A routine step that increased the distance to the nearest hero is followed by a step that does not.

Helpers: `element(id)`, `status(id)` and `seconds_to_ticks(seconds)`.

## SymbolData

`core/data/symbol_data.gd`, stored in `data/symbols/<id>.tres`. One file per symbol is the single table of what a face symbol does; `RulesData.symbols` lists them and `RulesData.symbol(id)` finds one. Rules text in [dice section 1.1](rules/dice.md#11-symbols). `SymbolData.find(id)` loads one by id and caches it; `price_of(id)` gives its price.

| Field | Type | Meaning |
| --- | --- | --- |
| `id`, `display_name` | `StringName`, `String` | Id used in `DiceData.faces`, and the name shown. |
| `kind` | `Kind` | `COMMON`, `RARE` or `BLANK`. |
| `socket` | `SymbolData.Fills` | The socket it fills: `FORCE` (0), `MOTION` (1), `WARD` (2), `SPRING` (3) or `RARE` (5, the rare slot). `NONE` (-1) for Blank. The numbers are the socket kinds of [dice section 1.2](rules/dice.md#12-adding-faces-to-a-card). |
| `basic_use` | `BasicUse` | `CHARGE`, `STEP`, `COVER`, `WIND`, `HAUL`, `SPARK`, `STAND_IN`, `PICK` or `NONE`. |
| `basic_amount` | `float` | Per count of the symbol: Charge +1 main number, Cover 2 Ward, Wind 1.0 s, Haul 1 hex, Spark 1 damage, Stand-in 3 Ward. 0 for Step and Pick. |
| `basic_cap` | `int` | Most a basic use can bank: Charge 3. 0 means no cap. |
| `basic_range` | `int` | Hexes from the hero: Haul 3, Spark 2, Stand-in 4, Pick 3. 0 for uses with no target. |
| `card_amount` | `float` | Rare symbols in a card, per count: Hook 1 hex pulled, Fork 50 (percent of the first damage, rounded up, and at least 2), Poppet 3 Ward. 0 for Key and the commons (a card's own socket says what a common gives). |
| `card_range` | `int` | Rare symbols in a card: Fork 2 (hexes from the first unit hit to the echo target). 0 otherwise. |
| `price` | `float` | Price per count ([dice section 3.1](rules/dice.md#31-value-model)): `force` 2.4, `motion` 1.0, `ward` 0.5, `spring` 1.0, `hook` 2.0, `fork` 2.0, `poppet` 1.5, `key` 1.5, `blank` 0. A symbol's worth in the value model is its price / Force's price. |
| `icon` | `Texture2D` | The face icon (art guide section 9.1). |

| `id` | Kind | Socket | Basic use | Basic numbers | Card numbers |
| --- | --- | --- | --- | --- | --- |
| `force` | common | `FORCE` | `CHARGE` | amount 1, cap 3 | from the card's socket |
| `motion` | common | `MOTION` | `STEP` | none | from the card's socket |
| `ward` | common | `WARD` | `COVER` | amount 2 | from the card's socket |
| `spring` | common | `SPRING` | `WIND` | amount 1.0 s | from the card's socket |
| `hook` | rare | `RARE` | `HAUL` | amount 1, range 3 | amount 1 |
| `fork` | rare | `RARE` | `SPARK` | amount 1, range 2 | amount 50%, range 2 |
| `poppet` | rare | `RARE` | `STAND_IN` | amount 3, range 4 | amount 3 |
| `key` | rare | `RARE` | `PICK` | range 3 | none |
| `blank` | blank | none | `NONE` | none | none |

## DiceData

`core/data/dice_data.gd`, stored in `data/dice/`. Every die is a d6 of [symbol faces](rules/dice.md#2-die-types); the fight rolls them.

| Field | Type | Meaning |
| --- | --- | --- |
| `id`, `display_name` | | Id and themed name. |
| `faces` | `Array[Dictionary]` | Exactly 6 entries, in face order, every face equally likely. Each maps symbol ids to counts, written in [dice](rules/dice.md#2-die-types) as `force x2` or `force x1, fork x1` and stored as `{"force": 2}` or `{"force": 1, "fork": 1}`. A Blank is `{"blank": 1}`. Symbol ids are `force`, `motion`, `ward`, `spring`, `hook`, `fork`, `poppet`, `key` and `blank` ([dice section 1.1](rules/dice.md#11-symbols)). A face has at most one rare symbol, always with a common one. |
| `material` | `StringName` | Body material for art and sound (`iron`, `brass`, `copper`, `bone`, `moonstone`, `coin`). |
| `icon` | `Texture2D` | Optional icon. |

`roll_index(rng)` draws a face from 0 to 5 with the simulation RNG. `force_range()` gives the lowest and highest Force on the die (Flip and Set read it). `is_bright(index, count_min)` is true for a face with a rare symbol or `count_min` or more of one common symbol. `blank_count()` counts Blank faces (at most 4). `problems(rules)` lists every rule a die breaks: not six faces, an unknown symbol or a count below 1, a Blank with other symbols, a rare symbol alone or two on one face, more than one rare face, more than 4 Blanks. A die's worth is computed from `faces`, not stored ([dice](rules/dice.md#31-value-model)).

Dice (ids): `plain`, `cog`, `brass`, `copper`, `witchbone`, `moon`, `bent_coin`, `clockwork`, and the rare dice `grapnel`, `fork`, `poppet` and `lockpick`; their faces are in [dice section 2](rules/dice.md#2-die-types). `plain` (`data/dice/plain.tres`: `force x1` three times, `force x2` twice, `force x3` once) is the balance baseline and is not in any class loadout.

A generated bag's dice are ordinary symbol dice (`faces`, id `gen_d6`), stored as they are and shown as 2 × 3 grids; `BagData.to_group()` hands them to the fight unchanged. A pool bag (`own_cooldown`) is legal by the generator's caps and `DiceData.problems`, not by the bag budget (`RunDeck` skips the budget for it).

## DiceGroupData

`core/data/dice_group_data.gd`, stored in `data/dice_groups/`.

| Field | Type | Meaning |
| --- | --- | --- |
| `dice` | `Array[DiceData]` | The dice rolled together ([core rules 16.2](rules/core-rules.md#162-dice)). |
| `cooldown_seconds` | `float` | Group cooldown after a roll. Dice groups keep their own timers; cards do not share them. |
| `own_cooldown` | `bool` | True for a pool bag (`BagData.to_group()` sets it): the bag reloads after `cooldown_seconds`. False for a class's own Satchel group, which reloads by `RulesData.bag_reload_seconds` and `bag_reload_multipliers`. `reload_seconds(rules)` gives the one that applies. |

## BagData

`core/data/bag_data.gd`. A bag is one dice group of the Satchel ([dice](rules/dice.md#4-bags)). The starter bag is `starter` (`data/bags/starter.tres`: two Cog dice, 3.7 s, score 1310) and never runs out; `BagCatalog` (`core/campaign/bag_catalog.gd`) scans `data/bags/` for it. Every other bag is generated by `BagGenerator` ([BagGenData](#baggendata)), kept in the campaign save, and is in the pool only as many times as the campaign has been awarded it. A generated bag's `id` is `g` and 16 hex digits of a hash of its cooldown, score and faces, so the same bag is the same id wherever it is generated; its `name` and look (`colour`, `pattern`) come from that hash too. `to_dict()` and `BagData.from_dict()` are its save form.

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | `StringName` | Id. |
| `name` | `String` | The name shown wherever the bag appears. |
| `dice` | `Array[DiceData]` | 1 to 3 dice, by reference. |
| `cooldown_seconds` | `float` | The bag's cooldown, 2.5 to 9.0 s in 0.1 s steps (the starter bag, written by hand, has 3.7). It starts once every die of the bag's roll is used or Blank ([dice 4.1](rules/dice.md#41-rolling-blanks-and-reloading)). |
| `score` | `int` | Hidden score ([dice 8.1](rules/dice.md#81-score-and-drift)). Never shown to players. Hand-made bags carry the score their value gives (the starter bag 1310). |
| `rarity` | `StringName` | Visible class id: `hedge`, `tinkered`, `hexed`, `gilded`, `aetherbound` or `eldritch`, the last class whose minimum score (`BagData.MIN_SCORES`: 0, 1400, 1650, 1850, 2050, 2400) the `score` reaches. Stored with the bag; `BagData.rarity_for_score()` gives the class for a score. |
| `colour` | `StringName` | The bag's colour id (`soot`, `russet`, `ochre`, `mustard`, `moss`, `woad`, `prussian`, `mulberry`). The bag and all its dice are drawn in it. |
| `pattern` | `StringName` | The bag's pattern id (`checks`, `stripes`, `chevrons`, `dots`, `waves`, `diamonds`, `crosshatch`, `scales`). The bag and all its dice carry it. |
| `wear` | `int` | Cosmetic wear level. |

`RulesData.extra_bag_cooldown_percent` (10) is the card cooldown slowdown per bag beyond the first. `BagData.problems()` lists every rule a bag breaks (1 to 3 dice, cooldown 2.5 to 9.0 s, known rarity, colour and pattern), and `BagPrice.legal` checks it against `RulesData.bag_budget`. `to_group()` gives the `DiceGroupData` a fight rolls. The pool and the loadouts are in the [campaign save](#campaign-save).

## BagGenData

`core/data/bag_gen_data.gd`, stored as `data/rules/bag_gen.tres`. Every number of bag generation ([dice section 8](rules/dice.md#8-bag-generation-and-rarity)); `BagGenerator` reads it and carries none. `BagGenData.load_default()` loads it.

| Group | Fields (value) |
| --- | --- |
| Score curve | `score_sd` (300), `score_min` (1200, reflected), `score_max` (3400, clamped), `night_centre_base` (1350), `night_centre_per_night` (100), `long_night_centre_base` (1750), `long_night_centre_per_wave` (12), `long_night_centre_max` (2700), `fathom_centre_step` (50) |
| Score to value | `score_per_point` (10), `value_per_point` (0.01), `starter_score` (1310), `starter_bag` (`BagData`, the anchor: `data/rules/starter_symbols.tres`, the starter bag in symbol form, two `cog` dice at 3.7 s; `data/bags/starter.tres` is the same bag with the pip Cog the engine rolls) |
| Value model | `reference_seconds_per_face` (1.5), `blank_round_seconds` (1.0: tumble 0.5 + pick-up 0.5), `face_lifetime_seconds` (8, the pricing horizon; faces never expire in a fight) |
| Class shape | `blank_curve` (mean Blanks per die by score: 2.3 at 1200 to 0 at 2050, straight lines between points), `blank_jitter` (0.6, normal sd before rounding), `cooldown_curve` (median cooldown by score: 6.3 s at 1200, 4.0 s at 2050, 3.8 s at 2800), `cooldown_jitter` (0.22, lognormal sd), `cooldown_fit` (0.15, how far the final fit may move the drawn cooldown) |
| Caps | `cooldown_min` (2.5), `cooldown_max` (9.0), `cooldown_step` (0.1), `blank_max` (4), `face_count_max` (3), `rare_faces_max` (1) |
| Generator | `dice_weights` ([0.3, 0.4, 0.3]), `theme_weights` (Force 0.4, Motion, Ward, Spring 0.2), `mono_theme` (0.6), `die_focus_alpha` (1.2), `lever_weights` (upgrade 3, extra common 1), `rare_weight_low` (0.25 at `rare_weight_from_score` 1300), `rare_weight_high` (1.5 at `rare_weight_to_score` 2300), `tolerance` (0.004) |
| Symbols | none here: prices and kinds are `SymbolData` (`data/symbols/`, worth is the price over Force's) and the bright threshold is `RulesData.bright_count_min` |
| Classes | `rarity_classes: Array[BagRarityData]`, lowest first |

**BagRarityData** (embedded): `id`, `display_name`, `min_score` (0, 1400, 1650, 1850, 2050, 2400), `rivets` (1 to 6), `tag` (art id of the tag and drawstring set), `reveal_sound` (the bag reveal sting). A bag's class is the last entry whose `min_score` its score reaches.

Generation runs on the host with the run's `SimRng`, so every player sees the same offers; one seed always gives the same bags. `BagGenerator.for_night(night, fathom)` and `for_long_night(wave, fathom)` draw a score around `night_centre(night, fathom)` or `long_night_centre(wave, fathom)` (each Fathom level adds `fathom_centre_step`) and build the bag. The value model follows the reference implementation, `tools/balance/dice/bag_gen.py`; symbol prices and kinds come from `SymbolData`, and generated faces use #134's symbol ids and `{"blank": 1}` for a Blank. The class a bag has is stored on the bag. `BagGenerator.legal_problems()` lists every rule of [dice 8.4](rules/dice.md#84-caps-and-legality) a bag breaks.

## CardData

`core/data/card_data.gd`, stored in `data/cards/`.

| Field | Type | Meaning |
| --- | --- | --- |
| `id`, `display_name`, `description` | | Id, name and rules text. |
| `group` | `Group` | Category: `ARTS`, `RITES` or `CALLS`. Sets the frame and rules hooks; categories do not share cooldowns. |
| `cooldown_seconds` | `float` | The card's own cooldown. Playing it locks its hand slot for this long (half as long when it answers a live intent), then the slot draws again. |
| `target` | `Target` | `SELF` (with a chosen direction for cards that need one, such as Whistle), `UNIT`, `ALLY_OR_SELF`, `LINE`, `RADIUS`, `ADJACENT`, `EMPTY_HEX` (for a 2-hex object, the second hex goes on the chosen side, preferring hexes beside the player), `HEX` (any hex in range; a card that floods needs a street hex beside a canal) `TRIANGLE` (three touching hexes: the picked hex within range and the two behind it, seen from the player, in the direction from the player and the next one clockwise; Rennet) or `SUMMON_LINE` (a lamp line: the hexes strictly between two of the player's `anchor_summon` objects, or with `line_from_player` between the player and one, at least 2 apart and at most `area` hexes; walls and line-blocking objects break it, units do not; the play's `target_hex` picks the line by one of its hexes, else the line with the most monsters is used). Every hex must be on the map and not a wall. A Rite aimed at a hex runs on its player. |
| `range_hexes` | `int` | Range in hexes. |
| `area` | `int` | Line length or radius for `LINE` and `RADIUS`. |
| `second_monster` | `bool` | `UNIT` cards: also target the monster nearest the chosen one within `range_hexes` of the player (lowest id on a tie). The card cannot be played without one (Binding Contract) unless `second_optional` is set (Shift Whistle: up to 2 monsters). |
| `second_optional` | `bool` | With `second_monster`: the second monster may be missing. |
| `straight_line` | `bool` | `UNIT` and `ALLY_OR_SELF` cards: the target must lie on one of the six straight lines from the player (Coal Hook). |
| `fall_back` | `int` | Fall Back N (core rules 5.8): after the card resolves the player steps N hexes straight away from the aimed hex, or back along the line for a `LINE` card. A Fuse card falls back as it is lit. Blocked, occupied or off-map hexes stop the step; a hex in a hostile telegraph is not entered. |
| `projectile_range` | `int` | Above 0, the card launches a slow projectile instead of hitting at once (section Projectiles): a `LINE` card's shot appears on the hex beside the player along the chosen line, or beside the card's anchor object when it has one, and can travel this many hexes. |
| `anchor_summon` | `StringName` | The player's own object the card works through (`lamp`). A `UNIT` card must target one; a `SUMMON_LINE` card draws its lines between them; any other card needs one within `anchor_range` (the play's `target_id`, else the nearest): Carry the Flame lifts it, a projectile card launches beside it. Empty means none. |
| `anchor_range` | `int` | Hexes from the player the anchor must be within, for cards that are not `UNIT`. 0 means anywhere. A card with `anchor_area` or `beside_summons` finds its anchor before its targets (rejected as "needs <id>"). |
| `anchor_count` | `int` | At least this many of the player's `anchor_summon` objects must be on the board (Gas Curfew: 2). |
| `line_from_player` | `bool` | `SUMMON_LINE`: lines may also run from the player to one of the objects (Arc the Wick). |
| `area_around_target` | `int` | `UNIT` cards: hit every hero and monster within this many hexes of the target instead of the target (Mantle Glare round a lamp). |
| `keeps_direction` | `bool` | `UNIT` cards: the direction chosen at play is kept, so a push or pull goes that way (Floodgate Hook). |
| `needs_canal` | `bool` | The player must stand in a canal hex to play it (Bow Wave). |
| `heat` | `bool` | Heat (core rules 8.1): the card melts the butter on every hex it hits, and a projectile card on every hex its shot crosses. |
| `gauge_min` | `int` | Gauge needed to play. |
| `triangle` | `bool` | `HEX` cards: the area is the target hex and its two neighbours in the play's direction and the next direction clockwise, 3 touching hexes. Without a Fuse, every unit on them is hit (Ink Cloud); with a Set Fuse they are the marked hexes (Hands from Below). |
| `needs_intent_on_hero` | `bool` | `UNIT` cards: the target must have a live aimed intent that covers a hero, or the play is refused (Claim Denied). |
| `needs_target_face` | `bool` | `ALLY_OR_SELF` cards: the target's Tray must hold a face, or the play is refused (Collateral). |
| `effects` | `Array[EffectData]` | What the card does. |
| `sockets` | `Array[SocketData]` | Dice sockets; how dice modify the card. |
| `rite_status` | `StatusData` | Rites: the status the Rite applies while it runs. |
| `duration_bells` | `int` | Rites: how many Bells it runs. |
| `summon` | `SummonData` | The unit or object placed (Calls, or a Rite such as Simmer, which then lasts while its object stands). |
| `options` | `PackedStringArray` | Choices made when playing (Adjust the Odds: `flip`, `set`, `gift`). The play command's `option` picks one; effects with a matching `option` apply. |
| `drawbacks` | `Array[DrawbackData]` | Drawback keywords (core rules 5.8), at most 2. |
| `fuse_seconds` | `float` | Fuse N (core rules 5.9): the card's `effects` resolve this long after the play. 0 means at once. Any effect kind can be fused: damage, healing, Ward, Rind, push, pull, swap, statuses, summons. |
| `fuse_anchor` | `FuseAnchor` | `SET` (the aimed hexes stay fixed), `CARRIED` (the area moves with the player, keeping its aimed direction) or `CLUNG` (the effect follows one unit). A `UNIT` or `ALLY_OR_SELF` card with a Fuse is always `CLUNG`. Ignored when `fuse_seconds` is 0. |
| `fuse_clung_summon` | `StringName` | `CLUNG` cards that must cling to one of the player's own summons or objects (a cauldron, lamp or lamb): its summon id. Empty means any unit the target allows. |
| `fuse_area_radius` | `int` | `CLUNG` cards with an area: radius around the clung unit (1 for "every unit adjacent to it"). 0 means the effect is the unit alone. A `HEX` card with a Set Fuse marks the aimed hex and every hex within this radius (Spore Bloom's patch). |
| `fuse_area_ring` | `bool` | The Fuse area leaves out its centre: a `CLUNG` area round a cauldron hits the 6 hexes beside it, not the cauldron (Boil-Over). |
| `fuse_sealed` | `bool` | A `CARRIED` Fuse that is not snuffed when the player enters the canal. |
| `fall_back_at_fuse` | `bool` | The card's Fall Back happens when its Fuse ends instead of when it is lit (Sluice Timer). |
| `icon` | `Texture2D` | Optional icon. |
| `anchor_area` | `bool` | `RADIUS` and `ADJACENT` cards: the area centres on the anchor, which is not hit; the player is hit like any other unit (Grater). |
| `anchor_hp_cost` | `int` | HP the anchor loses after the card resolves; at 0 it is destroyed (Grater shaves its wheel). |
| `sequence_damage` | `PackedInt32Array` | `UNIT` cards that ring several monsters in order: the command's `target_ids` picks them (at most this many, distinct, in range); missing picks are the nearest other monsters in range, placed ahead of the picks. The n-th unit takes the n-th number; sockets, bonuses and the card's other effects land only on the last (Plain Hunt: 1, 2, 3). |
| `target_monsters_only` | `bool` | `UNIT` cards: only a monster may be chosen. |
| `ally_summon` | `StringName` | `ALLY_OR_SELF` cards: a summon may be chosen only if it is the player's own summon with this id (Brine Wash: a wheel). |
| `beside_summons` | `int` | `SELF` cards with `anchor_summon`: the units hit are up to this many monsters adjacent to any of the player's anchor summons, nearest the player first (Steam Bleat). |
| `summon_hp`, `summon_bells` | `int` | Above 0: the placed summon's max HP and Bells instead of its `SummonData` values (Lamb in a Crate: 3 HP, 5 Bells). |
| `land_damage` | `int` | Damage the summon deals as it lands: to every adjacent monster, and to whatever took the aimed hex while the Fuse burned (the summon then lands on the nearest free hex). |

### SocketData

`core/data/socket_data.gd`, embedded in cards.

| Field | Meaning |
| --- | --- |
| `kind` | `FORCE`, `MOTION`, `WARD`, `SPRING`, `ANY` or `RARE`. A face fits a socket when it carries that symbol; `ANY` takes any face but a Blank and lists what each symbol gives; `RARE` is the card's one rare slot and takes a face with a rare symbol, which gives that symbol's card effect (core rules 5.5). |
| `required` | The card cannot be played without filling it. |
| `min_force` | Lowest Force accepted on the face ("[F] 2+" is 2). |
| `open` | Fuse cards: a flag on the socket. Faces filled at play are locked in. The sim does not accept a face after the play. |
| `charge` | An `open` socket the Fuse needs: empty when it closes, the Fuse gutters (no effects, no fused drawbacks) and the slot unlocks at `fuse_gutter_cooldown_percent` of the cooldown from the play. At most one per card. |
| `damage_per_force` | Damage added per Force on the face (2 for "+2 per Force"). |
| `ward_per_ward` | Ward gained per Ward on the face in a `WARD` or `ANY` socket; -1 uses the rules' `socket_ward`. |
| `waives_drawbacks` | Filled, the card's drawbacks are not paid: the face pays the price. |
| `grants_step` | Filled with a Motion face, the hero's next class Move this Bell is a Step (dice 1.2). |
| `launch_after_step` | With `grants_step` on a projectile card: the shot waits for the hero's next Move and launches from where they land, along the line chosen at play; if they do not move it launches at the next Bell from where they stand (Shovel a Clinker's [M]). |
| `bonus_push`, `bonus_area`, `bonus_bells`, `bonus_summon_hp` | Bonuses per filled count. |
| `bonus_range` | Hexes added to the card's range per count (Binding Contract's [M]). |
| `bonus_muzzle` | Projectile cards: the shot starts this many hexes further along its line per count (Will-o'-the-Wick's [M]). |
| `bonus_shared_damage` | Damage added per count to every hit a Rite's `shares_damage` bond passes on (Binding Contract's [F]). |
| `spare_allies` | Filled, the card's damage skips allied units. |
| `effects_per_count` | The socket's `effects` run once per count on the face instead of once. |
| `bonus_tosses` | Extra coin tosses, keeping the best (Double or Nothing's [S]). |
| `bonus_bump_stacks` | Extra stacks of the placed object's Bump status (Rusted Lock Gate). |
| `rotation_up_to` | Raises a chosen rotation's limit to at least this many steps. |
| `spring_seconds` | Seconds a filled `SPRING` or `ANY` socket takes off the card's slot lock per Spring (2.0; 0 for a Spring socket that does something else). |
| `waives_move_cost` | On a Move: the anchor's cost and the Move's always-paid drawbacks are skipped when filled. |
| `rite_status_override` | A different Rite status when filled. |
| `summon_nibble_stacks` | Filled, the placed summon's attacks apply at least this many status stacks for its whole life (Lamb in a Crate's [M]: Corroded 2). |
| `summon_death_burst`, `summon_death_status` | Filled, the placed summon bursts when killed: that much damage to every adjacent unit, and the status on every adjacent monster (Wind a Lamb's [F] 2+). |
| `effects` | Extra effects when filled. |

### DrawbackData

`core/data/drawback_data.gd`, embedded in cards and Moves: `kind`, `amount` and `fuse_seconds`. Recoil is paid after the card resolves; Enrage and Corruption as it is played. A drawback with `fuse_seconds` above 0 is paid that long after the play instead, judged where things stand then (core rules 5.9). A Fuse that gutters or is snuffed does not pay its fused drawbacks.

| Kind | Effect |
| --- | --- |
| `ENRAGE` | Each monster the card hits gains `amount` on its next intent to resolve. A cancelled intent clears it. |
| `RECOIL` | The player takes `amount` damage; Ward and Rind absorb it, including Ward the card itself gave. |
| `CORRUPTION` | The player's gauge rises by `amount`. |
| `BACKFIRE` | `fuse_seconds` after the play (the rules' `backfire_seconds` when 0), the player and every unit adjacent to them take `amount` damage, allies included. |

**Fall Back** is not a drawback: it is an `EffectData` of kind `FALL_BACK` on the card (`amount` hexes, `fuse_seconds`), pushing the player directly away from the target unless the landing hex is in a live enemy telegraph, a wall, occupied, or canal the hero cannot stand in (core rules 5.8).

Double or Nothing's "tails: Recoil 2" is part of its coin effect (`value` on its `DOUBLE_OR_NOTHING` effect), not a `DrawbackData`, because it only applies on tails.

### EffectData

`core/data/effect_data.gd`, embedded in cards, sockets and gauges. `kind` picks the effect (damage, heal, Ward, Rind, push, pull, element and status changes, intent cancel and rotation, terrain, face and dice changes, `HASTEN`, `STEP_TO_TARGET`, `BUTTER`, `EARLY_BELL`, `DOUBLE_OR_NOTHING`, `FLOOD`, `GAUGE_ADD`, `MOVE_SUMMONS`, `ADD_WARD_FACE` and others; each kind is documented in the enum). Parameters: `amount`, `value`, `radius`, `element`, `status`, `group` (a dice group id, `move`, or `hand` for every hand slot), `die`, `on_self`, `monsters_only` and `allies_only` (skip units of the other team), `option` (the effect applies only when the player chose that option of the card). Push extras: `per_hex_damage` (damage per hex actually moved) and `knockdown_min_hexes` (a unit that is not Canal-born moved this far loses its live intents). Rotation extras: `max_rotation` (steps either way for a chosen rotation), `bonus_vs_monsters` (extra damage the rotated intent deals to each monster) and `reward_faces` (`force x2` faces added to the player's Tray if it hits a monster). `FLIP_FACE` and `SET_FACE` change one Tray face (dice section 5). Fuse extras: `SWAP_WITH_PLAYER` (the player and the target trade hexes and telegraph places), `HASTEN` with `group` `hand_locked` (every locked hand slot), `on_beat_only` (the effect applies only when it resolves within the rules' `beat_seconds` after a Bell), `per_bright_damage` and `max_bright` (damage per bright face in the player's Tray when the effect resolves), `direction_from_play` (a push keeps the board direction chosen at play). `GIVE_SOCKETED_FACE` hands the face in the card's first socket to the target's Tray with one more of its first common symbol (Second Helping). `CARRY_SUMMON` moves the play's anchor object to the target hex, deals `amount` damage and `element` to each adjacent monster, and heals the object by the play's summon HP bonus, up to `value` HP (Carry the Flame). `TOW` pulls the target up to `amount` hexes towards the actor; a monster takes `per_hex_damage` per hex moved and an ally stops short of a canal hex (Tow Rope). `WARD` with `to_source_if_foe` gives the Ward to the actor when the target is an enemy (Tow Rope's [W]); with `near_summon` it gives `near_bonus` more when the target stands beside one of the actor's objects of that id (Glass Chimney). `TURN_INTENTS_TO_SOURCE` turns each live aimed intent of the target that does not cover the player, 60° at a time about the monster, the fewest steps that make it cover the player (clockwise first on a tie); marked intents never move (Shift Whistle). `BLEED_GAUGE` spends up to `amount` of the player's gauge and gives the target `value` Ward per point spent (Bleed the Line). `REROLL_BLANKS` rerolls every Blank of the latest roll of the player's `group` at once (Riddle the Grate); Blanks never reroll otherwise. Kinds 60 and up have fixed numbers: `HERO_WARD_AREA` gives `amount` Ward to every hero within `radius` of the target, the target included (`in_telegraph_only`: only heroes standing in a live hostile telegraph; Alarm Peal, Count the Changes' [W]). `ROLL_WHEELS` rolls the player's `summon_id` summons `amount` hexes (plus the socket's `bonus_push`): with `radius` 0 the card's anchor rolls straight away from the player (Bowl), otherwise every one within `radius` rolls in the chosen direction, the furthest along first (Turn the Wheels); a wheel stops before a unit, wall, building, canal or the map edge, and a unit it stops at is struck for `value` + `per_hex_damage` per hex rolled + the card's damage bonus, and a struck monster gains `status`. `LAMBS_NIBBLE` makes each of the player's `summon_id` summons adjacent to the target attack it now, as at a Bell (Shear). `DESTROY_SUMMON` destroys the target summon, which counts as killed (Overwound). `TEND_SUMMONS` heals each of the player's `summon_id` summons within `radius` by `amount` and gives it `value` more Bells (Spare Parts). `RECALL_SUMMONS` moves each of the player's `summon_id` summons within `amount` (plus range bonus) to the nearest free hex adjacent to the player, nearest summon first; one with no free hex stays (Fold the Flock). `GAIN_HP` raises the target's max HP and HP by `amount` (Bellwether's [W]). Gates on any effect: `heroes_only` and `summons_only` (only units of that kind), `centre_only` and `ring_only` (a `CLUNG` Fuse area: only the clung unit, or only the units round it; Washed-Rind Parcel, Overwound). `BUTTER` and `TERRAIN` with `radius` -1 cover the card's own area (the hexes it aimed or its Fuse area); `TERRAIN` credits damage its terrain deals to the card. `WARD` with `to_covered_heroes` gives the Ward to every hero standing in the target's live intents instead (Bedtime Milk's [W]). `HEAL` with a `status` heals `value` more when the target has that status (Payout under Policy). `DAMAGE` extras: `bonus_if_blank_waiting` (extra damage while one of the player's class dice waits on a Blank, Write Off) and `heads_bonus` (the card tosses a coin as it first hits, through `CoinToss`, the toss Double or Nothing uses; heads adds this much, Call the Coin). Kinds from 300 on keep fixed numbers in the enum so that kinds other decks add cannot shift them: `COLLECT` (the monster nearest the target, within `radius` of it, takes `amount` damage plus the play's Force socket damage, and `element`), `ADD_FORCE_FACE` (`amount` faces of `value` Force in the target's Tray), `COLLATERAL` (the target's oldest `amount` Tray faces are held, out of the Tray and not draining, and return at the next Bell with 1 more of their first symbol), `WARD_TO_COVERED` (every hero the target's live aimed intents cover gains `amount` Ward, before the card turns them) and `GAUGE_SPEND_HEAL` (the target loses up to `amount` gauge and heals `value` per point lost). `stacks_per_gauge` adds 1 stack to an `APPLY_STATUS` or `ADJACENT_MONSTERS_STATUS` per that many points of the player's gauge when it resolves (Spore Bloom's Corruption; a `GAUGE_SET` on the player afterwards spends it). There is no anchored status.

## ClassData

`core/data/class_data.gd`, stored in `data/classes/`.

| Field | Type | Meaning |
| --- | --- | --- |
| `max_hp` | `int` | Starting HP. |
| `class_dice`, `satchel_dice` | `DiceGroupData` | The class dice group and the starting Satchel. |
| `tray_size` | `int` | Tray size override (0 uses the rules value). |
| `gauge` | `GaugeData` | Optional class gauge. |
| `push_immune`, `canal_walker` | `bool` | Class trait flags. |
| `canal_swim_cost` | `int` | HP lost on every second Move that ends in a canal hex. The first, third and so on are free. 0 means off. The Lockkeeper's is 1. |
| `fine_print_range` | `int` | Hexes within which the class sees the intent a monster plans to declare at the next Bell (0 = none). The Notary's is 3. |
| `redirect_self_percent` | `int` | When this class redirects an aimed intent and no other monster stands in that aim, the maker takes this percent of the monster damage, rounded down (`damage * percent / 100`). The Notary's is 50. 0 leaves a miss. |
| `redirect_ward` | `int` | Ward gained each time this class redirects an aimed intent. It lasts until the next Bell. 0 means off. The Notary's is 3. |
| `redirect_heal` | `int` | HP healed when an intent this class redirected resolves. 0 means off. The Notary's is 4. |
| `blank_interest` | `bool` | A Blank of this hero's dice that a card rerolls lands with +1 of its face's first symbol (Interest, the Underwriter's trait). |
| `resonance_seconds` | `float` | Seconds removed from the Satchel cooldown at every Bell (Resonance). 0 means the trait is off. |
| `hand_size` | `int` | Number of hand slots (4–6). |
| `keepsakes` | `Array[CardData]` | Up to 2 cards that always return to their own slot. |
| `deck` | `Array[CardData]` | The starting deck the other slots draw from. |
| `move` | `MoveData` | The class's own Move. Every class in `data/classes/` has one; a class without one (test heroes) uses the rules' step. |

### MoveData

`core/data/move_data.gd`, stored in `data/moves/` (core rules 3.1 and 16.9).

| Field | Meaning |
| --- | --- |
| `verb` | The shape of the Move (below). |
| `range_hexes` | Main reach. A filled socket's `bonus_area` adds to it (for `JUMP` and `CROOK` it adds to `anchor_range` instead). |
| `fallback_range_hexes` | Reach by any free path when the verb's condition is not met: no anchor summon in reach, off the beat, or on the street for a swim. |
| `cooldown_seconds` | The Move clock (hero group `move`). |
| `cost_symbol`, `cost_any_face` | The Move costs one face carrying this symbol (`motion` or `ward`), or any face but a Blank. |
| `fallback_drawbacks` | Paid when the Move has a face cost and no face pays, or when the verb falls back. |
| `drawbacks` | Paid on every Move (Lock Swim's street Recoil, Drag Under's Corruption). |
| `gauge_cost`, `hp_cost_if_gauge_short` | Gauge points spent, or this much HP when the gauge is short (Steam Dash). |
| `anchor_summon`, `anchor_range` | The summon id the verb uses (lamp, cheese wheel, tin lamb) and how far it may be. |
| `anchor_hp_cost`, `anchor_bells_cost` | What the anchor loses, after the Move. |
| `costs_satchel_roll` | The Satchel group goes on its cooldown without rolling. |
| `swap_monster_range` | `SWAP`: reach for monsters (`range_hexes` is for everything else). |
| `beat_window_seconds` | `BEAT`: seconds after a Bell that count as on the beat. |
| `lays_butter`, `melts_butter` | The path becomes butter, or its butter melts (core rules 8.1). |
| `path_damage`, `path_status`, `path_status_stacks` | Hits every unit on the path, allies included, as a hero's card hit (allies take the friendly share). |
| `strike_damage`, `strike_damage_per_hex`, `strike_damage_percent`, `strike_status` | `RIDE`: the struck unit takes (base + per hex rolled) × percent / 100 and gains the status. |
| `landing_status` | `SINK`: may surface beside a unit with this status, and each such unit beside the landing hex gains 1 stack. |
| `surface_beside_monsters` | `SINK`: may also surface beside any monster (Drag Under). |
| `sockets` | Sockets as on cards, filled with the same select, add and fire flow. A socket's `effects` land on every unit the Move hits; `waives_move_cost` skips the anchor cost and `drawbacks`. |

| Verb | Shape |
| --- | --- |
| `GLIDE` | A straight line from an adjacent hex, stopping at walls and water; glide to any hex of it with empty hexes up to there. |
| `JUMP` | A free hex beside one of your anchors; the path is the straight hex line crossed. |
| `SWIM` | From a canal hex, through connected canal; Canal-born units on the way are pushed 1 aside (Bump applies). Otherwise the fallback reach. |
| `SWAP` | Trade hexes with an ally, summon or object, or a monster in its own range. Two-hex objects cannot be swapped. A monster swapped into another monster's intent counts as redirected by you. |
| `BEAT` | Any free path within the reach on the beat, else the fallback reach. |
| `DASH` | A straight line through units, ending on a free hex. |
| `RIDE` | An adjacent anchor rolls away from you until it would hit a unit, wall or water, or reaches its range; you end on the hex behind it. |
| `CROOK` | Trade hexes with one of your anchors. |
| `LEAP` | Any free hex within reach. Unless a Motion face paid, a coin toss on tails lands on a random free hex beside it. |
| `SINK` | A free hex within reach that is canal, beside the canal, beside a unit with `landing_status`, or beside a monster with `surface_beside_monsters`. |

A Motion face clicked with no card selected (Step) makes the Move at once: it ignores the Move clock, pays instead of the cost and fills the Move's [M] socket.

### GaugeData

`core/data/gauge_data.gd`: `max_value`, gain per damage taken, and what happens when the gauge is full: either damage (`at_max_adjacent_damage`, `at_max_self_damage`, then the gauge resets; `at_max_melts_butter` also melts butter on the hero's hex and the six adjacent hexes, which is Overheat), or `take_hold_intent` (Corruption: at the next Bell the hero declares that intent towards the nearest unit, hitting anyone (the nearest enemy, and never hitting allies, when the intent has `spares_allies`), cannot act until it resolves, and the gauge then returns to 0). `arts_damage_per` adds 1 damage to the hero's Arts for every that many points. `drain_at` and `drain_hp` (both 0 when off) take `drain_hp` HP at every Bell while the hero can act and the gauge is at or above `drain_at` (Corruption at 4 drains 1).

## Elements and statuses

- **ElementData** (`data/elements/`): `status` (the status the element applies to monsters; elements never affect heroes or summons).
- **StatusData** (`data/statuses/`): `element`, `harmful`, `duration_bells`, `max_stacks`, `max_bells` (cap on the Bells one status can have left, 0 for none: Curdled stacks to 3), `terrain_enter_damage` (terrain: damage to a unit that ends a move, push or pull on it, credited to the card that laid it: Tap the Slag's slag), decay and growth per Bell (doubled on a Loud Bell), `bursts_on_end` (the unit bursts its Proving when this status runs out), `canal_heal_bonus` (extra `heal_per_bell` in or beside the canal), and behaviour flags such as extra damage taken, blocked healing or movement, next-hit bonus, venting, burst on death, intent delay or rotation, damage reduction (`reduction_skips_self` leaves Overheat and Recoil unreduced; `ally_guard_range` redirects that much from another hero within range onto the holder), cooldown speed (`cooldown_speed_percent`: Change-Ringing's +20), heal per Bell, damage dealt bonus and terrain rules. Statuses on a player can also change their summons (`summon_radius_bonus` and `summon_extra_status` for lamps, the `flock_*` fields for Flocking: summons beside enough of their own kind ignore Bumps and attack harder), add a status to every unit their cards damage (`hits_apply_status`), or heal them when a unit with a given status dies nearby (`heal_on_death_of`). `reduction_needs_canal` limits the damage reduction to a holder standing in or beside a canal hex, and `canal_bell_ward` gives the holder that much Ward at each Bell they end in a canal hex (Oilskins). A Rite status with `line_summon` burns lamp lines at each Bell: every monster between two of the player's objects of that id takes `line_damage` plus the Rite's power (the Force filled at play) and gains `line_stacks` of `line_status`, and with power above 0 also `line_power_status` (Gas Curfew). `insured_force_face` and `insurer_ward_faces` make an insurance (Policy): once per Bell, when the holder loses HP, they gain a face of that much Force and the status's source gains that many `ward x1` faces. `gauge_cap` holds the holder's gauge at or below that value, and gain past it is lost; `stops_gauge_drain` stops the gauge costing HP at the Bell (Remember Her). `shares_damage` binds the two units a Rite applies it to: damage dealt to one is dealt to the other, without chains (Binding Contract). Each flag is documented in the script. Rite statuses can act at each Bell they run: `taunt_radius` (monsters within it that declare an aimed or single-target intent declare it at the holder if they can reach them; Pungent Rind), `bell_hasten_tenths` with `bell_hasten_radius` (every hero within the radius has the locked hand slot with the most time left Hastened that many tenths of a second; Count the Changes), `leads_flock` (on a summon: the owner's other summons move towards it instead of the nearest monster; Bellwether) and `bell_status_adjacent_monsters` (that status, 1 stack, on every monster adjacent to the holder, applied after statuses tick). `immovable` stops pushes and pulls on the holder (Rind Wrap).
- **ElementData** also has `melts_butter` (heat: a hit of the element melts butter on the hex; Steam).
- Statuses never read or change each other: no status checks for another, and a monster carries any mix of them at once (core rules 13).

## Enemies, summons and encounters

- **IntentData** (embedded): `speed` (`STANDARD`, `SLOW`, `SNAP`), `anchor` (`AIMED`, `MARKED`), area `offsets`, `marked_range`, `damage`, `push`, `targets_monsters`, and a `status` with `status_stacks` applied to every unit hit (a lamb's Corroded). `pull` (hexes towards the monster), `exposes` (a hero hit is Exposed: the Toll-Taker's Coin Toss), `leap` (after the hit the monster lands on the area's centre hex, or the nearest free hex beside it), `ward_allies` with `ward_radius` (other monsters within the radius gain that much Ward until the next Bell: the Choir Singer's Hum) and `self_status` (a status the monster gives itself when the intent is declared: Exposed on a Winded step). An intent with no `offsets` is a quiet step. `centre_on_hero` makes a marked intent centre on a hero's hex. A **Shoot** intent sets `projectile` (a `ProjectileData`) and is always `AIMED`: `muzzles` lists the hexes its shots appear on, as offsets for a monster facing east (default one muzzle, the hex in front), and `muzzle_turns` gives each muzzle's direction in 60° steps from the facing (default 0; a fan of 3 is muzzles in front, front-left and front-right with turns 0, -1 and 1). `damage`, `push` and `status` go onto each shot as it is fired, with the shooter's Salted, Enrage and the Fathom step applied then. `recoil` slides the shooter that many hexes straight back as it fires (its own movement: no shell break, Bumps apply). `bend_towards_target` picks the side of the projectile's bend at declaration. A Shoot's `offsets` stay empty; its telegraph is the path of every shot. Until `ProjectileData` is in the engine, a rolling monster shot is set on the intent itself: `projectile_range` (above 0: on resolve the owner rolls a shot down its facing, and down each further facing of a party-scaled swing, instead of hitting its `offsets`, which stay as the lane its telegraph shows), `projectile_id` (its art, `rolling_keg`), `reversible` (a hero hit turns it once), `return_damage` (what a turned shot deals its owner) and `projectile_max_live` (shots of this intent one owner may have rolling: the Vat-Mother's Keg, 6). A **Charge** intent sets `charge_range` (above 0: on resolve the owner walks that many hexes down its facing and stops at the first unit, wall, canal or edge; the unit it meets takes `damage` and `push`; `offsets` stay as the lane the telegraph shows: the Slag Hauler). `grant_guard` plates the neighbouring monster with the most HP with that Barnacle guard (the Riveter). `lay_terrain` with `lay_terrain_bells` lays that terrain on every open hex of the intent (the Unrung's slag pours). Objects that block lines stop aimed intents behind them. A building hex stops an aimed intent and is hit. A wall does not stop a monster's aimed offsets. `pair_line` (Witness tape): hexes strictly between the owner and its partner when they share a hex line at least 2 apart; off the line the tape hits nothing. `wall_to_wall` (the Auditor's rows): an aimed ray from the owner to the arena edge; a building still stops it. Night 5 intents also carry `support`, `interruptible`, `push_turn`, `spawn_enemy` with `spawn_damage`, `shift_bell` with `target_note` and `shift_away`, `empower_intent`, `hits_all_sides` and `from_edge`.
- **EnemyData** (`data/enemies/`): `max_hp`, `threat`, `move`, `canal_born`, `canal_bound` (own movement, pushes and pulls stay on canal and wellspring hexes; a stop at the canal edge deals no Bump), `elite`, `boss`, `intent`, `snap_intent`, an optional `alternate_intent` (the monster alternates `intent` and it, starting with `intent`; unused while `routines` is set), `guards`, `routines` (below), `max_live_projectiles` (3: a Shoot step that would pass it waits), `start_statuses` with parallel `start_status_stacks` (applied when the monster is placed; the Brinebloat's Proving 2), `phases` (bosses only; while set, each phase supplies the intent, alternate, snap and guards), and `party_scale` (`PartyScaleData`, Old Gloam), `split_into` with `split_count` and `split_on_hit` (one hit that takes at least `split_on_hit` HP, killing it or not, removes the monster and places `split_count` of `split_into` on the nearest free street hexes, in its wave: the Head of Froth splits into 2 Froth Dollops on 4), and `extra_bell` (bosses only, optional: an `ExtraBellData` for an off-sync Bell that runs for the whole fight). Night 3 flags: `immovable` (the Unrung and the Galley Press: no pushes or pulls; Night 3 also clears the Galley Press's own steps), `prefers_buildings` (the Repossessor walks to the fight's building), `pairs` (Witness clerks pair with another of the same id) and `indemnity` (the Auditor co-signs with its nearest adds). A boss's `threat` is 0: it is not bought from the mix. Night 5 adds `off_board` (the Leviathan: no hex, cannot be targeted or killed).
- **PartyScaleData** (`data/party/old_gloam_party.tres`, `vat_mother_party.tres`, `auditor_party.tres`, `unrung_party.tres`): tables indexed from 1 hero alive at fight start. `toll_rings` (1, 2, 2, 3, 3, 4), `clapper_hits` (1, 1, 2, 2, 3, 3), `toll_spawns` (1, 2, 4, 7, 8, 10), `add_hp_percent` (0, 0, 150, 300, 350, 400, applied to every add and not to the boss), `attention_bells_sooner` (0, 0, 1, 1, 2, 2), `add_cap_base` (4) and `add_cap_per_player` (4). `ring_intent_ids` names the Toll Rings. `swing_intent_ids` names Clapper Swing. Backswing is not in that list. The count is heroes not downed when the battle is constructed. `clump_heroes` (2) is how many heroes one of those hits must catch before it spawns `clump_adds` (1) of `clump_add` (a Spawnling). One resolving intent spawns that many, not one per hero. 0 heroes turns it off, and a null `clump_add` spawns nothing. The add takes the first free wellspring in arena order, or the nearest free hex in board order when every wellspring is taken, and it does not spawn when that would pass the add cap.
- **RoutineData** (embedded in `EnemyData.routines` or `BossPhaseData.routines`; core rules 6.6, every monster's set in [the monster roster](rules/monsters.md)): `id` (also the key for its tell art and sound), `display_name` (shown on the boss bar and in the Codex), `tell_caption` (the subtitle shown with the tell), `weight`, `steps` (2 to 4 `RoutineStepData`), `no_repeat`, and conditions, all optional and all of which must hold: `hero_within`, `no_hero_within`, `heroes_within` with `heroes_at_least` (the Choir Singer's Call: 2 or more heroes within 4), and `allies_within` with `allies_at_least`, all measured from the hex the monster occupies when it chooses, `hp_below_percent` and `hp_at_least_percent`, `units_in_area_at_least` (other units in the first step that has offsets, counted from the hex step 1's move reaches, aimed at the nearest hero), `self_status` with `self_status_at_least` (the Brinebloat's Proving 4), and `needs_snap` (the Snap limit allows a Snap step in time). A weight of 0 is never rolled. The first routine of a monster has no conditions and is the fallback when nothing else matches. A monster with `routines` set ignores `intent` and `alternate_intent` except as the basic attack the Codex and the reference tables show; a monster with none declares `intent`, alternating with `alternate_intent` when it has one. Every enemy file and every boss phase carries routines. `same_hexes` reuses the marked centre stored when the previous step was declared. A leap lands on that centre when it is free, otherwise the nearest free neighbour in direction order. A `same_facing` step that is not rooted moves only forward along the stored facing.
- **RoutineStepData**: `kind` (`ATTACK`, `GUARD` for a Riposte step, `QUIET`), `intent` (`IntentData`; for a quiet step, one with no offsets, which may still carry `self_status` or `ward_allies`), and the flags `rooted` (no move before declaring), `same_facing`, `same_target` and `same_hexes` (core rules 6.6). `is_payoff` marks the routine's payoff step for telemetry and the Codex. `toll_big_hit` shortens that step's telegraph to `gloam_toll_warning_percent` (70) of its normal warning, in ticks, and the hit resolves on that tick. A fallback intent keeps the full warning. The percent is `RulesData.gloam_toll_warning_percent`.
- **BossPhaseData** (embedded on a boss): `hp_below_percent` (the phase is active once `hp * 100 < percent * max_hp`), `intent`, `alternate_intent`, `snap_intent`, `guards`, `opening_intent` (declared at the break, from the boss's current hex), `routines` (played in the listed order, the first at the break; when set they replace the intents above, and the first routine's step 1 is the opening), `adds`, `seal_wellsprings` and `hold_until_mould_break` (the next phase waits until this phase's Mould shatters, even if HP has already dropped: the Unrung). A break cancels the live intent, replaces the guards (a phase with no Barnacle or Mould clears the shell), and plays every crossed notch in order. Damage past a notch is kept. A hit that reaches 0 HP kills the boss and does not open another phase. A Snap does not advance the alternation. A break on a Bell uses the intent's normal warning; a break between Bells is due one Bell later, so the warning stays at least that long. An opening heavy intent centres on the highest-HP hero, clamped into `marked_range`.
- **ExtraBellData** (embedded on a boss's `EnemyData.extra_bell`; core rules 2.3): an off-sync Bell that gives monsters extra turns. `id` (`gloam_bell`, also the key for its bell-heart art and toll sound), `display_name` ("Gloam Bell", shown in the Codex and the toll subtitle), `period_bells` (a fraction stored as `Vector2i(numerator, denominator)`: Old Gloam 8/3), `offset_bells` (0.5: the first toll comes this many Bells after the boss's first game Bell), `min_gap_seconds` (0.5: a toll that would land closer than this to a game Bell rings this long after that Bell instead; only that toll moves) and `min_warning_bells` (0.5: an intent is due only on a monster turn at least this long after it was declared; 0 turns the floor off). Toll *k* rings at the first Bell + `offset_bells` + *k* × `period_bells`, each converted to ticks from the start and rounded to the nearest tick, so tolls never drift (8/3 of a 5.0 s Bell is exactly 400 ticks). Both values are in Bells, so they scale with `bell_seconds` and game speed. The Gloam Bell runs in every phase and stops when the boss dies. A toll runs only Bell steps 3 and 7 (due monster intents resolve, then monsters move and declare and advance routine steps); hero-side clocks ignore it. `data/enemies/old_gloam.tres` does not carry `extra_bell` yet, so no fight runs the Gloam Bell today.
- **BossAddsData** (embedded on a phase): `enemies`, `threat_percent` of the 1-player add budget, and either `every_bells` / `first_bell` / `batch` (the unscaled batch; Old Gloam's `toll_spawns` replaces it, so one player surfaces 1 Spawnling on Bells 3, 6, 9, …) or `surface_bells` (spread from the phase break). p is the players alive at fight start. One enemy type spends as many as its threat divides. Several types split the share into equal threat: the greatest total at most half the share that every type's threat divides. Threat that split does not spend rounds up to one Spawnling. The last phase that has adds receives whatever earlier phases did not take. That 1-player list is repeated once per player. At most `add_cap_base + add_cap_per_player × N` adds are alive at once (Old Gloam: 4 + 4N); the boss does not take one of those slots, and the ordinary monster cap does not cut the toll short. The rest stay queued until one dies. A toll larger than the open wells still surfaces on that Bell: the wells take the first adds and the rest take the nearest free hex. Adds in that fight reach the routine attention wait `attention_bells_sooner` Bells sooner. The boss's own routines do not. Toll rings and Clapper hits are the `PartyScaleData` tables: 1 / 2 / 3 / 4 concentric rings for p = 1 / 2 or 3 / 4 or 5 / 6, and each Clapper Swing hits ceil(p/2) heroes. Backswing stays one line. `seal_wellsprings` drops adds that have not surfaced.
- **GuardData** (`data/guards/`): `kind` (`RIPOSTE`, `BARNACLE` or `MOULD`). Riposte: `when` (`NO_HERO_IN_REACH`: taken at step 7 instead of an intent when no hero is in reach of the monster's intent after it moves; `AFTER_SNAP`: taken at the first Bell after its Snap resolves) and `parry_damage` (2). Barnacle: `shell` (shell points at spawn, or when a boss phase grants it), `reflect_damage` (1, for a hit the shell absorbs entirely) and `break_damage` (4, a single hit that breaks the whole shell). Pushes and pulls that move the monster, Bumps and skid collisions also break the shell. Mould: ordinary cards cannot crack it, every absorbed hit reflects `reflect_damage`, and a monster body charged, pushed, skidded or Bumped into it, or a Pick, shatters it. `riposte_unreached` (Drowned Citizen), `riposte_after_snap` (Bell-Jar Abbess and Old Gloam's last phase), `barnacle_3` (Lamprey), `barnacle_4` (Dredger), `barnacle_6` (Old Gloam's Cracked phase), `riveter_plate` (the Riveter's Barnacle 3) and `mould` (the Unrung).
- **SummonData** (`data/summons/`): `max_hp`, `duration_bells`, `move`, `cap` (with `cap_replaces_oldest`, placing one more puts out the owner's oldest instead of being refused: lamps), an optional `intent`, and for objects that tend allies each Bell `bell_heal_adjacent_allies` and `bell_faces_adjacent_heroes` (faces given each Bell, such as Simmer's 1 Ward face). Lamps use `bell_status_monsters` within `bell_status_radius` (applied after statuses tick, so it lasts to the next Bell) and `melts_butter_adjacent`. Objects can span 2 hexes with one HP pool (`span`), block lines (`blocks_lines`), hit adjacent monsters when placed (`land_damage_adjacent_monsters`; a lamp deals 1), and punish units bumped into them (`bump_extra_damage`, `bump_status`, `bump_status_stacks`). `on_death_faces` of kind `on_death_face` go to the owner's Tray when the summon is killed (once, even if it spans 2 hexes). Running out of Bells does not grant them, and a downed or ghost owner gains none. The tin lamb grants 1 Motion face. `bell_butter_adjacent` butters every empty hex beside the object as it lands and at each Bell, as its owner's butter; `bell_thump_from_force` makes it deal, at each Bell, the Force filled into the card's [F] socket as damage to the adjacent monster with the least HP (Butter Churn).
- **EncounterData** (`data/encounters/`): `enemies` with matching `counts`, `elite` and `elites_by_players` (elites by player count, each replacing its threat in the mix), and the `arenas` it can use. `exact_mix`, when set, keeps `counts` as the 1-player mix and scales them only by the party threat multiplier and Fathom, instead of filling the standard threat budget. Campaign tides set it. `max_bells` is the opening wave's bell cap, counted from Bell 0; 0 means no cap. `next_waves` is an array of `WaveData` fought in the same battle after the opening mix. A one-wave fight (the standard encounter, a boss, a test with no later wave) leaves both empty. A boss fight sets `boss` and `add_threat_percent` instead of the mix: the boss is on the board at Bell 0. That percent of the 1-player threat (Fathom applied, the party threat curve not applied) is spent on the adds named by its phases, and the resulting list is repeated once per player. `objective` (core rules 10.1: `CLEAR`, `DEFEND`, `HOLD`, `PROTECT_CITIZENS` or `DESTROY`; the standard encounter is `DEFEND`). Night 5 also sets `rhythm`, `leviathan_surge`, `rhythm_goal`, `off_board`, `citizen_count`, `citizen_hp`, `destroy_hp`, `destroy_elite`, `destroy_bells`, `brass_early` and `weight_signs_set`. `sim_runner` selects one with `--encounter id`.
- **WaveData** (`wave_data.gd`): one later wave at 1 player and Fathom 0. `id`, `max_bells` (bells from the Bell that wave surfaces; 0 means no cap), `enemies` and `counts`. Counts scale like an exact-mix encounter. The wave is shuffled with the fight RNG when its breather starts.
- **ArenaData** (`data/arenas/`): `radius`, `district` (the art set its tiles and backdrop come from, `brewery_wharves` for Night 2, `chancery_cut` for Night 3, `foundry_locks` for Night 4 and `the_constant` for Night 5; empty uses the shared tiles). Night 5 arenas also list `tuning_objects`, and a Protect or Destroy fight lists `citizen_spawns`, `citizen_exit` or `destroy_hex`, and hex lists for `canal`, `walls`, `buildings`, `wellsprings`, `hero_spawns` and `monster_spawns`. `streets`, when not empty, replaces the radius: the map is exactly those street hexes plus the listed canal, wellspring, wall and building hexes (the Road at Dusk lane). A hex in `buildings` is a building even if it is also listed as a wall. Each building hex blocks movement and lines; in a fight whose `EncounterData.objective` is Defend or Hold (core rules 10.1) it also starts at `building_hp`, and otherwise it has no HP. The three Lockhaven arenas each list a line of 3 building hexes on the rim behind the hero spawns. Each Night 1 fight arena does the same on the north rim: Lamp Quay and Brewer's Steps at (0, −4), (1, −4) and (2, −4); Tallow Lock at (0, −5), (1, −5) and (2, −5); the Sunken Steps at (0, −6), (1, −6) and (2, −6). Tallow Lock's gate is a wall along r = 0 from q = −5 to q = 5 except the street hex (0, 0). South of that row, one street hex has at least three adjacent monster spawns that are also street: the dry basin.
- **ModifierData** (`data/modifiers/`): `kind` (`OMEN`, `EASING`, `BURDEN`, `BOON`), `unlock` (an Omen's campaign night to clear; Easings unlock on a lost fight; Burdens and Boons are always open), and the rule overrides it applies (Bell length, game speed, cooldown percent, max HP percent, revive rules, friendly damage and others).

## Projectiles

`core/data/projectile_data.gd`, stored in `data/projectiles/` ([projectiles](rules/projectiles.md)). A `ProjectileData` says how a shot moves and looks; what it does on a hit comes from the intent or card that fires it. Every projectile moves at the one speed in `RulesData`.

| Field | Meaning |
| --- | --- |
| `id`, `display_name` | Id (also the key for its art and sounds) and the name shown in tooltips and the Codex. |
| `range_hexes` | How far it can reach, counted from the hex it was fired from; the muzzle is 1. 6 for every projectile today. |
| `turn_after_steps` | 0 for a straight shot. Otherwise the shot turns 60° after this many steps (the Corpse-Light: 2), once. |
| `knockdown_min_hexes` | A unit that is not Canal-born moved at least this far by the shot's push loses its live intent. 0 means never. |
| `melts_butter` | Butter on each hex it crosses and the hex it hits melts. |
| `hits_buildings` | Set for monster shots: a building that stops the shot takes its damage. Hero shots leave it false. |

Files: `bilge_gob`, `corpse_light` (bends after 2), `corpse_light_straight` (the Lure routine's straight shot), `round_shot`, `ember` (Will-o'-the-Wick), `clinker` (Shovel a Clinker) and `drift_log` (Drift Log). None of them, and none of the shooters, is in `data/` yet: hero cards launch shots through `CardData.projectile_range`.

A live projectile in the battle state holds: its `ProjectileData`, owner (a monster id or a hero id), hex, facing, steps taken, the turn side if it bends, `damage`, `push`, the card's element and rare symbol effects for a hero shot, whether it is holding this step, and the order it was fired in. It is part of the state hash.

**In the engine today.** Hero shots are in `core/battle/battle_projectiles.gd`. A card with `CardData.projectile_range` launches one; its own effects land on the first unit it hits, and its Enrage lands on that monster. The shot steps on the `projectile_step_bells` and `projectile_step_offset_bells` grid, clashes with another shot that steps into the same hex or swaps hexes with it, stops at a wall or at the end of its range, and hits a unit that walks onto it at once. A shot with Steam on its card melts the butter on each hex it crosses. A hero has at most `hero_projectiles_max` shots, held ones included. A card with an `anchor_summon` launches from the hex beside that object along the chosen line (Will-o'-the-Wick from a lamp), and `SocketData.bonus_muzzle` starts the shot further along it. Monster shots are the intent fields above: a resolving `projectile_range` intent rolls its shots through the same steps and clashes, a shot of a `reversible` intent is turned by a hero hit (`BattleProjectiles.turn_at`, called with the hexes of every card play, or a hero shot meeting it; [projectiles 4.5](rules/projectiles.md#45-kegs-shots-a-hero-can-turn)), and events `PROJECTILE_TURNED` and, for a split, `UNIT_SPLIT` report them. `ProjectileData` is not in the engine yet.

## Between-fight decks

`core/progression/run_deck.gd` (`RunDeck`) is a hero's copy of its class's keepsakes, deck and bags for one Night. It is built with `RunDeck.from_class()` and turned back into a `ClassData` for a fight with `to_class()`. `validate(rules)` checks hand size and keepsake count against `RulesData`. Bag trades between fights go through it; it refuses a 5th bag.

## Campaign nights

Night content lives under `data/campaign/`. `NightData` (`night_data.gd`) is one night and points at the other resources, so adding a tide or a node is a data edit.

| Resource | Script | Role |
| --- | --- | --- |
| `DistrictMapData` | `district_map_data.gd` | The Night's chart. `nodes` play in order; there are no branches. |
| `MapNodeData` | `map_node_data.gd` | One fight of the Night: `kind` (`FIGHT`, `BOSS`), `objective` (core rules 10.1), `building`, `threat_percent`, `arena`, `tide_ids`, `blurb`. Night 5 Protect and Destroy nodes also set `citizen_count`, `destroy_hp`, `destroy_bells` and `destroy_elite`. |
| `NightData` | `night_data.gd` | One night: `map`, `tides`, `intro`, `approach`, `outro`. Night 5 sets `rhythm` and `leviathan_surge`. |
| `RhythmGoalData` | `rhythm_goal_data.gd` | The Precentor finale: song table, clean opening Bells, Slumber meter size and start, and the win "boss beaten and meter full". |
| `TuningObjectData` | `tuning_object_data.gd` | A Night 5 Tuning Weight: hex, shift amount, settle time, and whether the night draws the sign. |
| `TideListData` | `tide_list_data.gd` | The night's tides, plus `fallback_from` / `fallback_to` enemy ids. |
| `TideData` | `tide_data.gd` | One wave of a node, at 1 player: `enemy_ids`, `counts`, `threat`, `max_bells`, `lesson`. `max_bells` is bells from the Bell that wave surfaces before the next wave is due; 0 means no cap. The node's tides become one fight: the first tide is the opening mix, and each later tide is a `WaveData` on `EncounterData.next_waves`. |
| `StorySequenceData` | `story_sequence_data.gd` | Intro, approach or outro. `panels` are `StoryPanelData` (`picture`, `caption`, optional `art`). `road_before_panel` (-1 for none) is the panel the Road at Dusk is walked before: 7 in Night 1's intro, the bridge. |

`tallow_reach.tres` is the Night 1 chart. `night1_tides.tres` is the tide list. `night1.tres` ties them to `night1_intro.tres`, `night1_approach.tres` and `night1_outro.tres`. Night 2 is `night2.tres` with `brewery_wharves.tres`, `night2_tides.tres` and `night2_intro.tres`, `night2_approach.tres`, `night2_outro.tres`. Night 3 is `night3.tres` with `chancery_cut.tres`, `night3_tides.tres` and `night3_intro.tres`, `night3_approach.tres`, `night3_outro.tres`. Night 4 is `night4.tres` with `foundry_locks.tres`, `night4_tides.tres` and `night4_intro.tres`, `night4_approach.tres`, `night4_outro.tres`. Night 5 is `night5.tres` with `the_constant.tres`, `night5_tides.tres`, `night5_rhythm.tres` and `night5_intro.tres`, `night5_approach.tres`, `night5_outro.tres`. Night 5 unlocks no class. A Night has no reward resource: nothing is picked between fights.

### Night list

`data/campaign/nights.json`, read by `NightList` (`core/campaign/night_list.gd`), lists the campaign's Nights in order (the five Nights of [nights 2 to 5](campaign/nights-2-5.md)). Each entry has `number`, `name`, `boss`, `resource` (the path of the Night's `NightData`, or `""` for a Night that has none yet; such a Night opens a short story intro and the lobby), and optionally `unlock_classes` (class ids that winning the Night opens: the Scrap Shepherd on Night 1, the Underwriter on 2, the Notary of the Deep on 3, the Half-Drowned on 4) and `codex_seen` (Codex keys its story shows before they are playable, which become Seen when it is won: `class/the_half_drowned` on Night 1, `lore/quiet_choir` on Night 2). Nights 1, 2, 3, 4 and 5 have a `resource`. Night 5 opens no class. The class mix of a clear's bags is not stored here: it comes from the Night's number through the score curve of [BagGenData](#baggendata) ([dice 8.5](rules/dice.md#85-rarity-classes)). Night 1 is always open; Night N opens when Night N-1 is cleared.

### Campaign save

`CampaignSave` (`core/campaign/campaign_save.gd`) is one saved campaign. A slot is `user://campaign_slot_N.json` for N from 1 to 3, written through a temporary file and a rename. The file is JSON:

| Key | Type | Meaning |
| --- | --- | --- |
| `format_version` | `int` | 2. A file with a higher value, or none, is unreadable; 1 still loads. |
| `progress`, `difficulty`, `slots` | | The Night index and node, the campaign seed, the difficulty settings and the player seats. See [campaign save](campaign-save.md). |
| `clears` | `{night: count}` | Times each Night was cleared. A Night is cleared when its count is above 0. |
| `best_fathom` | `{night: fathom}` | The highest Fathom a clear was played at. |
| `bags` | `{bag id: bag}` | Every generated bag the pool holds, in `BagData.to_dict()` form (`id`, `name`, `cooldown`, `score`, `rarity`, `colour`, `pattern`, `wear`, `dice`: per die six faces as `{symbol: count}`). Optional; a bag that is not valid, or not in the pool, is dropped on load. |
| `pool` | `{bag id: count}` | The bags the party owns, never the starter bag. Each id is a bag in `bags`. |
| `loadouts` | `{class id: [bag id]}` | Each hero's bags in belt order, at most 4, on keys Q, W, E and R. |
| `unlocks` | `{classes, codex_seen, easings, nights_failed}` | What the campaign has opened: class ids won from Nights (`unlock_classes` in `nights.json`), Codex keys its story made Seen, whether the Easings are unlocked (true after a failed Night) and how many Nights failed. Optional: a format 2 file without it loads with none, then every cleared Night grants its unlocks again, so an older save loses nothing. |

Loading never fails. A missing file is a new campaign, and a file that is not JSON, not a dictionary, has no supported `format_version` or has the wrong types is also a new campaign (`status` is `RECOVERED`, and the file is untouched until the next save). Inside a readable file, entries that name an unknown Night or bag are dropped, and the loadouts are cut to 4 bags and to what the pool holds, so a loaded campaign is always valid. A saved valid campaign loads back with the same `to_dict()`.

A bag can be equipped as many times as the pool holds it, summed over every hero; the starter bag has no limit. `equip_problem()` says why a bag cannot go into a slot, `drop_in()` gives a hero the starter bag when they have no loadout, `release()` returns a hero's bags, and `return_bags()` returns every hero's at the end of a Night.

`BagAwards` (`core/campaign/bag_awards.gd`) asks `BagGenerator` for the bags an award gives: `for_night(cfg, night, party_size, fathom, rng)` for a cleared Night and `for_long_night(cfg, wave, party_size, fathom, rng)` for a Long Night Bell wave, one bag per hero, and `put_in_pool(save, bags)` stores them (`CampaignSave.award_bag`). `LongNightBags` (`core/campaign/long_night_bags.gd`) is the Long Night's side: `is_open(save)` (Night 1 cleared), `take()` a bag for a hero, `award_bell_wave()` and `award_run()` (every 5th wave cleared), `finish_run()` (every hero's bags back to the pool). An in-progress run is stored on the campaign save as optional `long_night`; best score and furthest wave per party size are optional `long_night_best`. Both keys are omitted when empty, so an older save's `to_dict()` is unchanged.

`LongNightData` (`data/long_night/long_night.tres`) holds the wave curve and the mixing, Deepening, surfacing and score numbers. `EnemyData.keywords` includes one role (`fodder`, `line`, `mover`, `artillery`, `heavy`, `support`, `raider`). `EliteAffixData` (`data/long_night/affixes/`) is Barnacled, Riposting, Snapping, Swollen or Inked. A generated fight sets `EncounterData.skip_party_scale`, `threat_budget_override`, `surfacing_bells_override`, `deepening` and, on a Deeper boss, `boss_hp_percent`.


## Road at Dusk

`data/roads/` holds the roads of [onboarding](campaign/onboarding.md), read by `RoadBook` (`core/road/road_book.gd`): `out_the_door.tres` and one Across Town per hero, named by class id. Every script is in `core/road/`. Nothing about a road is in code, so a hero's road is added as data.

- **RoadData**: `id`, `class_id` (empty for Out the Door), `display_name`, `opening` and `arrival` cards with their seconds, `beats`, `kits`, `heckles` (preset canal lines a watcher can voice) and `meeting_night` (the Night whose meeting spot the road ends at: 1 for the six heroes open from the start, 2 to 5 for the hero that Night 1 to 4 unlocks).
- **RoadKitData** (Out the Door only, one per hero): `class_id`, `workplace`, `street`, `keepsakes` and `deck` (the hero's simple starter cards), `socket_faces` (Tray faces for the sockets beat), `start_gauge`, per-beat `street_lines` and `hint_texts` that replace the beat's own (index = beat number, empty = keep), `objects` (`RoadObjectData`, placed on the beat they name), and `ally` with `ally_stop` and `ally_flask` (a hero-specific carter: their own ally for the friendly-fire beat, who stops walking at path step `ally_stop` and throws a lamp-oil flask for `ally_flask` damage each Bell at the monster nearest them, hurting everyone within 1 hex of it).
- **RoadBeatData**: `index`, `title`, `teaches` (`lessons_done` ids), `arena`, `hero_hex`; the hand: `use_kit` (take the walker's kit), `keepsakes`, `deck_order` (top first), `shuffle` (fair draws, for the final fight); the start: `start_hp` (0 = full), `start_gauge`, `tray` and `kit_tray` (add the kit's socket faces); `rolls` (loaded rolls), `waves`, `spots` (work-spot hexes to visit), `ally` (a `SummonData`) and `ally_path` (one hex per Bell); `objects` (`RoadObjectData`: `summon`, `hexes`, placed as the hero's own objects at the start, such as lamps, wheels or lambs); the lines: `street_line`, `edge_hint` (an embedded `HintData` whose `trigger` is one of `RoadRunner.HINT_TRIGGERS`; `hint_card` narrows `aim_card` to one card id), `codex_title`, `codex_note`; the goals: `win` and `gold` (lists of `RoadGoalData`), `fail_bell`; length: `bells`, `target_seconds`.
- **RoadWaveData**: `bell`, `enemy`, `hexes` (one monster per hex). Bell 0 waves are placed at the start.
- **RoadRollData**: `group` (`class_dice` or `satchel`), `at_seconds` (the group's first roll), `faces` (face labels such as `force x3`, one per die in order; `blank` for a Blank), `kit_faces` (use the kit's socket faces).
- **RoadGoalData**: `counter` (one of `RoadRunner.COUNTERS`, such as `all_down`, `spots`, `card_plays`, `class_moves`, `dodged`, `answers`, `overheats`, `ally_home`, `no_hp_lost`, `hp_above`, `events`, `hits`, `kills`, `summons_at_once`) and `at_least` (or `at_most`, when not -1), filtered by `card`, `move_id`, `min_hits`, `kills`, `with_face`, `force_at_least`, `rolls_at_least` (faces from that many rolls), `out_of_telegraph`, `statuses` (one monster with all of them, counted as they stood when hit), `stacks_at_least`, `percent` (`hp_above`), and for the generic counters `event` (a `BattleEvent.Type` name), `key` (text the event's data must hold), `actor_role` and `target_role` (`hero`, `monster`, `summon` or `ally`), `min_amount`, `enemy` (an enemy id) and `gauge_at_least` (the hero's gauge when it happened). `events` counts matching events, `hits` damage to matching targets, `kills` matching deaths and `summons_at_once` the most hero summons standing at once. A beat succeeds when every `win` goal is met and lights Gold when every `gold` goal is met too.
- **DuskVignetteData** (`data/dusk/night_<n>.tres`, `core/road/dusk_vignette_data.gd`): the dusk vignette before that night's story intro ([onboarding 5](campaign/onboarding.md#5-every-night-opens-at-dusk)). `night`, `meeting_spot` (the last shot's line, the same text as `RoadData.MEETING_SPOTS`), `total_seconds` (20, split evenly between the shots), `captions` and `shots` (class id to that hero's line and painting), `together_shot` (the party at the meeting spot) and `default_line` (`%s` is the hero's name) for a hero with no caption. A hero with no painting gets a plain card with their name. Nights 2 to 5 each have a file with their meeting spot, a caption and painted shot for every class (`assets/art/dusk/hero_<class_id>.png`) and a `together_shot` for that night's meeting spot (`assets/art/dusk/night<n>_together.png`); a night with no file has no vignette.

## Tests

`tests/unit/test_data_resources.gd` loads every `.tres` under `data/`, so a broken content file fails CI, and checks the samples against core rules: dice faces, the section 16 numbers in `core_rules.tres`, the Stoker's hand and deck, enemy tiers and the standard encounter. Sample cards outside the Stoker's deck (`amend_the_clause`, `open_the_sluice`, `adjust_the_odds`) are tested in `tests/unit/test_cards.gd`. `tests/unit/test_classes.gd` reads the class table in `docs/classes/overview.md` and checks that every class exists with the listed HP, hand size and keepsakes, has a valid deck, and finishes a sim fight. `tests/unit/test_buildings.gd` checks building HP, intent damage, an aimed line stopping on a building and passing a wall, the marked tie-break, a loss felling standing buildings, and a win saving the ones still up. `tests/unit/test_night1_waves.gd` checks the one-Bell breather, a `max_bells` start while monsters are still up, and that the fight ends only after the last wave. `tests/unit/test_night1_arenas.gd` checks each Night 1 building, the Tallow Lock lane, and the dry basin. `tests/unit/test_bag_gen.gd` checks the bag generator: the data file against the docs, the same seed giving the same bags, the class mix over 1000 seeded draws on Nights 1, 3 and 5 against the docs' weights, legality and landing within 1.2% of the value target. `tests/unit/test_long_night_bags.gd` covers the Long Night drawing bags from the pool, returning them and awarding Bell-wave bags. `tests/unit/test_bag_reveal.gd` covers the 2 × 3 grids, the reveal, the award and pool screens, and the fallback when the rarity art accessors are missing or return null.

## LoreData

`core/data/lore_data.gd`, stored in `data/lore/`. A Codex lore entry of at most about 150 words.

| Field | Type | Meaning |
| --- | --- | --- |
| `id`, `display_name` | | Id and title. |
| `codex_text` | `String` | The lore text. |
| `place` | `String` | District or place, used by the Lore filter. |
| `night` | `int` | Campaign night that unlocks it (0 for none). |
| `unlock_hint` | `String` | Shown while Locked. |
| `always_known` | `bool` | Known from the start. |
| `icon` | `Texture2D` | Optional icon. |

## Codex fields

The Codex reads every content Resource above (see [ui/codex.md](ui/codex.md)). Any Resource may also have optional `codex_text` (flavour shown once Known), `unlock_hint` (shown while Locked) and `keywords` (`PackedStringArray`, matched by search) fields; the Codex uses them when present. A Resource with no `display_name` is left out of the Codex and logged as a content warning.
