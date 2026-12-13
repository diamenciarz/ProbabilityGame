# Networking

Host-authoritative ENet for one fight, 1 to 6 peers. Solo Standard fight, Campaign and Endless do not open a server. Host and Join by IP use `NetSession` on UDP port 24600.

## Lobby

The network lobby is the `net_lobby` screen. `LobbyState` (`net/lobby_state.gd`) is the roster. Each row is a peer id, a name, a class id and a ready flag. At most 6 players. `add_player` refuses a seventh with "The lobby is full (6 players)." `can_start` is true when the roster is not empty and every row is ready. Two players may pick the same class.

`LobbyRoom` (`net/lobby_room.gd`) sits next to `NetSession` on `MenuApp`. The node path has to match on every peer. The host is the source of truth. A client sends `introduce` (its name), `request_class` and `submit_ready`. The host updates the roster and broadcasts `apply_roster`. A roster RPC whose sender is not peer 1 is ignored.

Host opens the server, shows this machine's LAN address and the port, then Open lobby. Join connects to an IP and port. The join screen waits 5 seconds (`timeout_seconds`). A refused connection, a full lobby or a timeout shows a message on Play and closes the session. The server accepts 5 clients (`create_server(port, 5)`), so a sixth client never enters the roster. The lobby lists every peer. Each peer picks one of the 10 classes and toggles ready. The host's Start button is enabled only when `can_start` is true.

Start calls `begin_fight(seed)`. `FightSetup` (`net/fight_setup.gd`) carries version 1, the seed, and one class id per peer in peer-id order. The host broadcasts `apply_fight_setup`. A setup RPC whose sender is not peer 1 is ignored, and a wire `unpack` cannot read is ignored. Each peer binds that peer id to a hero unit id: the first row is hero 1, the next is hero 2, and so on, because `Battle` gives the first hero id 1 and spawns heroes before any other unit. The host's screen then loads a local fight from the host's own class and that same seed. It does not hand the battle to `NetSession` and does not start the sim. Other peers store the setup and do not open a fight.

Leaving the host screen, leaving a joined lobby, losing the host, or returning to the title calls `leave()`.

## Session

`NetSession` (`net/net_session.gd`) is a `Node`. `host(port)` and `join(address, port)` use `ENetMultiplayerPeer` on Godot's high-level multiplayer. The server's peer id is 1. `leave()` sets the peer back to `OfflineMultiplayerPeer`.

The default port is 24600, the same value as the network setting `default_port`.

`set_battle()` gives the peer its `Battle` before the fight. Every peer needs the same setup and seed. The lobby sends that setup. This layer does not send a snapshot or the event stream. A client that connects after the first tick is not caught up.

`start()` runs the host from `_process` at the battle's tick rate, at most 8 ticks in one frame. `pump_tick()` steps once. Tests use that.

The session's node path has to be the same on every peer. Godot checksums `@rpc` method names, so every peer runs this script.

## Commands

A client `submit(cmd)` calls `submit_command` on the host (`@rpc`, any peer, reliable). The host's own `submit()` stays in a local queue.

On each sim tick the host sorts the queue by sender peer id, then by that peer's send sequence, stamps each command with the host's current tick, calls `Battle.submit()`, and `step()`s once. It broadcasts `apply_tick` (any peer, reliable, sender must be peer 1) with those commands packed by `BattleCommandWire`, and a state hash or an empty string.

Clients do not step on a clock of their own. `apply_tick` submits the broadcast commands and steps once. Pause and resume still take effect inside `submit()`. `Battle` rejects a pause whose `player_id` is not `host_player_id`.

A dictionary `BattleCommandWire` cannot read is dropped and not broadcast. A well-formed command is submitted even when `Battle` will reject it, so both peers record the same rejection.

Once heroes are bound, the host drops a command whose `actor_id` is not the sending peer's hero. That command is not queued and not broadcast. `rejected_foreign` counts those drops. Pause and resume are not hero commands: they are still queued, and `Battle` still rejects a pause whose `player_id` is not `host_player_id`. Before a setup is bound, hero commands are accepted as before.

## Command wire

`BattleCommandWire` (`net/battle_command_wire.gd`) packs and unpacks every `BattleCommand` field. Version 1 (`v`) carries `type`, `tick`, `actor_id`, `seq`, `group`, `card_id`, `slot`, `target_id`, `hx`, `hy`, `direction`, `face_uids`, `face_uid`, `star_as`, `option` and `player_id`.

`type` is the `BattleCommand.Type` ordinal. `star_as` is the `Face.Kind` ordinal. `StringName` fields are strings. `hx` and `hy` are the target hex. `face_uids` is an array of ints. `unpack` returns null when `v` is not 1, or when `type` or `star_as` is out of range. Any other missing field uses the default from `BattleCommand.new()`. Extra keys are ignored.

## State hash

`BattleStateHash` (`net/battle_state_hash.gd`) is the hex SHA-256 of `snapshot()`. The first line is `v1`. The same state produces the same string on every run and every peer.

The snapshot lists the clock tick and paused flag, the RNG seed and state, the battle counters (including the wave index, the Bell that wave surfaced, and that wave's roster size), setup ids (rules, encounter, seed, fathom, host, heroes, modifiers), board cells and overlays (terrain, butter, flood, buildings), every unit with statuses, hero clocks, hand, tray and rites (and that unit's wave index), intents, both spawn queues (each spawn's wave index), pending commands, the counters the next tick continues from, and the event log.

It leaves out `Board._parents` (pathfinding scratch), the clock's frame accumulator, the effect and movement helper objects, and `ANSWER_TRIGGERED` events. Those helpers only point back at the battle. The omitted event is the +1 pop: hero, card and one telegraph hex. Both peers still apply the same +1, so the hash does not need the pop.

The host sends the hash every 30 ticks and on the tick the fight ends. The client hashes after applying that tick. A match increments `hash_ok_count`. A mismatch increments `desync_count`, emits `desynced`, and does not repair the client.

## Tests

`tests/unit/test_battle_command_wire.gd` round-trips every command type. `tests/unit/test_battle_state_hash.gd` checks that the same seed and commands hash the same, and that another command or seed does not. `tests/unit/test_net_session.gd` runs two ENet peers in one process on localhost, plays a short scripted fight, and asserts the hashes match. It also connects five clients and checks that a sixth is refused, and that a bound peer's command for another hero is dropped while a pause is not. `tests/unit/test_lobby_state.gd` covers add, remove, class, ready, `can_start` and a full roster. `tests/unit/test_lobby_loopback.gd` runs a host and a client in one process on localhost and checks that the roster matches, and that Start's setup arrives with the same seed, classes and hero ids. Set `BELL_LOBBY_LOOPBACK=0` to skip that test. `tests/unit/test_fight_setup.gd` round-trips the setup wire and checks hero ids against a built battle. `tests/unit/test_net_lobby_art.gd` builds the lobby with the plaque art and again with the art missing. CI runs these with the rest of the GUT suite.

## Design numbers

1. Wire version is 1. `type` and `star_as` are enum ordinals. The target hex is `hx` and `hy`. `face_uids` is an array of ints.
2. At most 6 peers: the host and 5 clients (`create_server(port, 5)`). The default port is 24600.
3. The host steps at the battle's tick rate (30 Hz from the rules), at most 8 ticks per frame. Commands queued since the previous tick are submitted at the start of the tick, then the host steps once.
4. The host replaces `tick` with its current tick. Commands on that tick are ordered by sender peer id, then by that peer's send sequence. The host's peer id is 1.
5. The state hash is SHA-256, hex, of snapshot `v1`, every 30 ticks and when the fight ends.
6. The lobby syncs the roster (name, class, ready). Start sends the fight setup: version 1, the seed, and each peer's class id in peer-id order. It does not send a snapshot or the event stream. A late join is not caught up. A desync is reported and left as it is. The host's screen loads a local fight for the host's class only. Other peers do not open a fight, and the sim loop is not started.
7. Malformed wires are dropped. A bound peer may command only its own hero (unit id 1 for the first roster row, then 2, and so on). Any other hero command is dropped and not broadcast. Pause and resume are not hero commands. `Battle` still checks them against `host_player_id`. Before a setup is bound, hero commands are accepted.
8. Host and Join by IP open `NetSession`. Solo Play does not. A seventh player is refused.
