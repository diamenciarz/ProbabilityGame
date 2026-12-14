class_name StateReplica
extends RefCounted
## Copies the host's Battle to a client, one tick at a time, so the client
## renders the host's state without simulating anything.
##
## The host walks the object graph from the Battle every tick and sends what
## changed since the last tick: new objects whole, known objects as the script
## variables whose value changed. Loaded resources go by path. Objects that do
## not change once made (events, the setup, resources) are sent once. The
## event log is append-only and goes as the new tail only.
##
## The client starts from the Battle it built from the same setup and binds the
## host's root to it. An object the host sends for the first time takes over the
## client object that holds the same place (same field, index or key, same
## script) when there is one, so the views keep the units and hands they were
## given; otherwise the client makes a new one. After `apply`, the client's
## Battle has the host's state: `BattleStateHash` gives the same string.
##
## Wire: `delta()` returns an Array of entries `[id, script_key, props]`.
## `script_key` is "" for an object the client already has. `props` is a flat
## Array `[name, value, name, value, ...]`. Values are Variants with these
## tagged forms: `{"o": id}` an object, `{"r": path}` a loaded resource,
## `{"m": [k, v, k, v, ...]}` a dictionary, `{"a": [...]}` items appended to the
## array the client already has. Arrays are Arrays of encoded values.

const ROOT_ID: int = 1
## Script variables that only ever grow at the end, sent as their new tail.
const APPEND_ONLY: Dictionary[StringName, bool] = {&"events": true}
## Scripts whose objects never change after they are made, so they are sent once.
const FROZEN_SCRIPTS: Array[StringName] = [&"BattleEvent", &"BattleSetup", &"HeroSetup"]
## Native classes copied through their stored properties.
const NATIVE_PROPS: Dictionary[StringName, PackedStringArray] = {
	&"RandomNumberGenerator": ["seed", "state"],
}

static var _inner_keys: Dictionary = {}
static var _inner_scripts: Dictionary = {}
static var _inner_ready: bool = false
static var _prop_cache: Dictionary = {}

var _root: Object
# Host side.
var _ids: Dictionary = {}
var _last: Dictionary = {}
var _frozen: Dictionary = {}
var _sent_len: Dictionary = {}
## Last plain value (an Array or Dictionary that holds no objects) per object
## and name, so an unchanged one is not encoded again.
var _plain: Dictionary = {}
var _has_obj: bool = false
var _next_id: int = ROOT_ID
# Client side.
var _objs: Dictionary = {}
var _bound: Dictionary = {}
var _new_keys: Dictionary = {}
## Objects the last `delta()` sent or `apply()` received, for tests and logs.
var last_count: int = 0


## Host: replicates `root` (the Battle).
static func host(root: Object) -> StateReplica:
	var r: StateReplica = StateReplica.new()
	r._root = root
	r._ids[root] = ROOT_ID
	r._next_id = ROOT_ID + 1
	return r


## Client: `root` (the Battle built from the same setup) stands for the host's root.
static func client(root: Object) -> StateReplica:
	var r: StateReplica = StateReplica.new()
	r._root = root
	r._objs[ROOT_ID] = root
	r._bound[root] = ROOT_ID
	return r


## The Battle this replica copies from (host) or into (client).
func root() -> Object:
	return _root


# --- Host -------------------------------------------------------------------

## Everything that changed since the previous call. The first call sends the
## whole graph.
func delta() -> Array:
	var out: Array = []
	var queue: Array[Object] = [_root]
	var visited: Dictionary = {_root: true}
	var head: int = 0
	while head < queue.size():
		var o: Object = queue[head]
		head += 1
		var id: int = 0
		var fresh: bool = false
		if _ids.has(o):
			id = _ids[o]
			fresh = not _last.has(id)
		else:
			id = _next_id
			_next_id += 1
			_ids[o] = id
			fresh = true
		if not fresh and _frozen.has(id):
			continue
		var key: String = script_key(o) if fresh else ""
		if fresh and o is Resource and _loadable_path(o as Resource) != "":
			# Referenced by path; never sent as an entry.
			continue
		var last: Dictionary = _last.get(id, {})
		var plain: Dictionary = _plain.get(id, {})
		var props: Array = []
		for name: StringName in prop_names(o):
			var v: Variant = o.get(name)
			var enc: Variant
			if APPEND_ONLY.has(name) and v is Array:
				var arr: Array = v
				var sent: int = int(_sent_len.get(id, 0))
				if sent > arr.size():
					sent = 0
				var tail: Array = []
				for i: int in range(sent, arr.size()):
					tail.append(_enc(arr[i], queue, visited))
				_sent_len[id] = arr.size()
				if fresh or sent == 0:
					props.append(name)
					props.append(tail)
				elif not tail.is_empty():
					props.append(name)
					props.append({"a": tail})
				continue
			var t: int = typeof(v)
			if t != TYPE_OBJECT and t != TYPE_ARRAY and t != TYPE_DICTIONARY:
				if fresh or not last.has(name) or last[name] != v:
					last[name] = v
					props.append(name)
					props.append(v)
				continue
			var container: bool = t != TYPE_OBJECT
			if container and not fresh and plain.has(name) and plain[name] == v:
				continue
			_has_obj = false
			enc = _enc(v, queue, visited)
			if container:
				if _has_obj:
					plain.erase(name)
				else:
					plain[name] = (v as Array).duplicate(true) if v is Array else (v as Dictionary).duplicate(true)
			if fresh or not last.has(name) or last[name] != enc:
				last[name] = enc
				props.append(name)
				props.append(enc)
		_last[id] = last
		_plain[id] = plain
		if fresh and _is_frozen(o):
			_frozen[id] = true
			_last[id] = {}
			_plain.erase(id)
		if fresh or not props.is_empty():
			out.append([id, key, props])
	last_count = out.size()
	return out


func _enc(v: Variant, queue: Array[Object], visited: Dictionary) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			var o: Object = v
			if o == null:
				return null
			_has_obj = true
			if o is Resource:
				var path: String = _loadable_path(o as Resource)
				if path != "":
					return {"r": path}
			if not _ids.has(o):
				_ids[o] = _next_id
				_next_id += 1
			if not visited.has(o):
				visited[o] = true
				queue.append(o)
			return {"o": _ids[o]}
		TYPE_ARRAY:
			var src: Array = v
			var arr: Array = []
			arr.resize(src.size())
			for i: int in src.size():
				arr[i] = _enc(src[i], queue, visited)
			return arr
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var flat: Array = []
			for k: Variant in d:
				flat.append(_enc(k, queue, visited))
				flat.append(_enc(d[k], queue, visited))
			return {"m": flat}
	return v


static func _is_frozen(o: Object) -> bool:
	if o is Resource:
		return true
	var s: Script = o.get_script()
	return s != null and FROZEN_SCRIPTS.has(s.get_global_name())


## A resource the client can load itself: a file, or a sub-resource of one.
static func _loadable_path(res: Resource) -> String:
	var path: String = res.resource_path
	if path.begins_with("res://"):
		return path
	return ""


# --- Client -----------------------------------------------------------------

## Applies one `delta()` from the host.
func apply(entries: Array) -> void:
	_new_keys.clear()
	for entry: Variant in entries:
		var e: Array = entry
		if String(e[1]) != "":
			_new_keys[int(e[0])] = String(e[1])
	for entry: Variant in entries:
		var e: Array = entry
		var id: int = int(e[0])
		var o: Object = _objs.get(id)
		if o == null:
			o = _make(id, String(e[1]))
			if o == null:
				continue
		var props: Array = e[2]
		var i: int = 0
		while i + 1 < props.size():
			_set_prop(o, StringName(str(props[i])), props[i + 1])
			i += 2
	last_count = entries.size()
	_new_keys.clear()


func _set_prop(o: Object, name: StringName, enc: Variant) -> void:
	var cur: Variant = o.get(name)
	if enc is Dictionary and (enc as Dictionary).has("a") and cur is Array:
		var tail: Array = (enc as Dictionary)["a"]
		var arr: Array = cur
		for item: Variant in tail:
			arr.append(_dec(item, null))
		return
	var val: Variant = _dec(enc, cur)
	if cur is Array and val is Array:
		(cur as Array).assign(val as Array)
	elif cur is Dictionary and val is Dictionary:
		(cur as Dictionary).assign(val as Dictionary)
	else:
		o.set(name, val)


## `hint` is the client's current value at the same place, used to pair a new
## object with the client object already there.
func _dec(enc: Variant, hint: Variant) -> Variant:
	match typeof(enc):
		TYPE_DICTIONARY:
			var d: Dictionary = enc
			if d.has("o"):
				return _resolve(int(d["o"]), hint)
			if d.has("r"):
				return _load(String(d["r"]))
			if d.has("m"):
				var flat: Array = d["m"]
				var hd: Dictionary = hint if hint is Dictionary else {}
				var out: Dictionary = {}
				var i: int = 0
				while i + 1 < flat.size():
					var k: Variant = _dec(flat[i], null)
					out[k] = _dec(flat[i + 1], hd.get(k) if hd.has(k) else null)
					i += 2
				return out
			return d
		TYPE_ARRAY:
			var src: Array = enc
			var ha: Array = hint if hint is Array else []
			var out: Array = []
			out.resize(src.size())
			for i: int in src.size():
				out[i] = _dec(src[i], ha[i] if i < ha.size() else null)
			return out
	return enc


func _resolve(id: int, hint: Variant) -> Object:
	if _objs.has(id):
		return _objs[id]
	var key: String = _new_keys.get(id, "")
	if hint is Object and hint != null and not _bound.has(hint) and key != "" and script_key(hint as Object) == key:
		_objs[id] = hint
		_bound[hint] = id
		return hint
	return _make(id, key)


func _make(id: int, key: String) -> Object:
	if _objs.has(id):
		return _objs[id]
	var o: Object = instantiate(key)
	if o == null:
		push_error("StateReplica: cannot make object %d (%s)" % [id, key])
		return null
	_objs[id] = o
	_bound[o] = id
	return o


static func _load(path: String) -> Resource:
	if ResourceLoader.has_cached(path):
		return ResourceLoader.get_cached_ref(path)
	var cut: int = path.find("::")
	if cut >= 0:
		load(path.substr(0, cut))
		if ResourceLoader.has_cached(path):
			return ResourceLoader.get_cached_ref(path)
		return null
	return load(path)


# --- Scripts and properties ---------------------------------------------------

## "res://path.gd", "res://outer.gd::Inner" for an inner class, or
## "native:Class" for an object with no script.
static func script_key(o: Object) -> String:
	var s: Script = o.get_script()
	if s == null:
		return "native:" + o.get_class()
	if s.resource_path != "":
		return s.resource_path
	_index_inner()
	return _inner_keys.get(s, "")


static func instantiate(key: String) -> Object:
	if key.begins_with("native:"):
		var cls: String = key.substr(7)
		return ClassDB.instantiate(cls) if ClassDB.can_instantiate(cls) else null
	var s: GDScript = null
	if key.contains("::"):
		_index_inner()
		s = _inner_scripts.get(key) as GDScript
	elif key != "":
		s = load(key) as GDScript
	if s == null:
		return null
	var args: Array = []
	for m: Dictionary in s.get_script_method_list():
		if String(m["name"]) != "_init":
			continue
		var given: int = (m["args"] as Array).size() - (m["default_args"] as Array).size()
		for i: int in given:
			args.append(_default_of(int((m["args"] as Array)[i]["type"])))
		break
	return s.callv("new", args)


static func _default_of(type: int) -> Variant:
	match type:
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_STRING:
			return ""
		TYPE_STRING_NAME:
			return &""
	return null


## Script variables of `o` (or the stored properties of a native class), minus
## Callables and Signals, which do not cross the wire.
static func prop_names(o: Object) -> Array[StringName]:
	var key: String = script_key(o)
	if _prop_cache.has(key):
		return _prop_cache[key]
	var out: Array[StringName] = []
	if o.get_script() == null:
		for name: String in NATIVE_PROPS.get(StringName(o.get_class()), PackedStringArray()):
			out.append(StringName(name))
	else:
		for p: Dictionary in o.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var t: int = int(p["type"])
			if t == TYPE_CALLABLE or t == TYPE_SIGNAL:
				continue
			out.append(StringName(p["name"]))
	_prop_cache[key] = out
	return out


## Inner classes have no path of their own: key them by their outer script.
static func _index_inner() -> void:
	if _inner_ready:
		return
	_inner_ready = true
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var path: String = String(c["path"])
		if not path.ends_with(".gd"):
			continue
		var outer: GDScript = load(path) as GDScript
		if outer != null:
			_index_constants(outer, path)


static func _index_constants(s: GDScript, prefix: String) -> void:
	var consts: Dictionary = s.get_script_constant_map()
	for name: String in consts:
		var v: Variant = consts[name]
		if v is GDScript and (v as GDScript).resource_path == "":
			var key: String = "%s::%s" % [prefix, name]
			_inner_keys[v] = key
			_inner_scripts[key] = v
			_index_constants(v as GDScript, key)
