class_name FightSetup
extends RefCounted
## The fight the host starts from the lobby: one class per peer, and the seed.
##
## Rows are in peer-id order, which is also hero order. Battle gives the
## first hero unit id 1 and spawns heroes before any other unit, so the hero
## at index i has unit id i + 1 on every peer.

const VERSION: int = 1

## Sim seed. Every peer that builds this fight uses this value.
var rng_seed: int = 0
## Peer ids in hero order (lowest peer id first; the host is 1).
var peer_ids: Array[int] = []
## Class id for the peer at the same index. Empty until that player picks.
var class_ids: Array[StringName] = []


## Roster order is already peer-id order.
static func from_roster(roster: LobbyState, seed_value: int) -> FightSetup:
	var setup := FightSetup.new()
	setup.rng_seed = seed_value
	for row: LobbyState.Player in roster.players:
		setup.peer_ids.append(row.peer_id)
		setup.class_ids.append(row.class_id)
	return setup


## Hero unit id for that peer, or -1 when the peer is not in this setup.
func hero_id_for(peer_id: int) -> int:
	var index: int = peer_ids.find(peer_id)
	if index < 0:
		return -1
	return index + 1


## Peer id to the hero unit id that peer may command.
func hero_bindings() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for i: int in peer_ids.size():
		out[peer_ids[i]] = i + 1
	return out


func pack() -> Dictionary:
	var peers: Array = []
	var classes: Array = []
	for i: int in peer_ids.size():
		peers.append(peer_ids[i])
		classes.append(String(class_ids[i]))
	return {"v": VERSION, "seed": rng_seed, "peers": peers, "classes": classes}


## Null when `v` is not VERSION, or the peer and class lists disagree.
## A peer id of 0 or below, a duplicate peer, or a list outside 1 to 6 is null.
static func unpack(data: Dictionary) -> FightSetup:
	if int(data.get("v", -1)) != VERSION:
		return null
	var peers_v: Variant = data.get("peers", null)
	var classes_v: Variant = data.get("classes", null)
	if not (peers_v is Array) or not (classes_v is Array):
		return null
	var peers: Array = peers_v
	var classes: Array = classes_v
	if peers.size() != classes.size() or peers.is_empty() or peers.size() > LobbyState.MAX_PLAYERS:
		return null
	var setup := FightSetup.new()
	setup.rng_seed = int(data.get("seed", 0))
	var seen: Dictionary[int, bool] = {}
	for i: int in peers.size():
		var peer_id: int = int(peers[i])
		if peer_id <= 0 or seen.has(peer_id):
			return null
		seen[peer_id] = true
		setup.peer_ids.append(peer_id)
		setup.class_ids.append(StringName(str(classes[i])))
	return setup
