class_name NetStub
extends RefCounted
## STUB. Networking (net/) is not built yet. The Host and Join by IP screens
## call these functions so the menus are complete; they return clear "not
## built yet" results. Replace with the real ENet layer described in
## docs/architecture.md (Multiplayer).

const NOT_BUILT: String = "Networking is not built yet (stub)."


## Opens a lobby for others to join. Always succeeds locally; nobody can
## connect yet.
static func host(port: int) -> Dictionary:
	return {"ok": true, "ip": local_ip(), "port": port, "note": NOT_BUILT + " Others cannot join yet."}


## Tries to join a host. Returns {"ok": false, "reason": ...}. Real reasons
## will be: host full, version mismatch, timed out.
static func join(ip: String, port: int) -> Dictionary:
	if ip.strip_edges() == "" or port <= 0 or port > 65535:
		return {"ok": false, "reason": "Enter an IP address and a port from 1 to 65535."}
	return {"ok": false, "reason": NOT_BUILT}


static func local_ip() -> String:
	for a: String in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "127.0.0.1"
