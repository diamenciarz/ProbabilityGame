# Bell & Brine

The game's title is **Bell & Brine**; this repository keeps the name ProbabilityGame.

Co-op 2D top-down hex dungeon crawler for 1-6 players, built in Godot 4.8 with typed GDScript.

Design docs: start with [docs/vision.md](docs/vision.md), then [core rules](docs/rules/core-rules.md), [dice](docs/rules/dice.md), [elements](docs/rules/elements.md) and [classes](docs/classes/overview.md). Screens: [menus](docs/ui/menus.md), the [fight HUD](docs/ui/hud.md) and the [Codex](docs/ui/codex.md).

The first playable slice is in: one standard fight as the Stoker or the Kitchen Witch (see [Play the slice](#play-the-slice)). Technical docs: see [docs/architecture.md](docs/architecture.md) for how the code is organised and [docs/data-formats.md](docs/data-formats.md) for the content Resources.

## Requirements

- [Godot 4.8-stable](https://godotengine.org/download/archive/4.8-stable/) (standard build, not .NET).
- Nothing else: the GUT test framework is vendored in `addons/gut/`.

The commands below call the editor binary `godot`. Replace it with your path, for example:

- Linux: `~/bin/Godot_v4.8-stable_linux.x86_64`
- Windows: `Godot_v4.8-stable_win64_console.exe` (use the `_console` build from a terminal so output is printed)

## Open the project

Start Godot, choose **Import**, and select `project.godot` in this folder. Or from a terminal:

```sh
# Linux
godot --editor --path .
```

```bat
:: Windows
Godot_v4.8-stable_win64.exe --editor --path .
```

The first open imports assets into `.godot/` (git-ignored).

## Run the game

Press **F5** in the editor, or:

```sh
# Linux
godot --path .
```

```bat
:: Windows
Godot_v4.8-stable_win64.exe --path .
```

The main scene `scenes/main.tscn` opens the title screen.

## Play the slice

One standard fight, solo, as the Stoker or the Kitchen Witch: **Title > Play > Standard fight > pick a class > Confirm**. Win or lose, the result screen shows the time, HP lost, cards played and Volleys, and **Back to menu** returns to the title.

Two ways to play:

1. **Windows build.** Open the repository's **Actions** tab, pick the latest green **CI** run, and download the **BellAndBrine-windows** artifact at the bottom of the run page (you must be signed in to GitHub). Unzip it and run `BellAndBrine.exe`. Builds from `main` are also published to [BellAndBrine-releases](https://github.com/diamenciarz/BellAndBrine-releases/releases/latest), and the game updates itself from there (see [docs/versioning.md](docs/versioning.md)). Windows may warn that the file is from an unknown publisher: choose **More info > Run anyway**.
2. **From the editor.** Install [Godot 4.8-stable](https://godotengine.org/download/archive/4.8-stable/), open this folder (see [Open the project](#open-the-project)) and press **F5**.

### Controls

| Action | Keys and mouse |
|---|---|
| Play a card | Click its slot or press **1** to **5** (the Stoker has 4 slots). Cards that need a target then wait for a click on a highlighted hex; right-click cancels. |
| Roll dice | **Q** class dice, **E** Satchel (or click the group) |
| Move | **Shift** (or the Move button), then click a highlighted hex |
| Tap a face | Click a Motion face to Move with it; click a Ward or Star face for Ward; right-click a Star to Move with it |
| Inspect | Hover a card, a dice group or a face for its tooltip; click a unit for its HP and intent |
| Pause | **Esc** or **P** (Esc first cancels aiming). Resume counts down 1 s before the clock runs again. |

Invalid picks are explained on the line above the hand (out of range, needs a face, still cooling down).

### Watch the bot play

```sh
godot --headless -- --autoplay --seed 3 --class kitchen_witch
```

The simulator's batch bot plays one fight through the fight screen's own input, then the game quits: exit code 0 on a win or a loss, 2 on a script error, 3 if the fight stops changing for 10 s. Without `--headless` you can watch it. `--class` defaults to `stoker` and `--seed` to 1.

### Build notes: approximated cards and traits

The fight rules come from `core/` (the same code as the simulator), so the slice plays exactly what the core does today. Where the core does not have a rule from [the class overview](docs/classes/overview.md) or [core rules](docs/rules/core-rules.md) yet, the slice approximates it:

**Stoker**

- **Steam Dash** (the class Move) works as written: up to 3 hexes in a line through units, 2 damage and 1 Pressure to each, 2 Boiler or 2 HP. Tapping a Motion face dashes at once and pays instead.
- **Heat**: the Steam Dash path melts butter, and so do Steam hits from cards and Overheat.
- Boiler, Overheat, Banked Coals, Shovel (Enrage) and Blow the Valve (Recoil 1, after the Boiler resets, so it feeds the next one) work as written.

**Kitchen Witch**

- Built as written: Larder (8-face Tray), Butter Glide and butter, Ladle Lob (including the single-card combo), Simmer's cauldron, Three-Course Supper, Spoil and Jam.

**Both classes and the fight**

- **Dread, Stagger, Brace, Riposte and Barnacle** are live. A Dread intent Staggers a hero who is not Braced.
- **Drawbacks** are all in the core, and the aiming preview shows what each would cost before you commit (core rules 5.8).
- **Enemies**: the Bell-Jar Abbess uses a Slow Dread flower and Riposte after her Snap; the Dredger uses Dread Undertow and Barnacle 4; the Drowned Citizen uses Riposte when no hero is in reach; the Lamprey uses Barnacle 3.
- **Sockets** are filled by the core's auto-fill rule (core rules 5.3); the faces a card will use are ringed in the Tray while you aim. Picking faces by hand is not in the slice.
- A **Star** clicked in the Tray is tapped as Ward; right-click it to Move with it.

## Run the tests

Tests live in `tests/` and use [GUT](https://github.com/bitwes/Gut) 9.7.1. In the editor, open the **GUT** panel at the bottom and press **Run All**. From a terminal:

```sh
# Linux
godot --headless --import                         # once, or after adding files
godot --headless -s addons/gut/gut_cmdln.gd -gexit
tools/check_scripts.sh godot                      # typecheck every script
```

```bat
:: Windows
Godot_v4.8-stable_win64_console.exe --headless --import
Godot_v4.8-stable_win64_console.exe --headless -s addons/gut/gut_cmdln.gd -gexit
```

On Windows, run `tools/check_scripts.sh` from Git Bash: `tools/check_scripts.sh ./Godot_v4.8-stable_win64_console.exe`.

The exit code is 0 when every test passes. Test settings are in `.gutconfig.json`.

## Run the headless simulator

`tools/sim_runner.gd` runs fights through the core simulation with no window and writes a JSON summary. The same seed always produces the same file.

```sh
# Linux
godot --headless -s tools/sim_runner.gd -- --fights 100 --seed 42 --out sim_out/run.json
```

```bat
:: Windows
Godot_v4.8-stable_win64_console.exe --headless -s tools/sim_runner.gd -- --fights 100 --seed 42 --out sim_out/run.json
```

Relative `--out` paths are resolved against the project folder. `sim_out/` is git-ignored.

## Continuous integration

`.github/workflows/ci.yml` runs on every pull request and on pushes to `main`. It downloads Godot 4.8-stable for Linux, imports the project, typechecks every script, runs the GUT suite headless, smoke-tests the simulator and autoplays one fight through the fight screen (`--autoplay --seed 1`). A second job installs the 4.8-stable export templates, exports the **Windows Desktop** preset from `export_presets.cfg` and uploads `BellAndBrine.exe` as the **BellAndBrine-windows** artifact, with the build version stamped in. On pushes to `main` it also publishes the exe and its SHA-256 as a release ([docs/versioning.md](docs/versioning.md)). Any failure fails the build.

## Layout

| Folder | Contents |
| --- | --- |
| `core/` | Pure simulation: rules, hex math, clock, RNG, Resource class definitions. No Node or scene dependencies. |
| `data/` | Content as `.tres` files: `dice/`, `cards/`, `classes/`, `enemies/`, `encounters/`. |
| `scenes/` | Game scenes that render the simulation. |
| `ui/` | Menus, HUD and other interface scenes. |
| `net/` | ENet multiplayer: host and client glue. |
| `assets/` | `sprites/`, `tiles/`, `sfx/`, `music/`, `ui/` art and audio. |
| `addons/gut/` | Vendored GUT test framework. |
| `tests/` | GUT tests. |
| `tools/` | Command-line tools such as the simulator. |
| `docs/` | Design and technical documentation. |

Empty folders hold a `.gdkeep` file so git keeps them.
