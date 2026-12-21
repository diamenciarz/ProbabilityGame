class_name Night1SmokeReport
extends RefCounted
## Turns Night1SmokeHarness runs into a report: one row per class, dead cards
## over all of a class's seeds, the unlock checks and a flat problem list.

## The campaign roster (docs/campaign/onboarding.md, Who walks what): open on a
## fresh save, and the class each of Nights 1 to 4 unlocks (Nights 1 and 2
## have content and are played here).
const OPEN_AT_START: Array[String] = ["affineur", "bellringer", "kitchen_witch", "lamplighter", "lockkeeper", "stoker"]
const UNLOCKED_BY_NIGHT: Array[String] = ["scrap_shepherd", "underwriter", "notary_of_the_deep", "the_half_drowned"]


## `night` is the Night the runs played: the unlock checks look for the class
## that Night opens, on a save with every earlier Night cleared.
static func build(runs: Array, retry: Dictionary, give_up: Dictionary, night: int = 1) -> Dictionary:
	var problems: Array = []
	var rows: Array = []
	var by_class: Dictionary = {}
	for r: Dictionary in runs:
		var c: String = r["class"]
		if not by_class.has(c):
			by_class[c] = []
		(by_class[c] as Array).append(r)
	for c: String in by_class:
		var list: Array = by_class[c]
		var results: PackedStringArray = PackedStringArray()
		var won: PackedStringArray = PackedStringArray()
		var errors: int = 0
		var first_error: String = ""
		var softlocks: Array = []
		var cards: Dictionary = {}
		for r: Dictionary in list:
			results.append("%s (seed %d)" % [r["result"], r["seed"]])
			won.append(str(r["fights_won"]))
			errors += int(r["errors"])
			if first_error.is_empty() and not String(r["first_error"]).is_empty():
				first_error = "seed %d: %s" % [r["seed"], r["first_error"]]
			# A retried fight replays the same seed, so one stall can repeat.
			for s: String in r["softlocks"]:
				var line: String = "seed %d: %s" % [r["seed"], s]
				if softlocks.has(line):
					continue
				softlocks.append(line)
				problems.append("soft-lock: %s seed %d: %s" % [c, r["seed"], s])
			if int(r["errors"]) > 0:
				problems.append("errors: %s seed %d: %d, first %s" % [c, r["seed"], r["errors"], r["first_error"]])
			if r["result"] != "cleared":
				problems.append("not cleared: %s seed %d: %s after %d fights won" % [c, r["seed"], r["result"], r["fights_won"]])
			for id: String in r["cards"]:
				var row: Dictionary = r["cards"][id]
				if not cards.has(id):
					cards[id] = {"drawn": false, "playable": false, "played": 0, "effect": false}
				var acc: Dictionary = cards[id]
				acc["drawn"] = bool(acc["drawn"]) or bool(row["drawn"])
				acc["playable"] = bool(acc["playable"]) or bool(row["playable"])
				acc["played"] = int(acc["played"]) + int(row["played"])
				acc["effect"] = bool(acc["effect"]) or bool(row["effect"])
		var dead: Array = []
		for id: String in cards:
			var acc: Dictionary = cards[id]
			var why: String = ""
			if not bool(acc["drawn"]):
				why = "never drawn"
			elif not bool(acc["playable"]):
				why = "never playable"
			elif int(acc["played"]) == 0:
				why = "playable, never played"
			elif not bool(acc["effect"]):
				why = "played %d times, no effect" % int(acc["played"])
			if not why.is_empty():
				dead.append("%s (%s)" % [id, why])
				problems.append("dead card: %s %s: %s over %d seeds" % [c, id, why, list.size()])
		rows.append({
			"class": c, "results": ", ".join(results), "fights_won": " / ".join(won),
			"errors": errors, "first_error": first_error, "softlocks": softlocks, "dead_cards": dead, "cards": cards,
		})
	var unlocks: Array = []
	var fresh: Array = []
	if not runs.is_empty():
		fresh = (runs[0] as Dictionary)["locked_before"]
	var open_now: Array = []
	for id: String in Night1SmokeHarness.CLASS_IDS:
		if not fresh.has(id):
			open_now.append(id)
	var want: Array = OPEN_AT_START.duplicate()
	for n: int in range(1, mini(night, UNLOCKED_BY_NIGHT.size() + 1)):
		want.append(UNLOCKED_BY_NIGHT[n - 1])
	var gain: String = "" if night > UNLOCKED_BY_NIGHT.size() else UNLOCKED_BY_NIGHT[night - 1]
	var start: String = "a fresh save" if night <= 1 else ("a save with Night 1 cleared" if night == 2 else "a save with Nights 1 to %d cleared" % (night - 1))
	open_now.sort()
	want.sort()
	var which: String = "starter classes" if night <= 1 else "classes"
	unlocks.append({"check": "exactly the %d %s open on %s" % [want.size(), which, start], "ok": open_now == want, "note": "open %s" % [open_now]})
	if gain == "":
		unlocks.append({"check": "Night %d opens no class" % night, "ok": fresh.is_empty(), "note": "locked %s" % [fresh]})
	else:
		unlocks.append({"check": "%s locked on %s" % [gain, start], "ok": fresh.has(gain)})
	var winner: Dictionary = {}
	for r: Dictionary in runs:
		if r["result"] == "cleared" and (gain == "" or r["class"] != gain):
			winner = r
			break
	if gain == "":
		var won_none: bool = not winner.is_empty() and (winner["unlocked_by_run"] as Array).is_empty()
		unlocks.append({"check": "a Night %d win unlocks no class" % night, "ok": won_none, "note": "gained %s" % [winner.get("unlocked_by_run", [])]})
	elif winner.is_empty():
		unlocks.append({"check": "a Night %d win unlocks %s" % [night, gain], "ok": false, "note": "no run cleared Night %d" % night})
	else:
		var after: Array = winner["locked_after"]
		unlocks.append({"check": "a Night %d win unlocks %s (%s seed %d)" % [night, gain, winner["class"], winner["seed"]], "ok": not after.has(gain), "note": "gained %s" % [winner["unlocked_by_run"]]})
	var lost_after: Array = give_up["locked_after"]
	if gain == "":
		unlocks.append({"check": "a lost Night %d unlocks nothing" % night, "ok": give_up["result"] == "lost" and (give_up["unlocked_by_run"] as Array).is_empty(), "note": "result %s" % give_up["result"]})
	else:
		unlocks.append({"check": "%s still locked after a lost Night (%s seed %d)" % [gain, give_up["class"], give_up["seed"]], "ok": give_up["result"] == "lost" and lost_after.has(gain) and (give_up["unlocked_by_run"] as Array).is_empty(), "note": "result %s, gained %s" % [give_up["result"], give_up["unlocked_by_run"]]})
	for r: Dictionary in runs:
		if r["result"] == "cleared" and String(r["citizens_shown"]).is_empty():
			problems.append("summary: %s seed %d reached the night summary without a citizens line" % [r["class"], r["seed"]])
	for u: Dictionary in unlocks:
		if not bool(u["ok"]):
			problems.append("unlock: %s fails%s" % [u["check"], (" (%s)" % u["note"]) if u.has("note") else ""])
	var retry_ok: bool = retry["result"] == "cleared" and int(retry["retries"]) >= 1 and int(retry["fights_lost"]) >= 1
	if not retry_ok:
		problems.append("retry after loss: %s seed %d: %s, retries %d" % [retry["class"], retry["seed"], retry["result"], retry["retries"]])
	var eased: Array = retry_easings(retry)
	if eased.is_empty():
		problems.append("retry after loss: no Easing reached a fight after the retry (offered %s)" % [retry["easings_offered"]])
	for path: Array in [["retry path", retry], ["give-up path", give_up]]:
		var run: Dictionary = path[1]
		var seen: Array = []
		for s: String in run["softlocks"]:
			if not seen.has(s):
				seen.append(s)
				problems.append("soft-lock: %s %s seed %d: %s" % [path[0], run["class"], run["seed"], s])
		if int(run["errors"]) > 0:
			problems.append("errors: %s %s seed %d: %d, first %s" % [path[0], run["class"], run["seed"], run["errors"], run["first_error"]])
	return {"rows": rows, "unlocks": unlocks, "retry": retry, "give_up": give_up, "runs": runs, "problems": problems}


## The Easings each fight after the retry was built with, and whether they
## took hold (Steady Clock slows the fight, Gentle Fire softens friendly
## fire): one line per fight that had any.
static func retry_easings(retry: Dictionary) -> Array:
	var out: Array = []
	var fights: Array = retry.get("fight_modifiers", [])
	for i: int in range(1, fights.size()):
		var f: Dictionary = fights[i]
		var mods: Array = f["modifiers"]
		if mods.is_empty():
			continue
		var speed_ok: bool = not mods.has("steady_clock") or int(f["speed_percent"]) < 100
		var fire_ok: bool = not mods.has("gentle_fire") or (int(f.get("friendly_percent", 100)) < 100 and bool(f.get("no_harmful_ally_status", false)))
		out.append("%s: %s, speed %d%%, friendly damage %d%%%s%s" % [f["encounter"], ", ".join(PackedStringArray(mods)), f["speed_percent"], int(f.get("friendly_percent", 100)), "" if speed_ok else " (Steady Clock did not slow it)", "" if fire_ok else " (Gentle Fire did not soften friendly fire)"])
	return out


static func markdown(report: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("| Class | Result per seed | Fights won per seed | Errors | Soft-locks | Dead cards |")
	lines.append("|---|---|---|---|---|---|")
	for row: Dictionary in report["rows"]:
		var sl: Array = row["softlocks"]
		var dead: Array = row["dead_cards"]
		lines.append("| %s | %s | %s | %s | %s | %s |" % [
			row["class"], row["results"], row["fights_won"],
			str(row["errors"]) if int(row["errors"]) == 0 else "%d (%s)" % [row["errors"], row["first_error"]],
			"none" if sl.is_empty() else "<br>".join(PackedStringArray(sl)),
			"none" if dead.is_empty() else ", ".join(PackedStringArray(dead)),
		])
	lines.append("")
	lines.append("| Unlock check | Pass |")
	lines.append("|---|---|")
	for u: Dictionary in report["unlocks"]:
		lines.append("| %s | %s |" % [u["check"], ("yes" if bool(u["ok"]) else "**no**") + ((" (%s)" % u["note"]) if u.has("note") else "")])
	var r: Dictionary = report["retry"]
	lines.append("")
	lines.append("Retry after loss (%s, seed %d): %s, %d retries, %d fights won, %d lost. Easings offered: %s." % [r["class"], r["seed"], r["result"], r["retries"], r["fights_won"], r["fights_lost"], r["easings_offered"]])
	for line: String in retry_easings(r):
		lines.append("- " + line)
	var g: Dictionary = report["give_up"]
	lines.append("Give up after loss (%s, seed %d): %s, summary won %s." % [g["class"], g["seed"], g["result"], g["summary_won"]])
	lines.append("")
	lines.append("Citizens line on the night summary:")
	for run: Dictionary in report.get("runs", []):
		lines.append("- %s seed %d: %s" % [run["class"], run["seed"], run["citizens_shown"] if not String(run["citizens_shown"]).is_empty() else "(none)"])
	lines.append("")
	lines.append("Problems: %d" % (report["problems"] as Array).size())
	for p: String in report["problems"]:
		lines.append("- " + p)
	return "\n".join(lines)
