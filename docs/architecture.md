# Architecture

This describes the code as it is now and the plan it is built for. Parts marked *planned* do not exist yet.

## Layers

The game is split into three layers. Dependencies only point downward.

```
scenes/ + ui/     render state, play animations, read local input, menus
      |
     net/         carry commands to the host, and commands plus a state hash back
      |
    core/         the simulation: all rules, all state, no Nodes
```

- **core/** is pure GDScript on `RefCounted` and `Resource`. It never touches `Node`, the scene tree, `Input`, wall-clock time or the global random functions. Everything it needs (time, randomness, content) is passed in. This is what lets a fight run headless, in a test, or on a dedicated host with no window, and give the same result every time from the same seed.
- **net/** moves player commands to the host. The host applies them and broadcasts the commands and a periodic state hash. See [networking.md](networking.md). Menus do not call it yet.
- **scenes/** and **ui/** only send commands into the simulation and render the events that come out. They hold no rules.

Content (dice, cards, classes, enemies, encounters) is defined as custom `Resource` classes in `core/data/` and stored as `.tres` files in `data/`. See [data-formats.md](data-formats.md).

## Hex grid

`core/hex/hex_coord.gd` (`HexCoord`) is the coordinate type for the whole game.

- Pointy-top hexes in **axial** coordinates `(q, r)`. The implicit third cube coordinate is `s = -q - r`.
- A hex is **128 px wide** at 1x (`HexCoord.HEX_WIDTH`). Height is `128 * 2 / sqrt(3)`, about 147.8 px, and rows are 0.75 hex heights apart, about 110.9 px. Art is authored at 2x (256 px wide) and scaled down.
- Hex `(0, 0)` is centred on the pixel origin. `to_pixel()` returns a hex's centre; `from_pixel()` returns the hex containing a point, using cube rounding.
- `neighbors()` returns the six adjacent hexes clockwise from east, and `distance_to()` is the step count between two hexes.

## Time: the master clock

Combat is **time-based**, not turn-by-turn. Time only moves through one master clock per fight.

- `core/sim/sim_clock.gd` (`SimClock`) is a fixed-step clock, 30 ticks per second by default. Its owner injects time: `advance(delta)` turns a real frame delta into whole ticks (carrying the remainder), and `step()` advances exactly one tick. Time is an integer tick count, so it never drifts and two machines that step the same number of times agree exactly.
- **Pause.** `pause()` and `resume()` freeze the clock. Every timer in a fight is measured in ticks of this one clock (the Bell, card slot and dice group cooldowns, telegraphs, Tray faces, status and Rite durations, revive channels, bleed-out), so pausing it freezes all of them at once.
- `core/sim/rng.gd` (`SimRng`) wraps a seeded `RandomNumberGenerator`. All randomness in `core/` goes through it. Its state can be saved and restored, and `fork()` derives independent child streams (for example one per fight).

## The combat simulation

`core/battle/` holds the rules engine. `Battle` (`battle.gd`) is one fight. It owns the state (the board, units, intents, clock, RNG and event log) and every public method. Subsystems, built in `Battle._init`, hold the rules and read that state through the fight:

- `BattleEffects` (`battle_effects.gd`) applies elements, statuses, sockets, card effects, Volley scaling and Rites, and ticks statuses and Rites.
- `BattleMovement` (`battle_movement.gd`) is Steps, class Moves, butter, pushes, pulls, swaps and floods.
- `BattleDamage` (`battle_damage.gd`) deals damage, healing, Ward and Rind, credits that damage, and runs Dread's Stagger plus Riposte and Barnacle.
- `BattleIntents` (`battle_intents.gd`) declares, previews, rotates and resolves telegraphs, and runs monster and summon turns.
- `BattleSpawning` (`battle_spawning.gd`) scales the party and the encounter, spawns heroes, monsters and summons, surfaces adds, runs boss phases, and applies building damage and falls.
- `BattleQueries` (`battle_queries.gd`) checks a command, builds the aim preview and card targeting, and describes the Move option. It reads state only.
- `BattleDice` (`battle_dice.gd`) rolls dice, taps faces, fills the Tray and advances cooldown clocks.
- `BattleCards` (`battle_cards.gd`) plays a card: sockets, targets, the hand and the play itself.

Commands, pause and the Bell sequence stay on `Battle`. The Bell calls the subsystems in the core rules 2.2 order. Callers outside `core/battle/` use `Battle` only: each method keeps its name there and forwards to the subsystem that implements it.

Effects and class Moves are handlers, registered by kind and verb. Adding one does not edit `Battle`.

- `EffectRegistry` (`core/effect_registry.gd`) maps an `EffectData.Kind` to an `EffectHandler`. `BattleEffects._apply_effect` checks the effect's option and required socket elements, then asks the registry. Shared handlers live in `core/effects/`, one file per kind: damage, healing, Ward, Rind, push, pull, elements, statuses, terrain, the dice-face verbs and the other kinds any class can play.
- `MoveRegistry` (`core/move_registry.gd`) maps a `MoveData.Verb` to a `MoveHandler`. `choices` lists where the Move can land. `execute` runs after `BattleMovement` has paid the cost. Dash, Jump, Swim, Beat, Leap and Sink share the landing in `TravelMove` (`core/moves/travel_move.gd`). Glide, Swap, Crook and Ride each implement their own.
- Class handlers live in `core/classes/<class_id>/`: the Kitchen Witch's butter and Butter Glide, the Lamplighter's Wick Jump, the Lockkeeper's flood and Lock Swim, the Notary's Substitution, the Bellringer's Early Bell and Carry on the Peal, the Stoker's Boiler gauge, vent and Steam Dash, the Affineur's Ride the Wheel, the Scrap Shepherd's Whistle and Shepherd's Crook, the Underwriter's Double or Nothing and Hedged Leap, and the Half-Drowned's Proving burst, gauge gain and Drag Under. Each class folder has `register.gd`, the only place that class's handlers are registered. `ClassHandlers` (`core/class_handlers.gd`) loads those modules.
- A new shared effect is a new file in `core/effects/` plus one line in `EffectRegistry._shared`. A new class effect or class Move is a new file in that class's folder plus one line in its `register.gd`.

```
BattleSetup (rules, encounter, heroes, Fathom, modifiers, seed)
      |
   Battle.new(setup)
      |
  submit(BattleCommand) ---> step() once per tick ---> events: Array[BattleEvent]
```

- **Command in, events out.** Players and bots only call `submit()` with a `BattleCommand` stamped with the tick it should resolve on: roll a dice group, play a card (by id or hand slot, with a target unit, hex or direction and optional explicit socket faces), the class Move (or Step for a class without one), tap a face, revive, and the host's pause and resume. A command stamped in the past resolves on the current tick. Commands on one tick resolve in submission order. Anything invalid is refused with a `COMMAND_REJECTED` event and changes nothing.
- `step()` runs one tick: advance every hero cooldown and expire Tray faces, resolve the commands due, finish revive channels, then run the Bell sequence (core rules 2.2) on Bell ticks or resolve Snap intents on half-Bell ticks, then check for a win, loss or timeout.
- Every state change appends a `BattleEvent` (`battle_event.gd`): a type such as `DAMAGE`, `STATUS_APPLIED`, `TELEGRAPH_STARTED`, `TELEGRAPH_RESOLVED`, `COOLDOWN_READY`, `CARD_DRAWN` or `BELL`, and for Dread and guards `STAGGERED`, `BRACED`, `RIPOSTE_RAISED`, `RIPOSTE_ENDED`, `PARRIED`, `SHELL_ABSORBED` and `SHELL_BROKEN`, and for buildings `BUILDING_DAMAGED` and `BUILDING_FELL`; a Dread intent's `TELEGRAPH_STARTED` and `TELEGRAPH_RESOLVED` carry `dread` in their detail, the tick, actor and target unit ids, an amount, a key (card, status, group or element id), hexes and a short detail string. `DAMAGE` and `DROWNED` events also carry `source_hero` and `source_card`, the hero and card credited for the HP lost, and a `DAMAGE` whose HP lost is split between sources lists `shares` (`{hero, card, amount}`, adding up to the amount). Scenes animate from these. The network layer does not forward them; peers replay the host's commands and compare a state hash ([networking.md](networking.md)). `event_log()` turns them into plain dictionaries.
- **Damage credit.** Every HP a monster loses is credited to a hero and a card. Direct card damage goes to the card being played. Everything that can deal damage later carries its source when a card creates it: a status (`StatusInstance.source_id` and `source_card`, plus who added each stack), a redirected intent (`Intent.redirected_by` and `redirect_card`), a summon or object (`Unit.summon_card`) and butter laid by a card (`Board.butter_card`). When it later deals damage, the credit comes from that source: a redirected hit from the redirecting card, a summon's intent and its pushes from the summon's card, a skid on butter a monster walked onto from the butter's card, a Pressure vent and its pushes from the card of the last stack. Part of one hit can go to other sources: a status that adds damage (Exposed, Corroded per stack, Salted) credits what it adds to the card that applied it (each Corroded stack to its own card); a gate's extra Bump damage and its Corroded go to the gate's card; a vent at full stacks is split between the cards that added the stacks, in proportion; a forced vent (a card, or a combo whose primer was Pressure) and a combo's detonation give half to the cards that added the primer's stacks. Binding Contract binds two monsters, and damage dealt to one is dealt to the other (no chains), credited to the Contract. The hero who lands a hit keeps all of it as their own damage; a share credited to another hero is that hero's support damage (core rules 16.8). `HeroState.card_stats` keeps, per card, plays, damage (own and support), Volley cards, Volley bonus damage and the indirect part of the damage (anything not dealt by the card's own play).
- **Fine Print.** `planned_intents(hero)` returns one `PlannedIntent` per monster within the hero's `fine_print_range` (0 means the class has none): the intent that monster would declare at the next Bell, chosen by the same plan the Bell executes, read from the board as it stands. The query does not move units, emit events or use the RNG. `planned_hexes()` applies the same line blocking as a live intent, so a building stops the ray and a wall does not. The fight view draws those hexes faintly, with the damage and the word "next", and no order badge.
- **Queries for views and bots.** `check_command(cmd)` returns the reason a command would be refused right now (the same checks, in the same order, as the handlers), or an empty string. `card_targeting(hero, slot)` (`CardTargeting`) says how a hand card is aimed (nothing, a unit, an empty hex or a direction), which hexes are valid picks, the hexes it would hit per direction, the faces auto-fill would socket, and why it cannot be played if it cannot. `move_option(hero, face_uid)` (`MoveOption`) gives the hero's Move: the class Move from its `MoveData` (or the rules' Step for a test hero without one), with its cost text, valid destinations and the hexes each one passes over. `aim_preview(hero, slot, hex)` (`AimPreview`) says what playing a slot at a hex would do right now: whether that hex is a valid aim, the refusal reason from `check_command()`, the hexes it would hit, the allies it would damage, push or pull, and for each drawback a `DrawbackCost` (core rules 5.8): whether it would cost nothing, a line of text, and the slot a Jam would lock, the faces a Spoil would take, the monsters an Enrage would leave alive, or the path a Kick would push the hero along. It also lists guarded monsters that would hurt the hero back (a Riposte parry, or a Barnacle shell that absorbs the whole hit) and the total reflected damage. It uses the same targeting, socket, damage and push code as the play itself. `play_command()` and `move_command()` build the matching commands from a picked hex. All of these read state only (no events, no RNG), so calling them never changes a fight. The class Move is planned by the verb handler's `choices()` (every place the verb can take the hero) and `_plan_move()` (the choice and its cost) in `BattleMovement`, which both the query and the command use.
- **Determinism.** A Battle reads no wall time and no global randomness. The same `BattleSetup` (including `rng_seed`) and the same command list always give the same event log; tests check this.
- **Pause.** A `PAUSE` command from the host (`player_id == setup.host_player_id`) pauses the master clock at once. While paused, `step()` does no game work, the tick does not advance, and every other command is rejected with reason `paused`. `RESUME` starts a countdown (`resume_countdown_seconds` in the rules, 1.0 s) during which the clock stays frozen; when it runs out the clock unfreezes. A paused fight therefore ends with the same result and event ticks as an unpaused one.

### State

- `Board` (`board.gd`): terrain per hex (street, canal, Wellspring, wall, building), one unit per hex, timed terrain effects (Salt Ground, Cheese Slick), butter (Bells left, owner and laying order per hex), reachability with shortest paths, and lines. A building hex blocks movement and lines and keeps its own HP (`building_hp` from the rules, armed at the start of the fight). At 0 HP it falls and the hex becomes street. A loss fells every building still standing (`BUILDING_FELL`, key `loss`). An intent that covers a building emits `BUILDING_DAMAGED` and, at 0, `BUILDING_FELL` with key `damage`. `result()` reports `buildings.start`, `standing`, `fallen` and `saved` (standing hexes on a win, otherwise 0).
- Butter (core rules 8.1): a monster that enters butter by a push, pull or its own walk skids on in the same direction until it would hit a unit, wall or blocked hex (both take `skid_collision_damage`) or has skidded `skid_max_hexes`; its live aimed intents turn to the skid direction. Monsters path around butter unless it is the only way to get closer to a hero. A hero pushed onto butter skids by the same rules, in the push direction, colliding with walls, monsters and allies alike (the `skids` and `skid_collisions` counters count monsters only). A moving summon that enters butter glides to the trail hex nearest the nearest monster. Heroes otherwise glide with their own Move; a pull does not make a hero skid. Butter melts after `butter_bells` Bells, under a hit of a `melts_butter` element, around a Vent, and on an Overheat (`at_max_melts_butter`: the hero's hex and the six adjacent hexes).
- `Unit` (`unit.gd`): heroes, monsters and summons alike: HP, Ward, Rind, statuses (`StatusInstance`), and either `hero` (`HeroState`), `enemy` (`EnemyData`) or `summon` (`SummonData`).
- High Water floods street hexes into canal for a number of Bells (`Board.flood`); units on them are treated as pushed into the canal. Early Bell moves the next Bell earlier, and the Bells after it keep their 4 s rhythm.
- `HeroState` (`hero_state.gd`): the Move and two dice group clocks (`GroupState`), the Tray (`Face` objects), the hand (`CardHand`), the class gauge, running Rites (a Rite ends when its statuses run out or, for a Rite that places an object such as Simmer's cauldron, when the object is gone), downed and ghost state, and per-hero statistics.
- `GroupState` (`group_state.gd`): one cooldown clock. Remaining time is kept in hundredths of a tick so speed changes (Change-Ringing) stay exact integers. It also counts **idle time**: ticks spent ready but unused, which the sim runner reports as lost throughput.
- `CardHand` (`card_hand.gd`): the hero's one hand of slots, the class deck and its discard. Each slot has its own `GroupState`. Playing a card empties its slot and locks it for that card's cooldown, or for `answer_cooldown_percent` of it when the play answers a live enemy intent (kills, cancels, delays, rotates or moves it off a hero; `Battle` compares a snapshot of threats on heroes before and after the play and emits `ANSWER`). When the slot unlocks it draws the top card of the deck (a keepsake slot gets its keepsake back). An empty deck reshuffles the discard with the fight's `SimRng`.
- **Volley** (core rules 13): `HeroState` remembers the tick of the current Volley's first card, how many cards it has, and the units every card so far has hit. An Arts or Calls card that resolves within `volley_window_seconds` of the first card and hits one of those units joins the Volley, and its damage and healing are multiplied by `volley_percents` for its position (rounded half up, before the target's own bonuses such as Exposed or Duet). Any other Arts or Calls card starts a new Volley; Rites neither join nor break one. Each Volley card emits `VOLLEY`.
- `Intent` (`intent.gd`): a declared telegraph with its order number, due Bell, facing or marked hexes, damage and push. The Leviathan Surge is a `canal` intent with no owner unit; `Battle.hostile(it)` is true for monster and canal intents, and `Battle.dread_on(unit)` lists the live Dread intents covering a hero.
- **Dread** (core rules 6.4): when a Dread intent resolves on a hero with `brace_ward` or more Ward, the damage is multiplied by `brace_damage_percent` (`BRACED`); otherwise the hero is Staggered (`STAGGERED`): locked hand slots and dice groups on cooldown gain `stagger_seconds`, and ready slots lock for it and keep their cards.
- **Guards** (core rules 6.5): a `Unit` holds the Riposte `GuardData` it has raised (cleared at the start of every Bell) and its Barnacle `shell`. A hero card that hits a monster in Riposte is parried (`PARRIED`): no damage, no element or status, only its pushes and pulls land, and the hero takes `parry_damage`. Damage to a monster with a shell goes through the shell after every bonus and before Ward (`SHELL_ABSORBED`, `SHELL_BROKEN`).

### Rules as data

Every number comes from Resources (see [data-formats.md](data-formats.md)): `RulesData` holds section 16 of the core rules, elements and combos; statuses, cards, effects, sockets, dice, monsters, summons, gauges, encounters, arenas and modifiers each have their own Resource. Behaviour is chosen by data fields (for example a status with `vent_at_stacks` vents, one with `burst_on_death` bursts). Card, socket and combo effects are lists of `EffectData`, and the effect's `kind` selects the handler registered for it, so most rule changes are data edits and a new kind is a new handler.

The encounter (core rules 11, 16.6) is built by `BattleSpawning`. It spends the threat budget on the encounter's mix, with `elites_by_players` elites each replacing their threat. `start_threat_percent` of it is on the board at Bell 0 and the rest surfaces evenly over Bells 1 to `surfacing_bells`, never past the monster cap of `monster_cap_base + monster_cap_per_player × N`; extra monsters wait and surface as others die. An encounter with `boss` spawns that boss at Bell 0 and queues the 1-player add list (`add_threat_percent` of the 1-player threat, Fathom applied) once per player. At most 4 + 2N of those adds are alive at once. Brinebloats in that list use the same budget: the 1-player count repeated once per player, and they count toward that cap. Crossing a phase's HP notch cancels the boss's live intent, swaps in that phase's guards, and declares the opening intent (`PHASE_CHANGED`). When the boss dies, every other monster flees (`FLED`) and is not counted as killed. Adds still queued or bubbling are dropped.

Monster behaviour (core rules 16.6) is in `BattleIntents`: each monster moves, then declares an intent aimed at the lowest-HP hero it can hit, or moves towards the nearest hero; an aimed line stops on a building and hits it. A wall does not stop that ray. Marked intents pick the placement covering the most heroes, then the one covering more building hexes, then fewer steps. Elites Snap when a hero is adjacent and their Snap is available. A `canal_bound` monster's own steps stay on canal hexes, and a push stops at the canal edge and Bumps. `start_statuses` are applied as it is placed. Summons move towards and strike adjacent monsters.

### Between fights

`core/progression/run_deck.gd` (`RunDeck`) is a hero's deck during a night: keepsakes, the class deck and the Satchel. It adds drafted cards, swaps Satchel dice, removes and upgrades cards at Workshops, builds seeded draft offers, and validates the deck against the limits in `RulesData`. `to_class()` gives the `ClassData` for the next fight. A face etching replaces one face of a Satchel die on that copy.

## Campaign nights

`core/campaign/` is the host's night, still `RefCounted` and `Resource`, with no `Node`. `CampaignRun` (`campaign_run.gd`) is the state machine: intro, the district map, a tide, the reward pick, the workshop, the boss approach, the outro, defeat and retry. Solo play is a host with no clients, so the same run drives a solo night. Screens call it and render the phase; they do not choose the next step.

`NightData` (`data/campaign/night1.tres`) points at the district map, the tide list, the reward pool and the story sequences. A tide is one fight. Winning it advances to the next tide on that node, or to the reward when the node is clear. The Chandlery is a map node between Brewer's Steps and Tallow Lock: entering it opens the workshop, and leaving it returns to the map. Losing a tide sets the run to defeat; retry plays that same tide again, and abandon ends the night.

`current_encounter()` builds an `EncounterData` with `exact_mix` set. Battle then spawns the tide's authored counts, scaled by the party threat multiplier and Fathom, and does not fill them up to the standard threat budget. Enemy ids are resolved through `CampaignCatalog`. Brinebloat, Toll-Taker and Old Gloam resolve to their own resources. An id that is not in `data/enemies/` uses the fallback pair on the tide list (`brinebloat` → `spawnling`, `toll_taker` → `drowned_citizen`, `old_gloam` → `bell_jar_abbess`).

A reward band on the pool says which kinds are offered after each cleared fight: cards after fight 1, cards and Satchel dice or face etchings after fight 2, and relics as well after fight 3. Taking a card or a die goes through `RunDeck`. An etching rewrites one face of a Satchel die. A relic is stored on the run. `volley_window_seconds` (the Brass Metronome) replaces that fight's Volley window; the other Night 1 hooks (`answer_ward_face`, `turnabout_stars`, `first_crack_star`, `bump_bonus`, `duet_bonus`) are carried and listed on the night summary. Mess Tin is offered only when the party has two or more heroes.

Each tide is its own fight. `max_bells` is stored on the tide resource; the fight ends when its roster is defeated, the heroes fall, or the battle times out. The boss tide is Old Gloam's encounter: the boss is on the board at Bell 0 and its three phases supply the intents, the breaks and the adds. The Spawnlings listed beside it on the tide are the stand-in mix, used only when that id falls back to a monster that is not a boss. The Sunken Steps arena keeps every basin hex beside a street hex.

## UI: menus and Codex

`scenes/main.tscn` (the main scene) is `MenuApp` (`ui/app/menu_app.gd`), the root of every screen outside a fight. All UI code lives in `ui/`; it reads content from `data/` and calls `core/` only for `RunDeck` and the data classes. The flow follows [ui/menus.md](ui/menus.md).

```
MenuApp (scenes/main.tscn)
  settings: GameSettings      user://settings.cfg
  unlocks:  UnlockState       user://unlocks.tres
  codex:    CodexIndex        built from data/ at start-up
  session:  MenuSession       choices from Play to the end of a night
  screen stack: MenuScreen nodes, push() / back() / return_to()
```

- **Screens.** Each screen is a script in `ui/screens/` extending `MenuScreen`, registered by id in `MenuApp.SCREENS`: title, play, campaign_slots, city_map, tallow_map, story_intro, endless, host, join, lobby, class_select, deck_view, fight, fight_result, reward_pick, workshop, night_summary, pause_menu, settings, credits, codex. Screens build plain Controls with `UiKit` (`ui/ui_kit.gd`) and set no colours, fonts or style boxes. `back()` lets the screen consume Back first (the Codex link trail, the pause menu) and asks to confirm when `has_unsaved_choice()` is true. The pause menu is an overlay: the screen below stays visible.
- **Input.** `UiInput` (`ui/app/ui_input.gd`) adds the actions in code, so `project.godot` holds none: WASD alongside the arrows, `ui_tab_next`/`ui_tab_prev` (Tab, Shift+Tab, RB, LB), `open_codex` (F1, Select), `pause_menu` (P, Start), and the fight actions and hand slots 1 to 6. `MenuApp._input` turns Tab into tab switching and F1 into opening the Codex at the hovered or focused Control's `codex_key` meta (right-click does the same). Button prompts at the bottom follow the last device used.
- **Flow to a fight.** Play > **Standard fight** sets `MenuSession.quick_fight` and opens class select; Confirm goes straight to the fight, and the result screen goes back to the title. In Endless, or a campaign night that has no `NightData`, Confirm opens the deck view first, and the result screen continues to the reward pick (win) or the night summary (loss). **Night 1** is the host's `CampaignRun`: after class select the story intro plays, then the Tallow Reach map. Each tide starts from the deck view into the fight screen, which builds its `Battle` from that tide's encounter. A won tide either returns to the deck for the next tide, opens the reward pick, or plays the outro. A loss offers retry of that tide or the night summary. The Chandlery workshop is the map node after fight 2's reward. Which classes can be picked comes from the unlock data (starter classes in `data/progression/starter_unlocks.tres`), not from the fight code.
- **Menus and the network.** Host and Join by IP still call `NetStub` (`ui/app/net_stub.gd`): Host shows this machine's IP and port, Join by IP fails with "Networking is not built yet (stub)". The ENet session lives in `net/` and is not instanced by a screen. See [networking.md](networking.md).

### Art swap points

- **Theme.** `MenuApp.THEME_PATH` is `res://assets/ui/theme/bell_and_brine_theme.tres`, the one Theme for every screen. The app root uses it when the file exists, otherwise Godot's default theme, and scales its default font size by the Text size setting. Screens only use its type variations `TitleLabel`, `HeaderLabel`, `RulesText` and `DimLabel`.
- **Title screen.** `MenuApp.TITLE_SCENE_PATH` is `res://scenes/ui/title_screen.tscn`, the art-dressed title. `title_screen.gd` in `ui/screens/` instances it and wires its unique-named nodes: `%PlayButton`, `%CodexButton`, `%SettingsButton`, `%CreditsButton`, `%QuitButton`, `%VersionLabel` and `%NoticeLabel`; it also sets the scene's `motion_enabled` from Reduced motion. The scene holds no navigation. Without it, a plain placeholder with the same node names is built. The router plays `res://assets/sfx/bell_toll.wav` on the Bell bus every `RulesData.bell_seconds` (the Bell slider sets that bus).
- **Icons.** Content Resources with an `icon` show it; until art exists, the Codex uses a round placeholder per category and logs a content warning.

### Codex

`CodexIndex.build(unlocks)` (`ui/codex/codex_index.gd`) scans every `.tres` under `data/` recursively and sorts each by its Resource class: `ClassData`, `CardData`, `DiceData`, `DiceGroupData`, `ElementData`, `StatusData`, `ComboData`, `EnemyData`, `EncounterData`, `ModifierData` and `LoreData` each become one `CodexEntry`. There is no entry list in code, so a new `.tres` appears with no code change.

- Each entry has a key `<kind>/<id>` (for example `card/jab`), a tab (Classes, Cards, Dice, Elements and combos, Enemies, Omens and Easings, Lore), rules text built from the same fields the simulation reads, links (a card to its class, elements, statuses and related combos; a die back to its groups; a combo back to the cards and groups that set it up), filter facets and search text. Statuses, modifiers and class traits list every stored field that differs from its default, so new fields show without code changes. Dice groups show exact Doubles and Jackpot odds by enumerating every roll.
- Two built-in pages: the 8 × 8 combo grid (rows primers, columns detonators) and Telegraphs. Enemy entries draw each intent with `IntentDiagram` in the player's telegraph colours.
- A Resource with no `display_name` is left out and logged. Optional fields `codex_text`, `unlock_hint` and `keywords` are read when a Resource has them.
- **Unlocks.** `UnlockState` (`ui/codex/unlock_state.gd`) is the local player's save: Renown unlocks, sightings, opened entries, Renown per class and best Long Night wave. `CodexIndex.state_of(key)` gives Known, Seen or Locked: starter classes with their decks and dice groups and the base dice (both listed in `data/progression/starter_unlocks.tres`, a `StarterUnlocks` Resource read fresh from data on every start, so opening a class is a data edit), elements and their statuses, modifiers and the built-in pages are always Known; other classes, cards, dice and lore need a Renown unlock; enemies, encounters, combos and other statuses are Seen after one sighting and Known after three. Locked entries show "???" and the icon drawn as a dark silhouette (`UiKit.SILHOUETTE`) with the unlock hint; search matches only their hint.

### Settings

`GameSettings` (`ui/settings/game_settings.gd`) keeps one section per Settings tab in a `ConfigFile` at `user://settings.cfg`, with typed defaults; values of the wrong type are refused and missing keys fall back to defaults. Every change is applied (audio buses, window, V-sync, frame cap, UI scale, key bindings) and saved at once. Key bindings are stored as strings per action (`key:<code>:<shift>`, `joyb:<button>`, `joya:<axis>:<sign>`). Gameplay Hints is All, New only (the default) or Off; Off hides a tide's lesson line on the deck view. Explanations is On (the default) or Off. Damage numbers follow the Gameplay checkbox. Skid-path previews are stored (default on); the fight has no separate skid-path overlay, so the checkbox does not change the board.

## Fight screen

`ui/screens/fight_screen.gd` (`FightScreen`, screen id `fight`) is the fight. It is a pure view and input layer over one core `Battle`: input becomes tick-stamped `BattleCommand`s, and `BattleEvent`s become animations, numbers and sounds. It holds no rules: valid targets, Move destinations and refusal reasons all come from the core queries above, and a command is only submitted when `check_command()` accepts it.

```
FightScreen (MenuScreen)
  session: FightSession      ui/fight/fight_session.gd: Battle, local hero, real time -> ticks, unseen events
  SubViewportContainer > SubViewport
    BoardView                ui/fight/board_view.gd: tiles, butter, highlights, telegraphs, units, numbers, VFX, Camera2D
      UnitView per unit      ui/fight/unit_view.gd: sprite or shape, ring, HP, Ward, statuses
  FightHud                   ui/fight/fight_hud.gd: hero panel, BellDial, dice groups, Move, Tray (FaceView), hand (SlotView)
```

- **Time.** `FightSession.advance(delta)` turns real frame time into whole ticks at the rules' tick rate and calls `Battle.step()` for each, at most 8 per frame. While the Battle is paused `step()` only runs the resume countdown, so pausing freezes every fight timer.
- **Input.** Hand slots (click or keys 1 to n), dice groups (Q, E), the Move (Shift) and Tray faces (click) go through `press_slot()`, `press_roll()`, `press_move()` and `press_face()`; a board click goes to `click_hex()`. A card that needs no pick plays at once; otherwise the screen enters aiming mode, highlights `card_targeting().valid_hexes`, and shows `aim_preview()` for the hex under the pointer: the hexes it would hit, allies it would hurt outlined in Hostile red (friendly fire), a Kick's path and landing hex (red when unsafe), a chain on the hand slot a Jam would lock, a cross on the Tray faces a Spoil would take, guarded targets outlined in red with the damage they would reflect, and one line per drawback above the hand, green when it costs nothing and red when it costs something. A card that plays at once shows the same preview while the pointer is on its slot. The Gameplay settings can hide drawback previews and ally-hit warnings. A refused pick stays in aiming mode and the hint line explains the core's reason. Right-click cancels.
- **Move.** The Move button and Shift ask `move_option()` for the hero's Move and its destinations, so the screen never assumes "move 1 hex". Every class's Move comes from its file in `data/moves/` (Butter Glide, Steam Dash and the rest). A new Move with an existing verb needs only a new `MoveData`; the fight screen offers it with no UI change.
- **Rendering.** Units, butter, terrain and telegraphs are drawn from Battle state every frame; one-off effects (damage and heal numbers, friendly fire, Volley badges on the shared target, impact flashes, VFX, sounds, the slot draw pop) are played from events. Building hexes are a drawn placeholder (a brass house and its HP) until a tile exists; the tile layer redraws on refresh so HP and falls show. Telegraphs show the order badge, damage, speed (Standard, Slow, Snap) and time left, with a countdown ring and fill that grows over the delay. A hero with Fine Print also sees, faintly and with no order badge, the intent each monster in range plans to declare at the next Bell. The Bell dial shows progress to the next Bell and the time until enemies act.
- **Art.** `AssetLookup` (`ui/fight/asset_lookup.gd`) is the one lookup by path for sprites (`assets/sprites/heroes/<class_id>/`, `assets/sprites/enemies/<enemy_id>/`), telegraphs, tiles, HUD art, VFX and SFX. A missing file returns null and the caller draws a shape (or plays nothing). Sprites use scale 0.5 and offset (0, -84) so the feet sit on the hex centre. [art/asset-manifest.md](art/asset-manifest.md) lists which event uses which file.
- **Dread and guards.** A Dread intent draws `ui/telegraphs/dread/dread_hex_fill` and `dread_hex_outline` over its aimed or marked hexes (fallback: a thick red double outline), a skull on its order badge (`dread/dread_badge`, fallback: a drawn skull) and "Dread" in its label; the Leviathan Surge draws as a marked intent with no tether. `dread_warn` plays on declare and in the final 1 s, `dread_impact` on resolve. A monster in Riposte or with a shell shows `ui/icons/guard_riposte` or `guard_barnacle` with the shell number beside its HP bar (fallback: drawn crossed blades and a shell), and the hover text names the guard. `STAGGERED`, `BRACED`, `RIPOSTE_RAISED`, `PARRIED`, `SHELL_ABSORBED` and `SHELL_BROKEN` float a word over the unit and play `vfx/guards/*` and `sfx/guards/*` or `sfx/dread/*` when the files exist.
- **Camera.** The board lives in its own `SubViewport` with a `Camera2D`, so the camera never moves the HUD. `BoardView.fit_camera()` zooms and centres it so the whole arena fits between the HUD bands, and refits when the window size changes.
- **Pause.** Esc or P sends the host's `PAUSE` and opens the pause menu over the fight. Its Resume sends `RESUME`; the core then holds the clock for the 1 s countdown, shown in the middle of the screen.
- **End.** On `BATTLE_ENDED` the screen waits 1.5 s, records the encounter's enemies as Codex sightings on a win, and replaces itself with `fight_result` (time, HP lost, cards played, Volleys, damage, monsters defeated).
- **Autoplay.** `FightAutoplay` (`ui/fight/fight_autoplay.gd`) asks the simulator's `BotPolicy` for each tick's commands and enters them through the same `press_*` and `click_hex` calls a player uses. `godot -- --autoplay [--seed N] [--class id]` (`FightLauncher`, checked by `MenuApp` at start-up) starts a fight this way. Omitting `--class` uses the first class in the class registry: starter classes in the order stored in `data/progression/starter_unlocks.tres`, then every other class in `data/classes/` by id. That first class is the Stoker. The fight runs 30 ticks a frame, and quits when it ends: 0 on a win, loss or timeout, 2 when `ErrorWatch` (a `Logger`) saw a script error, a `push_error`, or any other logged error, 3 when the fight stops changing for 10 s, 1 on bad arguments. Warnings are ignored. A GUT test plays whole fights this way for both slice classes and checks the result equals `FightRunner.run_one()` on the same setup, which shows the screen adds no rules.

## Export

`export_presets.cfg` has one preset, **Windows Desktop** (x86_64, release, PCK embedded in the .exe, no console wrapper, `tests/`, `tools/`, `docs/` and `.claude/` left out). CI exports it with the 4.8-stable export templates, stamps the build version and uploads `BellAndBrine.exe` as an artifact; pushes to `main` also publish it as a release that the game updates itself from (see [versioning.md](versioning.md)).

## Multiplayer: host-authoritative ENet

`NetSession` (`net/net_session.gd`) hosts or joins over `ENetMultiplayerPeer`, 1 to 6 peers. Solo play is a host with no clients. Clients send `BattleCommand`s. The host submits them on its sim tick and broadcasts the commands it applied, plus a SHA-256 state hash every 30 ticks. Each peer runs a `Battle` from the same setup and seed; clients step only from that broadcast and compare the hash. The layer does not send the setup, a snapshot, or the event stream. Details and the design numbers are in [networking.md](networking.md).

The fight is deterministic from its seed and inputs, so the same core also runs headless for tests and balance runs.

## Camera

Each player has their own local `Camera2D` with its own zoom and position. Camera state is purely local: it is never sent over the network and never affects the simulation.

## Headless simulation runner

`tools/sim_runner.gd` runs batches of real fights with no window:

```sh
godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out path.json \
  [--players P] [--classes stoker,stoker] [--fathom F] [--modifiers quick_bells,gentle_fire] \
  [--bot batch|keep1|asap]
```

It calls `FightRunner.run_batch()` in `core/sim/fight_runner.gd`, which forks one seed per fight from the batch seed, builds a party against the standard encounter (`data/encounters/standard.tres`) and plays it out with `BotPolicy` (`core/sim/bot_policy.gd`). Omitting `--classes` fills the party with the first class in that same registry, the Stoker. The bot dodges telegraphs it has had the rules' aim time to read (with Motion faces, the class Move or Step). When it cannot, it taps Ward faces against what lands before the next Bell, up to `brace_ward` against a Dread intent; the `batch` and `keep1` bots first play a self Ward card (Brace) to brace. It rolls dice groups as soon as they are ready, picks targets in reach without hitting allies, plays Rites as soon as they are drawn unless the same Rite is running, and steps towards the nearest monster when nothing is in reach. When nothing is in reach, the class Move takes the hero to a safe destination from `move_option()` at its wanted distance from the nearest monster: 1 for a class whose keepsake is a melee Art (the Stoker's Shovel), otherwise 2. Cards that need more than a target have their own simple plans: Whistle moves the flock in the direction that brings it closest to monsters, High Water floods the hex that drowns or soaks the most monsters without catching an ally, lamps go beside the most monsters, Pilot Flame and Flocking wait for lamps or 3 lambs, Adjust the Odds flips a Crack, else gifts to an ally, else rerolls a low face, Early Bell rings only when no hero stands in a monster telegraph, and Double or Nothing bets on the hero in range with the most Pips. Arts and Calls follow the chosen play policy:

- `batch` and `keep1` never aim a card at a monster in Riposte, and hit a Barnacle shell only with a card whose base damage breaks it or that moves the monster. `asap` ignores guards.
- `batch` (default, the section 16.3 play rule): Answers first, then openings on an Exposed target; otherwise hold until `bot_batch_cards` Arts or Calls are ready, a telegraph on the hero is `bot_batch_telegraph_seconds` from landing, or no locked slot is still coming back, then fire them together as a Volley on the monster most of them can reach (cards that move the target go last).
- `keep1`: Answers and openings first; otherwise the best-value card while more than `bot_keep_ready` Arts or Calls are ready (one more from hand size `bot_keep_extra_from_hand`).
- `asap`: every card the moment it is ready.

The process exits 0 after a successful write, 1 on bad arguments or a write failure, and 2 when `ErrorWatch` (the same logger `--autoplay` registers) recorded a script error or `push_error` during the run. Warnings are ignored. Godot's own process status stays 0 after those errors, so the runner counts them itself. CI's sim smoke step runs this tool directly and fails when that exit code is non-zero.

The output JSON has the batch settings (including the bot policy), a summary and per fight. The summary has win rate, mean fight length, mean length of won fights, mean HP lost per hero, cards per second per hero, Volleys, Volley bonus damage, class Moves, combos fired and fizzled, monster skids, and per card id: plays, damage, indirect damage, Volley cards and Volley bonus damage. A card's damage includes its indirect damage (statuses, redirects, Bumps, vents, combos, summons and Binding Contract; see Damage credit above). Per fight: seed, outcome (`win`, `loss` or `timeout`), ticks, seconds, Bells, threat budget, reward percent, monsters spawned, killed, their damage, skids and skid collisions, combos fired and fizzled, buildings (start, standing, fallen, saved), and per hero: damage dealt, support damage, DPS, damage taken, healing, cards played, Answers, Volleys, Volley cards and bonus damage, Moves, faces spoiled, Jams, times Staggered and braced, cards parried, damage taken from guards (parries and shell reflections), the same per-card table, draws, rolls, faces rolled and expired, times downed, end and max HP, and cooldown idle seconds in total and by clock (`class_dice`, `satchel`, `hand_slots` summed over slots). Batches are deterministic per seed. CI runs it twice with the same seed and checks the files are identical. `tools/sim_parity.sh` runs the same smoke (`--fights 3 --seed 42`) on the current tree and on the parent commit and diffs the two JSON files.

## Code conventions

- Typed GDScript everywhere. `project.godot` makes untyped declarations an error, and CI runs `tools/check_scripts.sh` to fail on any script that does not parse cleanly.
- Core classes use `class_name` so tests and other scripts can refer to them directly. Scripts run with `-s` (such as `sim_runner.gd`) `preload` what they need.
- Tests live in `tests/unit/` and extend `GutTest`. `tests/helpers/battle_fixture.gd` builds small, fully controlled battles (custom arenas, dice with fixed faces, monsters placed by hand).
