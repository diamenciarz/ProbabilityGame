# Campaign save and drop-in joining

The host owns the campaign and is the only machine that writes it. A campaign is a fixed sequence of Nights ([Nights 2 to 5](campaign/nights-2-5.md)); the bags a cleared Night awards go into one pool the whole party shares. Players join between fights, never during one. Wire details of a fight are in [networking](networking.md); the other save fields are in [data formats](data-formats.md#campaign-save).

## Save file

`CampaignSave` (`core/campaign/campaign_save.gd`) is one JSON file per slot, `user://campaign_slot_N.json` for N from 1 to 3, written through a temporary file and a rename. `format_version` is 2.

| Key | Meaning |
| --- | --- |
| `format_version` | 2. A file with a higher version, no version or the wrong type is unreadable and loads as a new campaign (`status` is `RECOVERED`; the file is untouched until the next save). Version 1 still loads, with the defaults below. |
| `progress.night_index` | Position in the Night list of the Night the party is on (0 is Night 1). A won Night moves it to the next one; after the last Night it stays. A lost Night is replayed. |
| `progress.node_index`, `progress.fights_cleared` | The fight node the party stands at in that Night, and how many fights it has won there. Both 0 at the start of a Night. |
| `progress.rng_seed` | The campaign seed. 0 means the campaign has not started. |
| `difficulty` | `fathom` (0 to 8), `omens` and `easings` (id lists) the next fight is built with. |
| `slots` | The party's seats, at most 6, in the order taken: `key`, `name`, `class_id`. |
| `clears`, `best_fathom` | Times each Night was cleared, and the highest Fathom of a clear. |
| `bags`, `pool` | Every generated bag the party owns, and how many copies of each. The pool is shared. |
| `loadouts` | Class id to the bag ids in belt order (at most 4). A seat's loadout is `loadouts[slot.class_id]`. |
| `unlocks` | `classes` (class ids the campaign opened by winning Nights), `codex_seen` (Codex keys its story made Seen), `easings` (true once a Night has failed) and `nights_failed`. A format 2 file without this block still loads: it starts empty and `sync_unlocks()` grants what every cleared Night earns. |

`fight_seed()` is the seed of the next fight: a fixed hash of `rng_seed`, `night_index` and `fights_cleared`. A campaign reloaded at the same place rolls the same fight.

Loading never fails. Out-of-range values are clamped, an entry of the wrong type is dropped, a repeated seat key is dropped, and a class that two seats claim stays with the first. A seat's `present` flag is not saved: after a load nobody is connected.

A load resumes at the between-fight screen. `CampaignRun.resume_at(node, cleared)` puts the run on the map at `progress.node_index`; the Night select does this when the chosen Night is the saved one and `fights_cleared` is above 0.

## When it is written

The host writes the slot:

- after every fight (`MenuApp.record_fight`, which also sets `progress` from the run and `difficulty` from the session),
- when a Night ends (the Night summary),
- when a fight is lost (the failure unlocks the Easings) and when the party retries the Night,
- when a player is admitted, leaves or changes loadout in a lobby with a save path,
- when the window is asked to close (`MenuApp.autosave_campaign`).

A client never writes. `LobbyRoom.persist()` returns `ERR_UNAUTHORIZED` unless this peer is the host with a campaign and a `save_path`, and a client's `end_fight` does nothing. A client holds a read-only copy that each `apply_campaign` replaces.

## Seats

A seat is one entry of `slots`. Its `key` is a string the player's machine keeps in `user://settings.cfg` (`network/player_key`, made on the first join) and sends with `introduce`. The host's own seat has the key `host`.

- A seat holds a class and, through it, a loadout. `CampaignSave.set_slot_class` frees the bags of the class the seat leaves and gives the new class its loadout, or the starter bag. It refuses a class another seat holds, so a seat that left keeps its class.
- A player who leaves, or whose connection drops, keeps the seat: `present` goes false, and the class, loadout and the bags in it stay held. A seat that never picked a class is dropped.
- A player who joins with a key that has a seat takes it back: the roster row gets the class with no pick, and the loadout is as they left it. If they dropped mid-road, the party chip is rebound to the new peer id and keeps the beats already done.
- Six seats exist at most. A player with no seat of their own is refused when all six belong to other keys.
- A peer that connects and sends no key has no seat. Its bags return to the pool when it leaves.

## Join flow

`LobbyRoom` (`net/lobby_room.gd`) runs on the host and every client, with `NetSession`. The host is in one of two states, set by `begin_fight()` and `end_fight(won)`.

Between fights:

1. A peer connects. The host puts it in the roster at once, and the peer sends `introduce(name, key)`. The host gives it its seat (or a new one) and, for a returning seat, its class.
2. The host broadcasts `apply_roster` and `apply_campaign` (the whole save as a dictionary). The new peer now has the night, progress, seed, difficulty, pool and every loadout.
3. The peer picks a class (`request_class`). The host checks the seat rules and answers with a new roster and campaign.
4. The host starts the fight: `begin_fight()`, then `NetSession.send_setup(peer_ids, class_ids, save.fight_seed())`. Every peer builds the same `Battle` from the campaign copy it holds, so the state hashes agree.
5. Difficulty is a function of the hero count: the threat budget and monster cap are computed from `heroes.size()` when the `Battle` is built, so the fight a new player joins is already scaled for the larger party.

During a fight (`fight_active`):

1. A peer that connects is not put in the roster and gets no seat. The host keeps it in an arrival-ordered queue (`held_peers()`) and sends it `hold_notice` ("A fight is in progress. You join when it ends."), which raises `join_held`.
2. The roster, the campaign and the simulation do not change. A held peer's requests are ignored.
3. A held peer that disconnects is forgotten.
4. When the fight ends, `end_fight(won)` moves the campaign forward (a win calls `fight_cleared()`), writes the save, then admits the held peers in order as in the steps above. It returns how many were admitted.

A peer that drops during a fight leaves the roster and the seat goes absent; the running fight is not touched.

## Tests

`tests/unit/test_campaign_resume.gd` covers the format: a save and load round trip, a version 1 file, a newer or broken file, invalid values, seats and the next-Night rule. `tests/unit/test_campaign_join.gd` runs a host and two clients over localhost: a join between fights with equal state hashes and a rescaled threat budget, a connection held during a fight, a leave followed by a rejoin, a class held by an absent seat, and a client that cannot write. `tests/unit/test_campaign_dropin.gd` covers the loadout and pool rules.
