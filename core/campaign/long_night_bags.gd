class_name LongNightBags
extends RefCounted
## The Long Night's use of the campaign's shared bag pool (docs/campaign/long-night.md
## 5.2 and 5.4, docs/rules/dice.md 8.7). Before the run each hero takes up to 4
## bags from the pool, as before a Night. Each Bell wave cleared (every 5th
## wave) awards one generated bag per hero into the pool at the Long Night's
## centre for that wave and the Fathom played. When the run ends every hero's
## bags go back to the pool. Pure state on a `CampaignSave`; the host calls it.

## A Bell wave is every 5th wave.
const BELL_EVERY: int = 5


static func is_bell_wave(wave: int) -> bool:
	return wave >= BELL_EVERY and wave % BELL_EVERY == 0


## The Long Night opens once the campaign has cleared Night 1.
static func is_open(save: CampaignSave) -> bool:
	return save != null and save.is_cleared(1)


## A hero takes `bag_id` from the pool. "" on success, else why not (the pool
## rules of `CampaignSave.equip_problem`).
static func take(save: CampaignSave, class_id: StringName, bag_id: StringName) -> String:
	if not is_open(save):
		return "The Long Night opens when Night 1 is cleared."
	var why: String = save.equip_problem(class_id, bag_id)
	if why == "":
		save.equip(class_id, bag_id)
	return why


## The Bell wave `wave` is cleared: one bag per hero into the pool. Empty for
## a wave that is not a Bell wave. Returns the awarded ids.
static func award_bell_wave(cfg: BagGenData, save: CampaignSave, wave: int, party_size: int, fathom: int, rng: SimRng) -> Array[StringName]:
	if not is_bell_wave(wave) or save == null:
		return []
	return BagAwards.put_in_pool(save, BagAwards.for_long_night(cfg, wave, party_size, fathom, rng))


## A run ended having cleared `waves_cleared` waves: the awards of every Bell
## wave among them, in order.
static func award_run(cfg: BagGenData, save: CampaignSave, waves_cleared: int, party_size: int, fathom: int, rng: SimRng) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: int in range(BELL_EVERY, waves_cleared + 1, BELL_EVERY):
		out.append_array(award_bell_wave(cfg, save, wave, party_size, fathom, rng))
	return out


## The run is over, won or lost: every hero's bags go back to the pool.
static func finish_run(save: CampaignSave) -> void:
	if save != null:
		save.return_bags()
