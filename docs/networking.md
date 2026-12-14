# Networking

Host-authoritative ENet for one fight, 1 to 6 peers. Solo Standard fight, Campaign and Endless do not open a server. Host and Join by IP use `NetSession` on UDP port 24600.

## Lobby

The network lobby is the `net_lobby` screen. `LobbyState` (`net/lobby_state.gd`) is the roster. Each row is a peer id, a name, a class id and a ready flag. At most 6 players. `add_player` refuses a seventh with "The lobby is full (6 players)." `can_start` is true when the roster is not empty and every row is ready. Two players may pick the same class.

`LobbyRoom` (`net/lobby_room.gd`) sits next to `NetSession` on `MenuApp`. The node path has to match on every peer. The host is the source of truth. A client sends `introduce` (its name and its seat key), `request_class` and `submit_ready`. The host updates the roster and broadcasts `apply_roster`. A roster RPC whose sender is not peer 1 is ignored.

Host opens the server, shows this machine's LAN address and the port, then Open lobby. Join connects to an IP and port. The join screen waits 5 seconds (`timeout_seconds`). A refused connection, a full lobby or a timeout shows a message on Play and closes the session. The server accepts 5 clients (`create_server(port, 5)`), so a sixth client never enters the roster. The lobby lists every peer. Each peer picks one of the 10 classes and toggles ready. The host's Start button is enabled only when `can_start` is true. Start picks a new seed and calls `NetSession.send_setup` with the roster's peer ids and class ids (see Setup and ownership). The host then loads its own fight, and each client loads a fight for its own hero when the setup arrives, both with the shared seed. The fight screen still runs that hero in a local `FightSession`; the `Battle` the setup builds lives on `NetSession`.

The lobby screen draws one brass plaque per slot from `AssetLookup` (`lobby_slot_frame`, `class_portrait`, `ready_lamp`, `host_mark`, laid out with `LOBBY_SLOT_RECTS`), empty slots as "Waiting for a player…", over `lobby_background()` and in a `lobby_panel()` frame. Ready on plays `LOBBY_READY`. Start, and a client receiving the setup, play `LOBBY_START`. Every accessor can return null: a missing plaque gives a plain text row, and a missing background, panel, portrait, lamp, host mark or sound is left out. The host mark's fallback is the word "Host" on the row.

Leaving the host screen, leaving a joined lobby, losing the host, or returning to the title calls `leave()`.

## Session

`NetSession` (`net/net_session.gd`) is a `Node`. `host(port)` and `join(address, port)` use `ENetMultiplayerPeer` on Godot's high-level multiplayer. The server's peer id is 1. `leave()` sets the peer back to `OfflineMultiplayerPeer`.

The default port is 24600, the same value as the network setting `default_port`.

`set_battle()` gives the peer its `Battle`, and `send_setup` and `apply_setup` set it from the lobby (see Setup and ownership). Every peer needs the same setup and seed. This layer does not send a snapshot or the event stream. A client that connects after the first tick is not caught up, so `LobbyRoom` keeps a connection out of the roster until the fight ends ([campaign save](campaign-save.md)).

`start()` runs the host from `_process` at the battle's tick rate, at most 8 ticks in one frame. `pump_tick()` steps once. Tests use that.

The session's node path has to be the same on every peer. Godot checksums `@rpc` method names, so every peer runs this script.

## Commands

A client `submit(cmd)` calls `submit_command` on the host (`@rpc`, any peer, reliable). The host's own `submit()` stays in a local queue.

On each sim tick the host sorts the queue by sender peer id, then by that peer's send sequence, stamps each command with the host's current tick, calls `Battle.submit()`, and `step()`s once. It broadcasts `apply_tick` (any peer, reliable, sender must be peer 1) with those commands packed by `BattleCommandWire`, and a state hash or an empty string.

Clients do not step on a clock of their own. `apply_tick` submits the broadcast commands and steps once. Pause and resume still take effect inside `submit()`. `Battle` rejects a pause, resume or game-speed change (`SET_SPEED`) whose `player_id` is not `host_player_id`. Game speed needs nothing else on the wire: the host decides how fast ticks are produced, and clients step when ticks arrive ([game speed](design/game-speed.md)).

A dictionary `BattleCommandWire` cannot read is dropped and not broadcast. A well-formed command is submitted even when `Battle` will reject it, so both peers record the same rejection.

Once a setup has bound the peers, the host refuses a command whose sender does not own the hero (see Setup and ownership). Before that, the host checks nothing.

## Setup and ownership

`NetFightSetup.build(class_ids, seed)` (`net/net_fight_setup.gd`) makes the `Battle` every peer starts from: the core rules, the standard encounter, the seed, and one hero per class id. Hero `i` is player `i`, and player 0 is the host who may pause. An empty or unknown class id becomes the first registered class.

`NetSession.send_setup(peer_ids, class_ids, seed)` runs on the host. Peer `i` in `peer_ids` owns hero `i`, and the host is peer 1, so it owns hero 0. The host builds its `Battle`, fills `owners` (peer id to player id) and sets `my_player_id`. If clients are connected it calls `apply_setup` (any peer, reliable) with the peer ids, class ids and seed. A client ignores `apply_setup` unless the sender is peer 1, the peer ids and class ids have the same length, and its own peer id is in the list. It builds the same `Battle`, fills `owners`, sets `my_player_id`, and emits `setup_received(player_id, seed)`. The same setup and seed give the same state hash on every peer.

When `owners` is not empty, `_enqueue` refuses a command before it reaches the queue unless the sender is in `owners` and either owns the hero named by `actor_id` (the unit's `player_id` equals the sender's), or, for pause and resume, is the player named by `player_id`. A refused command is not queued, not broadcast and not submitted to the `Battle`, so no state changes, and `rejected_commands` goes up by one. A wire `BattleCommandWire` cannot read still passes this check and is dropped when the tick runs. With `owners` empty (before a setup, and after `leave()`) nothing is checked. Solo play never opens a session.

## Campaign and drop-in

A lobby can play a campaign (Host this Night on the Night select). `LobbyRoom.campaign` is the host's `CampaignSave` (cleared Nights, the bag pool and every hero's loadout, see [data formats](data-formats.md#campaign-save)); `LobbyRoom.set_campaign()` attaches it and `NetSession.campaign` points at the same object. Solo Campaign stays offline and uses the session's own save.

The host is the only writer. Whenever it broadcasts the roster it also sends `apply_campaign` (any peer, reliable, sender must be peer 1) with the campaign as a dictionary, so a client always shows the host's pool and loadouts, and a client that joins mid-campaign receives the whole state on the first roster it gets (drop-in). A client replaces its copy only with a dictionary `CampaignSave.from_dict` accepts, and ignores `apply_campaign` on the host. A client never writes to its copy: `request_bag(bag_id, slot)` and `request_unbag(slot)` send `request_equip` and `request_unequip` (any peer, reliable) to the host, which applies them to the sender's class with the same checks as `CampaignSave.equip_problem` (4 slots, and no more copies of a bag than the pool holds, counted over every hero), then broadcasts the result. A refused request changes nothing.

Seats, the save file and the join flow are in [campaign save](campaign-save.md). Drop-in: when the host sets a player's class (`request_class`, or its own pick), that hero keeps the loadout the campaign already holds for the class, or gets the starter bag, so every hero has a valid loadout before the fight. The bags of the class a player leaves return to the pool. A player who disconnects keeps their seat, class and bags for their return. `set_campaign()` gives every hero already in the lobby a valid loadout too.

`NetFightSetup.build(class_ids, seed, save)` gives each hero the bags of their loadout (`CampaignSave.kit_for`). The host and every client build the fight from their copy of the campaign, so a client builds the same `Battle`, and the same state hash, as the host. The network lobby's Start still loads a local fight. A player who joins between fights is in the roster for the next setup, and one who connects during a fight waits for it to end ([campaign save](campaign-save.md)).

## End-to-end check

`tools/mp_e2e.sh [godot] [client counts]` (default `2 3 4`) runs `tools/mp_e2e.gd` once per count, each a separate headless Godot process, and exits non-zero on any failed check. `MpE2eHarness` (`tools/mp_e2e_harness.gd`) puts the host and the clients in one process, each on its own `SceneMultiplayer` branch, talking over real ENet on 127.0.0.1. Each client joins with the host address and then picks a class, as the join screen does, with its own seat key.

The run:

1. Every peer's `BotPolicy` plays its own hero through `NetSession.submit` for every fight node of Night 1 (`send_setup` carries the node and each hero's carried HP). At each fight end the host and every client that is still connected must hold the same state hash, and no client may have reported a desync. A lost fight ends the Night.
2. Client 0 disconnects part-way through the second fight. After that fight it joins again and must get its seat and class back with no class pick and no second seat.
3. The host saves. Every peer disconnects, the host loads the save, the clients rejoin and take their classes back, and one more fight is played with matching hashes.

`tests/unit/test_net_setup.gd` and `tests/unit/test_campaign_join.gd` pin the faults the check found. CI runs the 2-client case (about 45 s). The 3- and 4-client cases take longer (each fight is simulated once per peer), so they run locally only: `tools/mp_e2e.sh godot 3 4`.

## Command wire

`BattleCommandWire` (`net/battle_command_wire.gd`) packs and unpacks every `BattleCommand` field. Version 1 (`v`) carries `type`, `tick`, `actor_id`, `seq`, `group`, `card_id`, `slot`, `target_id`, `hx`, `hy`, `direction`, `face_uids`, `face_uid`, `star_as`, `option`, `player_id`, `speed_percent` and `immediate` (0 or 1).

`type` is the `BattleCommand.Type` ordinal. `star_as` is the `Face.Kind` ordinal. `StringName` fields are strings. `hx` and `hy` are the target hex. `face_uids` is an array of ints. `unpack` returns null when `v` is not 1, or when `type` or `star_as` is out of range. Any other missing field uses the default from `BattleCommand.new()`. Extra keys are ignored.

## State hash

`BattleStateHash` (`net/battle_state_hash.gd`) is the hex SHA-256 of `snapshot()`. The first line is `v1`. The same state produces the same string on every run and every peer.

The snapshot lists the clock tick and paused flag, the RNG seed and state, the battle counters (including the wave index, the Bell that wave surfaced, and that wave's roster size), setup ids (rules, encounter, seed, fathom, host, heroes, modifiers), board cells and overlays (terrain, butter, flood, buildings), every unit with statuses, hero clocks, hand, tray and rites (and that unit's wave index), intents, both spawn queues (each spawn's wave index), pending commands, the counters the next tick continues from, and the event log.

It leaves out `Board._parents` (pathfinding scratch), the clock's frame accumulator, the effect and movement helper objects, and `ANSWER_TRIGGERED` events. Those helpers only point back at the battle. The omitted events are the Answer feedback (hero, card and one hex of the answered intent) and `TELEGRAPH_ANSWERED`. Both peers apply the same half-cooldown refund, so the hash does not need them.

The host sends the hash every 30 ticks and on the tick the fight ends. The client hashes after applying that tick. A match increments `hash_ok_count`. A mismatch increments `desync_count`, emits `desynced`, and does not repair the client.

## Tests

`tests/unit/test_battle_command_wire.gd` round-trips every command type. `tests/unit/test_battle_state_hash.gd` checks that the same seed and commands hash the same, and that another command or seed does not. `tests/unit/test_net_session.gd` runs two ENet peers in one process on localhost, plays a short scripted fight, and asserts the hashes match. It also connects five clients and checks that a sixth is refused. `tests/unit/test_lobby_state.gd` covers add, remove, class, ready, `can_start` and a full roster. `tests/unit/test_net_setup.gd` sends a setup from a host to a client over localhost and compares the initial state hashes, and checks that a command for another player's hero is refused and changes nothing. `tests/unit/test_lobby_screen_art.gd` builds the lobby with its art and with `AssetLookup.enabled` off, and checks the Ready and Start sounds. `tests/unit/test_lobby_loopback.gd` runs a host and a client in one process on localhost and checks that the roster matches. `tests/unit/test_campaign_dropin.gd` checks the loadout a joining hero gets, the pool limits across heroes, the bags a leaving hero returns, a fight built from a synced campaign, and, over localhost, that a client receives the host's campaign, asks for bags and cannot change the campaign itself. Set `BELL_LOBBY_LOOPBACK=0` to skip that test. CI runs these with the rest of the GUT suite.

## Design numbers

1. Wire version is 1. `type` and `star_as` are enum ordinals. The target hex is `hx` and `hy`. `face_uids` is an array of ints.
2. At most 6 peers: the host and 5 clients (`create_server(port, 5)`). The default port is 24600.
3. The host steps at the battle's tick rate (30 Hz from the rules), at most 8 ticks per frame. Commands queued since the previous tick are submitted at the start of the tick, then the host steps once.
4. The host replaces `tick` with its current tick. Commands on that tick are ordered by sender peer id, then by that peer's send sequence. The host's peer id is 1.
5. The state hash is SHA-256, hex, of snapshot `v1`, every 30 ticks and when the fight ends.
6. The lobby syncs the roster (name, class, ready), and a campaign lobby syncs the whole `CampaignSave` with it. Start sends the class ids in roster order and the seed, and every peer builds its `Battle` from them. No snapshot or event stream is sent. A player who joins between fights gets the campaign and is in the next setup; no one joins mid-fight. A desync is reported and left as it is.
7. Malformed wires are dropped. After a setup, peer `i` owns hero `i` and the host refuses other commands from it. `Battle` still checks pause and resume against `host_player_id`.
8. Host and Join by IP open `NetSession`. Solo Play does not. A seventh player is refused. The fight screen runs a local `FightSession` for the peer's own hero.
