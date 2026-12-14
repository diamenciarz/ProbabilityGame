class_name Night1SmokeReport
extends RefCounted
## Turns Night1SmokeHarness runs into a report: one row per class, dead cards
## over all of a class's seeds, the unlock checks and a flat problem list.

## The campaign roster (docs/campaign/onboarding.md, Who walks what): open on a
## fresh save, and the class each of Nights 1 to 4 unlocks.
const OPEN_AT_START: Array[String] = ["affineur", "bellringer", "kitchen_witch", "lamplighter", "lockkeeper", "stoker"]
const UNLOCKED_BY_NIGHT: Array[String] = ["scrap_shepherd", "underwriter", "notary_of_the_deep", "the_half_drowned"]


static func build(runs: Array, retry: Dictionary, give_up: Dictionary, locks: Dictionary) -> Dictionary:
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
	var fresh: Array = locks.get("fresh", [])
	for id: String in OPEN_AT_START:
		var ok: bool = not fresh.has(id)
		unlocks.append({"check": "%s open on a fresh save" % id, "ok": ok})
	for id: String in UNLOCKED_BY_NIGHT:
		unlocks.append({"check": "%s locked on a fresh save" % id, "ok": fresh.has(id)})
	var cleared: Array = []
	for r: Dictionary in runs:
		if r["result"] == "cleared":
			cleared.append(r)
	if cleared.is_empty():
		unlocks.append({"check": "a Night 1 win unlocks scrap_shepherd", "ok": false, "note": "no run cleared Night 1"})
	else:
		var r0: Dictionary = cleared[0]
		var gained: Array = r0["unlocked_by_run"]
		unlocks.append({"check": "a Night 1 win unlocks scrap_shepherd (%s seed %d)" % [r0["class"], r0["seed"]], "ok": gained.has("scrap_shepherd"), "note": "gained %s" % [gained]})
		var extra: Array = []
		for r: Dictionary in cleared:
			for k: String in r["unlocked_by_run"]:
				if k != "scrap_shepherd" and not extra.has(k):
					extra.append(k)
		unlocks.append({"check": "a Night 1 win unlocks no other class", "ok": extra.is_empty(), "note": "extra %s" % [extra]})
	unlocks.append({"check": "a lost Night unlocks nothing (%s seed %d)" % [give_up["class"], give_up["seed"]], "ok": (give_up["unlocked_by_run"] as Array).is_empty() and give_up["result"] == "lost", "note": "result %s, gained %s" % [give_up["result"], give_up["unlocked_by_run"]]})
	var after: Array = locks.get("after_clears", [])
	for i: int in UNLOCKED_BY_NIGHT.size():
		var id: String = UNLOCKED_BY_NIGHT[i]
		unlocks.append({"check": "%s open once Night %d is cleared on the save" % [id, i + 1], "ok": not after.has(id)})
	for u: Dictionary in unlocks:
		if not bool(u["ok"]):
			problems.append("unlock: %s fails%s" % [u["check"], (" (%s)" % u["note"]) if u.has("note") else ""])
	var retry_ok: bool = retry["result"] == "cleared" and int(retry["retries"]) >= 1 and int(retry["fights_lost"]) >= 1
	if not retry_ok:
		problems.append("retry after loss: %s seed %d: %s, retries %d" % [retry["class"], retry["seed"], retry["result"], retry["retries"]])
	for path: Array in [["retry path", retry], ["give-up path", give_up]]:
		var run: Dictionary = path[1]
		var seen: Array = []
		for s: String in run["softlocks"]:
			if not seen.has(s):
				seen.append(s)
				problems.append("soft-lock: %s %s seed %d: %s" % [path[0], run["class"], run["seed"], s])
		if int(run["errors"]) > 0:
			problems.append("errors: %s %s seed %d: %d, first %s" % [path[0], run["class"], run["seed"], run["errors"], run["first_error"]])
	return {"rows": rows, "unlocks": unlocks, "retry": retry, "give_up": give_up, "locks": locks, "problems": problems}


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
	lines.append("Retry after loss (%s, seed %d): %s, %d retries, %d fights won, %d lost." % [r["class"], r["seed"], r["result"], r["retries"], r["fights_won"], r["fights_lost"]])
	var g: Dictionary = report["give_up"]
	lines.append("Give up after loss (%s, seed %d): %s, summary won %s." % [g["class"], g["seed"], g["result"], g["summary_won"]])
	lines.append("")
	lines.append("Problems: %d" % (report["problems"] as Array).size())
	for p: String in report["problems"]:
		lines.append("- " + p)
	return "\n".join(lines)
