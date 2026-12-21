class_name GitHubReleaseSource
extends ReleaseSource
## Reads the latest release from the GitHub REST API without a token, and
## downloads its assets. Needs a Node in the tree to host HTTPRequests.
## No secret is sent: GitHub's unauthenticated API is enough for a public repo.

const REPO: String = "diamenciarz/ProbabilityGame"
const DEFAULT_URL: String = "https://api.github.com/repos/diamenciarz/ProbabilityGame/releases/latest"
const USER_AGENT: String = "ProbabilityGame-Updater"
const API_TIMEOUT: float = 10.0
const DOWNLOAD_TIMEOUT: float = 600.0

var url: String = DEFAULT_URL
var _host: Node
var _last_ok: bool = false


func _init(host: Node, release_url: String = "") -> void:
	_host = host
	if release_url != "":
		url = release_url


func fetch_latest() -> Dictionary:
	last_error = ""
	last_code = 0
	var reply: Dictionary = await _http_get(url, "", API_TIMEOUT, api_headers())
	last_code = int(reply.get("code", 0))
	if not bool(reply.get("ok", false)):
		last_error = str(reply.get("error", "Could not reach the update server."))
		return {}
	var parsed: Dictionary = parse_latest_body(str(reply.get("body", "")))
	if parsed.is_empty():
		last_error = "The latest release could not be read."
		return {}
	return parsed


func fetch_text(text_url: String) -> String:
	last_error = ""
	var reply: Dictionary = await _http_get(text_url, "", API_TIMEOUT, download_headers())
	last_code = int(reply.get("code", 0))
	if not bool(reply.get("ok", false)):
		last_error = str(reply.get("error", "Could not read the release checksum."))
		return ""
	return str(reply.get("body", ""))


func download(file_url: String, path: String) -> bool:
	last_error = ""
	var reply: Dictionary = await _http_get(file_url, path, DOWNLOAD_TIMEOUT, download_headers())
	last_code = int(reply.get("code", 0))
	if not bool(reply.get("ok", false)):
		last_error = str(reply.get("error", "The download failed."))
		return false
	if not FileAccess.file_exists(path):
		last_error = "The download failed."
		return false
	return true


## Headers for the releases API. User-Agent is required by GitHub; no token.
static func api_headers() -> PackedStringArray:
	return PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: %s" % USER_AGENT,
		"X-GitHub-Api-Version: 2022-11-28",
	])


static func download_headers() -> PackedStringArray:
	return PackedStringArray(["User-Agent: %s" % USER_AGENT])


## Parses a latest-release body. {} when the JSON is missing or not an object.
static func parse_latest_body(body: String) -> Dictionary:
	var text: String = body.strip_edges()
	if text == "":
		return {}
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	return parsed if parsed is Dictionary else {}


## Player-facing reason for an HTTPRequest result and status code.
static func error_for(result: int, code: int) -> String:
	if result == HTTPRequest.RESULT_TIMEOUT:
		return "The update check timed out."
	if result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CANT_RESOLVE \
			or result == HTTPRequest.RESULT_CONNECTION_ERROR or result == HTTPRequest.RESULT_NO_RESPONSE \
			or result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "Could not reach the update server."
	if result != HTTPRequest.RESULT_SUCCESS:
		return "The update check failed."
	if code == 404:
		return "No published Windows release was found."
	if code == 403 or code == 429:
		return "GitHub rate-limited the update check. Try again later."
	if code == 401:
		return "The release feed is not public."
	if code >= 500:
		return "The update server returned an error."
	if code != 200:
		return "The update check failed (HTTP %d)." % code
	return ""


## GETs `get_url`, following redirects. With `path`, streams the body to that
## file. Always returns a dictionary with ok, code, body and error.
func _http_get(get_url: String, path: String, timeout: float, headers: PackedStringArray) -> Dictionary:
	_last_ok = false
	var fail: Dictionary = {"ok": false, "code": 0, "body": "", "error": "Could not reach the update server."}
	if _host == null or not _host.is_inside_tree():
		return fail
	var http: HTTPRequest = HTTPRequest.new()
	http.timeout = timeout
	http.max_redirects = 8
	http.download_file = path
	_host.add_child(http)
	if http.request(get_url, headers) != OK:
		http.queue_free()
		fail["error"] = "The update check failed."
		return fail
	var reply: Array = await http.request_completed
	http.queue_free()
	var result: int = int(reply[0])
	var code: int = int(reply[1])
	var body_bytes: PackedByteArray = reply[3]
	var err: String = error_for(result, code)
	_last_ok = err == ""
	if not _last_ok:
		if path != "" and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return {"ok": false, "code": code, "body": "", "error": err}
	var body: String = "" if path != "" else body_bytes.get_string_from_utf8()
	return {"ok": true, "code": code, "body": body, "error": ""}
