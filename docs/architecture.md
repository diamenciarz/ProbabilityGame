# Architecture

This describes the code as it is now and the plan it is built for. Parts marked *planned* do not exist yet.

## Layers

The game is split into three layers. Dependencies only point downward.

```
scenes/ + ui/     render state, play animations, read local input
      |
     net/         carry intents up to the host and events back down
      |
    core/         the simulation: all rules, all state, no Nodes
```

- **core/** is pure GDScript on `RefCounted` and `Resource`. It never touches `Node`, the scene tree, `Input`, wall-clock time or the global random functions. Everything it needs (time, randomness, content) is passed in. This is what lets a fight run headless, in a test, or on a dedicated host with no window, and give the same result every time from the same seed.
- **net/** (*planned*) moves player intents to the host and simulation events back to every peer.
- **scenes/** and **ui/** only send commands into the simulation and render the events that come out. They hold no rules.

Content (dice, cards, classes, enemies, encounters) is defined as custom `Resource` classes in `core/data/` and stored as `.tres` files in `data/`. See [data-formats.md](data-formats.md).

## Hex grid

`core/hex/hex_coord.gd` (`HexCoord`) is the coordinate type for the whole game.

- Pointy-top hexes in **axial** coordinates `(q, r)`. The implicit third cube coordinate is `s = -q - r`.
- A hex is **128 px wide** at 1x (`HexCoord.HEX_WIDTH`). Height is `128 * 2 / sqrt(3)`, about 147.8 px, and rows are 0.75 hex heights apart, about 110.9 px. Art is authored at 2x (256 px wide) and scaled down.
- Hex `(0, 0)` is centred on the pixel origin. `to_pixel()` returns a hex's centre; `from_pixel()` returns the hex containing a point, using cube rounding.
- `neighbors()` returns the six adjacent hexes clockwise from east, and `distance_to()` is the step count between two hexes.

## Time: clock and scheduler

Combat is **time-based**, not turn-by-turn. Time only moves through the simulation clock.

- `core/sim/sim_clock.gd` (`SimClock`) is a fixed-step clock, 30 ticks per second by default. Its owner injects time: `advance(delta)` turns a real frame delta into whole ticks (carrying the remainder), and `step()` advances exactly one tick. Time is an integer tick count, so it never drifts and two machines that step the same number of times agree exactly.
- `core/sim/rng.gd` (`SimRng`) wraps a seeded `RandomNumberGenerator`. All randomness in `core/` goes through it. Its state can be saved and restored, and `fork()` derives independent child streams (for example one per fight).

*Planned:* a scheduler in `core/` that runs on top of the clock.

- **Time-based turns.** Every actor acts when its own timers allow, not in a fixed turn order.
- **Per-card cooldowns.** Each hero has one hand of slots. Playing a card locks its slot for that card's cooldown; when the slot unlocks it draws the top card of the hero's deck. Dice groups keep their own cooldowns. Player timers are independent of the Bell.
- **Telegraph, then execute.** An action is first scheduled as a telegraph event (shown to every player, for example a highlighted target area), then resolves after its telegraph time as an execute event. Players react in the gap.
- The scheduler emits plain event records (telegraphed, executed, damaged, died and so on). Scenes animate from those events; the network layer forwards them.

## Multiplayer: host-authoritative ENet (*planned*)

- 1 to 6 peers over Godot's `ENetMultiplayerPeer`. One player hosts; solo play is a host with no clients.
- **The host is the only machine that runs the simulation.** It owns the `SimClock`, the `SimRng` and all game state.
- **Clients send intents** (for example "play card X at hex Y"), never results. The host validates each intent against the current state and rejects invalid ones.
- **The host broadcasts events and state.** Clients apply the event stream to their local view, and the host sends a full state snapshot on join and whenever a client needs to resync.
- Because the simulation is deterministic from its seed and inputs, the same core code also runs headless for tests and balance runs.

## Camera

Each player has their own local `Camera2D` with its own zoom and position. Camera state is purely local: it is never sent over the network and never affects the simulation.

## Headless simulation runner

`tools/sim_runner.gd` runs batches of fights with no window:

```sh
godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out path.json
```

It calls `FightRunner.run_batch()` in `core/sim/fight_runner.gd`, which forks one RNG stream per fight from the batch seed and gives each fight its own `SimClock`. The output JSON lists the batch seed, tick rate, and per fight its seed, tick count, simulated seconds, an RNG checksum and an outcome. Today every fight is empty (it ticks for 10 simulated seconds and draws one random number per tick). When combat exists, the runner will play real encounters for balance testing. CI runs it twice with the same seed and checks the files are identical.

## Code conventions

- Typed GDScript everywhere. `project.godot` makes untyped declarations an error, and CI runs `tools/check_scripts.sh` to fail on any script that does not parse cleanly.
- Core classes use `class_name` so tests and other scripts can refer to them directly. Scripts run with `-s` (such as `sim_runner.gd`) `preload` what they need.
- Tests live in `tests/` and extend `GutTest`.
