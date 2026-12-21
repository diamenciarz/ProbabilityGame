# Networking

Host-authoritative ENet, 1 to 6 peers. The host runs the only simulation; clients send commands and render the host's state and events. A network game plays a whole campaign Night (or one shared fight) through the same screens and the same `FightSession` as solo. Solo Standard fight, Campaign and Endless do not open a server. Host and Join by IP use `NetSession` on UDP port 24600.

## Lobby

The network lobby is the `net_lobby` screen. `LobbyState` (`net/lobby_state.gd`) is the roster. Each row is a peer id, a name, a class id and a ready flag. At most 6 players. `add_player` refuses a seventh with "The lobby is full (6 players)." `can_start` is true when the roster is not empty and every row is ready. Two players may pick the same class.

`LobbyRoom` (`net/lobby_room.gd`) sits next to `NetSession` on `MenuApp`. The node path has to match on every peer. The host is the source of truth. A client sends `introduce` (its name and its seat key), `request_class` and `submit_ready`. The host updates the roster and broadcasts `apply_roster`. A roster RPC whose sender is not peer 1 is ignored.

Host opens the server, shows this machine's LAN address and the port, then Open lobby. Join connects to an IP and port. `NetSession.address_problem` refuses an empty address, a dotted string that is not a valid IPv4 address, and a host name with characters other than letters, digits, `.` and `-`; that message stays on the join screen. The join screen waits 5 seconds (`timeout_seconds`). A refused connection, a full lobby or a host that never answers shows a message on Play and closes the session. The unreachable message is "Could not join: the host did not answer. Check the address and port, and that the host is still in the lobby." The server accepts 5 clients (`create_server(port, 5)`), so a sixth client never enters the roster. The lobby lists every peer. A line under the list says when a player joins or leaves, and shows the held-join notice when a connection arrives during a fight. Each peer picks one of the 10 classes and toggles ready. The host's Start button is enabled only when `can_start` is true. Start begins the game for the whole roster (see Game flow). A player who drops from the lobby can join again with the same seat key and gets their class back; ready is cleared until they ready again.

The lobby screen draws one brass plaque per slot from `AssetLookup` (`lobby_slot_frame`, `class_portrait`, `ready_lamp`, `host_mark`, laid out with `LOBBY_SLOT_RECTS`), empty slots as "Waiting for a player…", over `lobby_background()` and in a `lobby_panel()` frame. Ready on plays `LOBBY_READY`. Start plays `LOBBY_START`. Every accessor can return null: a missing plaque gives a plain text row, and a missing background, panel, portrait, lamp, host mark or sound is left out. The host mark's fallback is the word "Host" on the row.

Leaving the host screen, leaving a joined lobby, losing the host, or returning to the title calls `leave()`.

## Session

`NetSession` (`net/net_session.gd`) is a `Node`. `host(port)` and `join(address, port)` use `ENetMultiplayerPeer` on Godot's high-level multiplayer. The server's peer id is 1. `leave()` sets the peer back to `OfflineMultiplayerPeer`.

The default port is 24600, the same value as the network setting `default_port`.

`send_setup` and `apply_setup` give each peer its `Battle` (see Setup and ownership); `set_battle()` does it without a setup (tests). A client that connects after the first tick is not caught up, so `LobbyRoom` keeps a connection out of the roster until the fight ends ([campaign save](campaign-save.md)).

The host's `FightSession` drives the session: each tick it calls `pump_tick()`, at the rules' tick rate and the game speed, at most 8 ticks in one frame. Tests call `pump_tick()` directly. Nothing else steps a networked `Battle`.

The session's node path has to be the same on every peer. Godot checksums `@rpc` method names, so every peer runs this script.

## Commands

A client `submit(cmd)` calls `submit_command` on the host (`@rpc`, any peer, reliable). The host's own `submit()` stays in a local queue. `FightSession.send()` checks a command with `Battle.check_command` on the peer's own copy first and sends it only when the core accepts it there.

On each tick `pump_tick()` sorts the queue by sender peer id, then by that peer's send sequence, stamps each command with the host's current tick, calls `Battle.submit()`, and `step()`s once. Then it sends `apply_state` (any peer, reliable, sender must be peer 1) to every client with what the tick changed (see State replication) and a state hash or an empty string. Pause and resume take effect inside `submit()`. `Battle` rejects a pause, resume or game-speed change (`SET_SPEED`) whose `player_id` is not `host_player_id`. Game speed needs nothing else on the wire: the host decides how fast ticks are produced ([game speed](design/game-speed.md)).

A dictionary `BattleCommandWire` cannot read is dropped. A well-formed command is submitted even when `Battle` will reject it; the rejection is part of the host's state.

Once a setup has bound the peers, the host refuses a command whose sender does not own the hero (see Setup and ownership). Before that, the host checks nothing.

## State replication

`StateReplica` (`net/state_replica.gd`) copies the host's `Battle` into a client's. On the host, `delta()` walks the object graph from the `Battle` (units, hero state, hands, Tray faces, dice groups, statuses, intents, the board, the clock, the RNG, the spawn queues and everything else the `Battle` holds) and returns what changed since the last call. An object is numbered the first time it is seen. A new object goes whole, with its script; a known one goes as the script variables whose value changed. A resource with a `res://` path (a file or a sub-resource of one) goes as its path. Event, setup and hero-setup objects and resources never change once made, so they are sent once. The event log (`Battle.events`) only grows and goes as its new tail. Callables and Signals are not sent.

A client's replica starts from the `Battle` it built from the setup, standing for the host's. When the host sends an object for the first time, the client object at the same place (the same field, array index or dictionary key) with the same script takes its number, so the fight screen keeps the units and hands it attached to; otherwise the client makes a new object. Inner classes are named by their outer script and class name. After `apply()` the client's `Battle` holds the host's state, and `BattleStateHash` gives the same string as the host's. A client never calls `step()`: `FightSession.advance()` does nothing on a client, and the fight screen draws the copy and animates the new events like any fight.

The first tick of a fight sends the whole graph (about 170 KB for 4 heroes); after that a tick is about 3 KB. Encoding costs the host about 2.5 ms a tick for 4 heroes. With no client connected the host encodes nothing.

## Setup and ownership

`NetFightSetup.build(class_ids, seed, save, node, start_hp, night, fathom, modifier_ids)` (`net/net_fight_setup.gd`) makes the `Battle` every peer starts from: the core rules, the encounter, the seed, the difficulty, the modifiers (the host's Easings, by id from `data/modifiers/`), and one hero per class id. With a campaign `save` and a fight node, the encounter is that node of Night `night` (the save's current Night when 0 or less); otherwise the standard encounter. `start_hp` holds each hero's starting HP (-1 for full). Hero `i` is player `i`, and player 0 is the host who may pause. An empty or unknown class id becomes the first registered class.

`NetSession.send_setup(peer_ids, class_ids, seed, node, start_hp, night, fathom, modifier_ids)` runs on the host. Peer `i` in `peer_ids` owns hero `i`, and the host is peer 1, so it owns hero 0. The host builds its `Battle`, fills `owners` (peer id to player id), sets `my_player_id` and starts a new replica. If clients are connected it calls `apply_setup` (any peer, reliable) with the same arguments. A client ignores `apply_setup` unless the sender is peer 1, the peer ids and class ids have the same length, and its own peer id is in the list. It builds the same `Battle`, fills `owners`, sets `my_player_id`, and emits `setup_received(player_id, seed)`.

When `owners` is not empty, `_enqueue` refuses a command before it reaches the queue unless the sender is in `owners` and either owns the hero named by `actor_id` (the unit's `player_id` equals the sender's), or, for pause and resume, is the player named by `player_id`. A refused command is not queued and not submitted to the `Battle`, so no state changes, and `rejected_commands` goes up by one. A wire `BattleCommandWire` cannot read still passes this check and is dropped when the tick runs. With `owners` empty (before a setup, and after `leave()`) nothing is checked. Solo play never opens a session.

## Game flow

The host's Start in the network lobby begins the game for the whole roster. With a campaign whose Night has content, the host's `MenuSession` gets that Night's `CampaignRun` (resumed at the saved fight node when the save is part-way through it), the party from the roster and the host's own deck, and opens the story intro; the Night then runs through the same screens as solo: story intro, the Night's chart, the deck view, each fight and its result, the boss approach, the boss fight, the outro and the night summary. Without one, Start opens one shared fight, and its result screen offers Back to lobby and Fight again.

`NetFlow` (`ui/app/net_flow.gd`, a node on `MenuApp`) keeps the clients on the host's screen. Whenever the host's screen stack changes and its top screen is one of story intro, chart, deck view, fight, fight result, night summary or net lobby, the host sends `apply_flow` (any peer, reliable, sender must be peer 1) at the end of that frame with the screen id, its plain arguments and the run state: the Night, the difficulty, whether it is a one-fight game, the campaign run's phase, node, tide, fights cleared, buildings saved and approach flag, every hero's carried HP (`RunHp.to_dict()`) and the night totals, with each won fight's moment. A client copies the run state into its own `MenuSession` (building the Night's `CampaignRun` from its content when it has none) and opens the same screen above its net lobby. Other screens (pause menu, Codex, settings) stay local. Returning to the net lobby ends the game.

Each player walks their own Road at Dusk on their own machine, at the same time as every other walker. `NetFlow` does not publish a road fight, and a client who is on a road, a road beat or a dusk vignette stays there when the host's screen changes. When that local walk ends, `NetFlow.catch_up` opens the host's last screen. The host's story intro waits on the bridge until every walker has arrived or been started without, then the party-together shot plays and the night begins. A walker who drops mid-road keeps a Disconnected chip; if they join again with the same seat key before the night begins, `PartyRoad.rebind` moves that chip to the new peer id and keeps the beats already done.

Only the host moves the party on. On a client the chart's Begin, the deck view's Start fight and the night summary's Continue are disabled, the fight result says it is waiting for the host, and a story sequence that ends stays on its last panel until the host moves on. Each fight starts on the host's fight screen, which sends the setup before the screen message, so a client's fight screen opens on the new `Battle`. A client's fight screen does not end by itself: when the host's result screen opens, the client's fight screen opens its own result screen with its own hero's numbers.

## HP carry-over

`RunHp` keeps every hero's HP between a Night's fights, keyed by player id. After a won fight the host's result screen records each hero's end HP from `Battle.result()` (a Ghost has 0) and heals every hero by the rules' `fight_heal_percent`. The host's fight screen passes `start_hp(i)` for every hero `i` to `send_setup`, so each hero starts the next fight at its own carried HP. The clients get the same numbers in the run state. A Night starts everyone at full HP.

## Drops and the host leaving

A client that disconnects during a fight leaves its hero in the fight. The host adds the peer to `dropped_peers`; the hero stays on the board, nothing moves it and it takes no actions, and monsters can still hit it. The host and the other clients carry on, and the fight result counts that hero like any other. The player keeps their seat for their return ([campaign save](campaign-save.md)).

When the host quits or its connection drops, every client gets `host_lost`. `MenuApp` closes the session, forgets the game, and goes back to Play, which shows "The host left the game." This happens on any screen: the lobby, a road, or a fight. A client whose own connection drops is treated the same way and can join the host again by IP.

## Campaign and drop-in

A lobby can play a campaign (Host this Night on the Night select). `LobbyRoom.campaign` is the host's `CampaignSave` (cleared Nights, the bag pool and every hero's loadout, see [data formats](data-formats.md#campaign-save)); `LobbyRoom.set_campaign()` attaches it and `NetSession.campaign` points at the same object. Solo Campaign stays offline and uses the session's own save.

The host is the only writer. Whenever it broadcasts the roster it also sends `apply_campaign` (any peer, reliable, sender must be peer 1) with the campaign as a dictionary, so a client always shows the host's pool and loadouts, and a client that joins mid-campaign receives the whole state on the first roster it gets (drop-in). A client replaces its copy only with a dictionary `CampaignSave.from_dict` accepts, and ignores `apply_campaign` on the host. A client never writes to its copy: `request_bag(bag_id, slot)` and `request_unbag(slot)` send `request_equip` and `request_unequip` (any peer, reliable) to the host, which applies them to the sender's class with the same checks as `CampaignSave.equip_problem` (4 slots, and no more copies of a bag than the pool holds, counted over every hero), then broadcasts the result. A refused request changes nothing.

Seats, the save file and the join flow are in [campaign save](campaign-save.md). Drop-in: when the host sets a player's class (`request_class`, or its own pick), that hero keeps the loadout the campaign already holds for the class, or gets the starter bag, so every hero has a valid loadout before the fight. The bags of the class a player leaves return to the pool. A player who disconnects keeps their seat, class and bags for their return. `set_campaign()` gives every hero already in the lobby a valid loadout too.

`NetFightSetup.build(class_ids, seed, save)` gives each hero the bags of their loadout (`CampaignSave.kit_for`). The host and every client build the fight from their copy of the campaign, so a client starts from the same `Battle` as the host before the first tick of state arrives. A player who joins between fights is in the roster for the next setup and is shown the host's current screen when the host admits them (`NetFlow.send_current`). One who connects during a fight waits for it to end ([campaign save](campaign-save.md)).

## End-to-end check

`tools/mp_e2e.sh [godot] [client counts]` (default `2 3 4`) runs `tools/mp_e2e.gd` once per count, each a separate headless Godot process, and exits non-zero on any failed check. It runs three harnesses with a host and N clients in one process, each peer on its own `SceneMultiplayer` branch, talking over real ENet on 127.0.0.1. Set `MP_E2E_ONLY=flow` or `MP_E2E_ONLY=net` to skip the others (`flow` runs the campaign flow only; `net` runs the session harness only).

`MpRoadHarness` (`tools/mp_road_harness.gd`) starts a Night 1 campaign with unwalked roads. Every peer skips the story intro and lands on their own Road at Dusk at the same time. The host finishes first; each client stays on their road. After every walker arrives, every peer reaches the chart. Roads are closed after that parallel start so the check stays short.

`MpFlowHarness` (`tools/mp_flow_harness.gd`) plays the game through the real menus. The host and every client are full `MenuApp`s. Each client joins through the join screen, everyone picks a class and readies, and the host presses Start on a campaign lobby for Night 1. The host clicks through the Night (story Skip, the chart's Begin, the deck view's Start fight, the result's Continue, or Retry after a loss, which starts the Night again from its first fight, up to 3 times, and the summary's Continue), and the batch bot plays every hero on every peer through its own fight screen (`MenuSession.autoplay`). It checks:

1. Every client follows the host to each screen, and shows the story intro, chart, deck view, every fight and result, the approach and outro, the night summary and the net lobby.
2. At every fight result each client's `Battle` hashes the same as the host's and no client reported a hash mismatch.
3. After every won fight each hero carries its own end HP, healed by the rules' percent.
4. At the night summary every peer's final state hash (the last fight's state hash, the run state and the screen) is the same. The run prints them.
5. The host starts again. In the middle of the first fight client 0 drops: the host keeps stepping, the other clients keep getting its state, and the dropped hero stays in the fight. Then the host quits and every client is on Play with "The host left the game."

`MpE2eHarness` (`tools/mp_e2e_harness.gd`) checks the session layer under the menus: every peer's `BotPolicy` plays its own hero through `NetSession.submit` for every fight node of Night 1 (`send_setup` carries the node and each hero's carried HP), with matching state hashes at every fight end. Client 0 disconnects part-way through the second fight, joins again after it, and must get its seat and class back with no class pick and no second seat. Then the host saves, every peer disconnects, the host loads the save, the clients rejoin and take their classes back, and one more fight is played with matching hashes.

CI runs the 2-client case (about 2.5 minutes). The 3- and 4-client cases take longer, so they run locally only: `tools/mp_e2e.sh godot 3 4`.

## Command wire

`BattleCommandWire` (`net/battle_command_wire.gd`) packs and unpacks every `BattleCommand` field. Version 1 (`v`) carries `type`, `tick`, `actor_id`, `seq`, `group`, `card_id`, `slot`, `target_id`, `hx`, `hy`, `direction`, `face_uids`, `face_uid`, `star_as`, `option`, `player_id`, `speed_percent` and `immediate` (0 or 1).

`type` is the `BattleCommand.Type` ordinal. `star_as` is the `Face.Kind` ordinal. `StringName` fields are strings. `hx` and `hy` are the target hex. `face_uids` is an array of ints. `unpack` returns null when `v` is not 1, or when `type` or `star_as` is out of range. Any other missing field uses the default from `BattleCommand.new()`. Extra keys are ignored.

## State hash

`BattleStateHash` (`net/battle_state_hash.gd`) is the hex SHA-256 of `snapshot()`. The first line is `v1`. The same state produces the same string on every run and every peer.

The snapshot lists the clock tick and paused flag, the RNG seed and state, the battle counters (including the wave index, the Bell that wave surfaced, and that wave's roster size), setup ids (rules, encounter, seed, fathom, host, heroes, modifiers), board cells and overlays (terrain, butter, flood, buildings), every unit with statuses, hero clocks, hand, tray and rites (and that unit's wave index), intents, both spawn queues (each spawn's wave index), pending commands, the counters the next tick continues from, and the event log.

It leaves out `Board._parents` (pathfinding scratch), the clock's frame accumulator, the effect and movement helper objects, and `ANSWER_TRIGGERED` events. Those helpers only point back at the battle. The omitted events are the Answer feedback (hero, card and one hex of the answered intent) and `TELEGRAPH_ANSWERED`. The host's Battle and a client's copy carry them alike; the hash leaves them out because they are feedback only.

The host sends the hash every 30 ticks and on the tick the fight ends. The client hashes its copy after applying that tick. A match increments `hash_ok_count`. A mismatch increments `desync_count` and emits `desynced`; it means the replica missed a change, and the client's copy keeps taking the host's changes from then on.

## Tests

`tests/unit/test_state_replica.gd` copies a 3-hero fight played by the batch bot through the wire encoding and checks the client's hash every 50 ticks, the event log, and that the client keeps its unit and hand objects; it also checks that an unchanged tick sends nothing and a spawned monster arrives. `tests/unit/test_battle_command_wire.gd` round-trips every command type. `tests/unit/test_battle_state_hash.gd` checks that the same seed and commands hash the same, and that another command or seed does not. `tests/unit/test_net_session.gd` runs two ENet peers in one process on localhost, plays a short scripted fight, and asserts the client's copy matches the host's. It also connects five clients and checks that a sixth is refused. `tests/unit/test_net_setup.gd` sends a setup from a host to a client over localhost and compares the initial state hashes, and checks that a command for another player's hero is refused and changes nothing. `tests/unit/test_net_drop.gd` drops one of two clients mid-fight and checks that the fight goes on with the dropped hero in place and the other client in step, and that a host quitting mid-fight sends a client's `MenuApp` to Play with the message. `tests/unit/test_party_hp_carry.gd` carries 3 heroes' HP through a won fight into the next setup and across the wire, and checks that the host's fight screen starts every hero at its own carried HP. `tests/unit/test_lobby_state.gd` covers add, remove, class, ready, `can_start` and a full roster. `tests/unit/test_lobby_screen_art.gd` builds the lobby with its art and with `AssetLookup.enabled` off, and checks the Ready and Start sounds. `tests/unit/test_lobby_loopback.gd` runs a host and a client in one process on localhost and checks that the roster matches. `tests/unit/test_mp_host_ip.gd` checks address validation, a bad IP staying on the join screen, an unreachable host returning to Play, a 1-player host start, a mid-lobby drop and rejoin, and six peers ready with a seventh refused. `tests/unit/test_mp_parallel_roads.gd` starts a two-player Night 1 with unwalked roads, checks that both walk at once, that the host finishing first leaves the client on their road, and that a mid-road drop can rejoin with progress kept. `tests/unit/test_party_road.gd` covers `PartyRoad.rebind`. `tests/unit/test_campaign_dropin.gd` checks the loadout a joining hero gets, the pool limits across heroes, the bags a leaving hero returns, a fight built from a synced campaign, and, over localhost, that a client receives the host's campaign, asks for bags and cannot change the campaign itself. Set `BELL_LOBBY_LOOPBACK=0` to skip the localhost lobby tests. CI runs these with the rest of the GUT suite.

## Design numbers

1. Wire version is 1. `type` and `star_as` are enum ordinals. The target hex is `hx` and `hy`. `face_uids` is an array of ints.
2. At most 6 peers: the host and 5 clients (`create_server(port, 5)`). The default port is 24600.
3. The host steps at the battle's tick rate (30 Hz from the rules) and the game speed, at most 8 ticks per frame. Commands queued since the previous tick are submitted at the start of the tick, then the host steps once and sends the tick's state changes.
4. The host replaces `tick` with its current tick. Commands on that tick are ordered by sender peer id, then by that peer's send sequence. The host's peer id is 1.
5. Only the host simulates. A client's `Battle` takes the host's state every tick and is never stepped.
6. The state hash is SHA-256, hex, of snapshot `v1`, every 30 ticks and when the fight ends.
7. The lobby syncs the roster (name, class, ready), and a campaign lobby syncs the whole `CampaignSave` with it. Each fight's setup carries the class ids in roster order, the seed, the fight node, the Night, the difficulty, the Easings and each hero's carried HP. A player who joins between fights gets the campaign and the host's screen and is in the next setup; no one joins mid-fight.
8. Malformed wires are dropped. After a setup, peer `i` owns hero `i` and the host refuses other commands from it. `Battle` still checks pause and resume against `host_player_id`.
9. Host and Join by IP open `NetSession`. Solo Play does not. A seventh player is refused. Every peer's fight screen plays `NetSession.battle` through `FightSession`; clients follow the host's screens.
10. A dropped client's hero stays in the fight and idles. A host that leaves sends every client to Play with "The host left the game."
