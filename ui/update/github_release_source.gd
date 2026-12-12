class_name GitHubReleaseSource
extends ReleaseSource
## Reads the latest release from the GitHub REST API without a token, and
## downloads its assets. Needs a Node in the tree to host HTTPRequests.

const DEFAULT_URL: String = "https://api.github.com/repos/diamenciarz/BellAndBrine-releases/releases/latest"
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
	var body: PackedByteArray = await _http_get(url, "", API_TIMEOUT, ["Accept: application/vnd.github+json"])
	if body.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func fetch_text(text_url: String) -> String:
	var body: PackedByteArray = await _http_get(text_url, "", API_TIMEOUT, [])
	return body.get_string_from_utf8()


func download(file_url: String, path: String) -> bool:
	await _http_get(file_url, path, DOWNLOAD_TIMEOUT, [])
	return FileAccess.file_exists(path) and _last_ok



## GETs `get_url`, following redirects. With `path`, streams the body to that
## file and returns an empty array. Empty on any failure.
func _http_get(get_url: String, path: String, timeout: float, headers: PackedStringArray) -> PackedByteArray:
	_last_ok = false
	if _host == null or not _host.is_inside_tree():
		return PackedByteArray()
	var http: HTTPRequest = HTTPRequest.new()
	http.timeout = timeout
	http.max_redirects = 8
	http.download_file = path
	_host.add_child(http)
	if http.request(get_url, headers) != OK:
		http.queue_free()
		return PackedByteArray()
	var reply: Array = await http.request_completed
	http.queue_free()
	var result: int = reply[0]
	var code: int = reply[1]
	_last_ok = result == HTTPRequest.RESULT_SUCCESS and code == 200
	if not _last_ok:
		return PackedByteArray()
	return reply[3]
