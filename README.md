# Bell & Brine

The game's title is **Bell & Brine**; this repository keeps the name ProbabilityGame.

Co-op 2D top-down hex dungeon crawler for 1-6 players, built in Godot 4.8 with typed GDScript.

Design docs: start with [docs/vision.md](docs/vision.md), then [core rules](docs/rules/core-rules.md), [elements](docs/rules/elements.md) and [classes](docs/classes/overview.md). Screens: [menus](docs/ui/menus.md) and the [Codex](docs/ui/codex.md).

There is no gameplay yet. Technical docs: see [docs/architecture.md](docs/architecture.md) for how the code is organised and [docs/data-formats.md](docs/data-formats.md) for the content Resources.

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

The main scene `scenes/main.tscn` currently shows a placeholder screen.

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

Relative `--out` paths are resolved against the project folder. `sim_out/` is git-ignored. For now each fight is empty: it only ticks the clock and draws random numbers.

## Continuous integration

`.github/workflows/ci.yml` runs on every pull request and on pushes to `main`. It downloads Godot 4.8-stable for Linux, imports the project, typechecks every script, runs the GUT suite headless and smoke-tests the simulator. Any failure fails the build.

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
