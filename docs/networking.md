# Networking

Host-authoritative ENet for one fight, 1 to 6 peers. Solo Standard fight, Campaign and Endless do not open a server. Host and Join by IP use `NetSession` on UDP port 24600.

## Lobby

The network lobby is the `net_lobby` screen. `LobbyState` (`net/lobby_state.gd`) is the roster. Each row is a peer id, a name, a class id and a ready flag. At most 6 players. `add_player` refuses a seventh with "The lobby is full (6 players)." `can_start` is true when the roster is not empty and every row is ready. Two players may pick the same class.

`LobbyRoom` (`net/lobby_room.gd`) sits next to `NetSession` on `MenuApp`. The node path has to match on every peer. The host is the source of truth. A client sends `introduce` (its name), `request_class` and `submit_ready`. The host updates the roster and broadcasts `apply_roster`. A roster RPC whose sender is not peer 1 is ignored.

Host opens the server, shows this machine's LAN address and the port, then Open lobby. Join connects to an IP and port. The join screen waits 5 seconds (`timeout_seconds`). A refused connection, a full lobby or a timeout shows a message on Play and closes the session. The server accepts 5 clients (`create_server(port, 5)`), so a sixth client never enters the roster. The lobby lists every peer. Each peer picks one of the 10 classes and toggles ready. The host's Start button is enabled only when `can_start` is true. Start loads a local fight from the host's class and a new seed. It does not send that setup.

Leaving the host screen, leaving a joined lobby, losing the host, or returning to the title calls `leave()`.

## Session

`NetSession` (`net/net_session.gd`) is a `Node`. `host(port)` and `join(address, port)` use `ENetMultiplayerPeer` on Godot's high-level multiplayer. The server's peer id is 1. `leave()` sets the peer back to `OfflineMultiplayerPeer`.

The default port is 24600, the same value as the network setting `default_port`.

`set_battle()` gives the peer its `Battle` before the fight. Every peer needs the same setup and seed. This layer does not send the setup, a snapshot, or the event stream. A client that connects after the first tick is not caught up.

`start()` runs the host from `_process` at the battle's tick rate, at most 8 ticks in one frame. `pump_tick()` steps once. Tests use that.

The session's node path has to be the same on every peer. Godot checksums `@rpc` method names, so every peer runs this script.

## Commands

A client `submit(cmd)` calls `submit_command` on the host (`@rpc`, any peer, reliable). The host's own `submit()` stays in a local queue.

On each sim tick the host sorts the queue by sender peer id, then by that peer's send sequence, stamps each command with the host's current tick, calls `Battle.submit()`, and `step()`s once. It broadcasts `apply_tick` (any peer, reliable, sender must be peer 1) with those commands packed by `BattleCommandWire`, and a state hash or an empty string.

Clients do not step on a clock of their own. `apply_tick` submits the broadcast commands and steps once. Pause and resume still take effect inside `submit()`. `Battle` rejects a pause whose `player_id` is not `host_player_id`.

A dictionary `BattleCommandWire` cannot read is dropped and not broadcast. A well-formed command is submitted even when `Battle` will reject it, so both peers record the same rejection.

The session does not check that the sending peer owns `actor_id`.

## Command wire

`BattleCommandWire` (`net/battle_command_wire.gd`) packs and unpacks every `BattleCommand` field. Version 1 (`v`) carries `type`, `tick`, `actor_id`, `seq`, `group`, `card_id`, `slot`, `target_id`, `hx`, `hy`, `direction`, `face_uids`, `face_uid`, `star_as`, `option` and `player_id`.

`type` is the `BattleCommand.Type` ordinal. `star_as` is the `Face.Kind` ordinal. `StringName` fields are strings. `hx` and `hy` are the target hex. `face_uids` is an array of ints. `unpack` returns null when `v` is not 1, or when `type` or `star_as` is out of range. Any other missing field uses the default from `BattleCommand.new()`. Extra keys are ignored.

## State hash

`BattleStateHash` (`net/battle_state_hash.gd`) is the hex SHA-256 of `snapshot()`. The first line is `v1`. The same state produces the same string on every run and every peer.

The snapshot lists the clock tick and paused flag, the RNG seed and state, the battle counters (including the wave index, the Bell that wave surfaced, and that wave's roster size), setup ids (rules, encounter, seed, fathom, host, heroes, modifiers), board cells and overlays (terrain, butter, flood, buildings), every unit with statuses, hero clocks, hand, tray and rites (and that unit's wave index), intents, both spawn queues (each spawn's wave index), pending commands, the counters the next tick continues from, and the event log.

It leaves out `Board._parents` (pathfinding scratch), the clock's frame accumulator, the effect and movement helper objects, and `ANSWER_TRIGGERED` events. Those helpers only point back at the battle. The omitted event is the +1 pop: hero, card and one telegraph hex. Both peers still apply the same +1, so the hash does not need the pop.

The host sends the hash every 30 ticks and on the tick the fight ends. The client hashes after applying that tick. A match increments `hash_ok_count`. A mismatch increments `desync_count`, emits `desynced`, and does not repair the client.

## Tests

`tests/unit/test_battle_command_wire.gd` round-trips every command type. `tests/unit/test_battle_state_hash.gd` checks that the same seed and commands hash the same, and that another command or seed does not. `tests/unit/test_net_session.gd` runs two ENet peers in one process on localhost, plays a short scripted fight, and asserts the hashes match. It also connects five clients and checks that a sixth is refused. `tests/unit/test_lobby_state.gd` covers add, remove, class, ready, `can_start` and a full roster. `tests/unit/test_lobby_loopback.gd` runs a host and a client in one process on localhost and checks that the roster matches. Set `BELL_LOBBY_LOOPBACK=0` to skip that test. CI runs these with the rest of the GUT suite.

## Design numbers

1. Wire version is 1. `type` and `star_as` are enum ordinals. The target hex is `hx` and `hy`. `face_uids` is an array of ints.
2. At most 6 peers: the host and 5 clients (`create_server(port, 5)`). The default port is 24600.
3. The host steps at the battle's tick rate (30 Hz from the rules), at most 8 ticks per frame. Commands queued since the previous tick are submitted at the start of the tick, then the host steps once.
4. The host replaces `tick` with its current tick. Commands on that tick are ordered by sender peer id, then by that peer's send sequence. The host's peer id is 1.
5. The state hash is SHA-256, hex, of snapshot `v1`, every 30 ticks and when the fight ends.
6. Peers bring their own `Battle`. The lobby syncs the roster (name, class, ready). It does not send the fight setup, a snapshot, or the event stream. A late join is not caught up. A desync is reported and left as it is.
7. Malformed wires are dropped. The session does not bind a peer to a hero. `Battle` still checks pause and resume against `host_player_id`.
8. Host and Join by IP open `NetSession`. Solo Play does not. A seventh player is refused. Start loads a local fight and does not send the setup.
