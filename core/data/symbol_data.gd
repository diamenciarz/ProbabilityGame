class_name SymbolData
extends Resource
## One face symbol (dice rules 1.1). Saved as res://data/symbols/<id>.tres.
## RulesData.symbols lists them; RulesData.symbol(id) and SymbolData.find(id) look one up.

enum Kind { COMMON, RARE, BLANK }
enum BasicUse { NONE, CHARGE, STEP, COVER, WIND, HAUL, SPARK, STAND_IN, PICK }
## The socket a symbol fills. The numbers are the socket kinds of dice rules 1.2
## (FORCE 0, MOTION 1, WARD 2, SPRING 3, RARE 5), so they carry over unchanged
## once cards read symbols.
enum Fills { NONE = -1, FORCE = 0, MOTION = 1, WARD = 2, SPRING = 3, RARE = 5 }

const DIR: String = "res://data/symbols/%s.tres"
## The ids of the nine symbols, in rules order.
const IDS: Array[StringName] = [&"force", &"motion", &"ward", &"spring", &"hook", &"fork", &"poppet", &"key", &"blank"]

static var _cache: Dictionary[StringName, SymbolData] = {}

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.COMMON
## The socket it fills. Blank fills none.
@export var socket: Fills = Fills.NONE
@export var basic_use: BasicUse = BasicUse.NONE
## Per count: Charge +1, Cover 2 Ward, Wind 1.0 s, Haul 1 hex, Spark 1 damage, Stand-in 3 Ward.
@export var basic_amount: float = 0.0
## Most a basic use can bank (Charge 3). 0 means no cap.
@export var basic_cap: int = 0
## Hexes from the hero for basic uses with a target.
@export var basic_range: int = 0
## Rare symbols in a card, per count: Hook hexes pulled, Fork percent of the first damage, Poppet Ward.
@export var card_amount: float = 0.0
## Fork: hexes from the first unit hit to the echo target.
@export var card_range: int = 0
## Value budget price per count (dice rules 3.1).
@export var price: float = 0.0
@export var icon: Texture2D


## The symbol with this id, loaded once from data/symbols. Null if there is none.
static func find(symbol_id: StringName) -> SymbolData:
	if _cache.has(symbol_id):
		return _cache[symbol_id]
	var path: String = DIR % symbol_id
	var s: SymbolData = load(path) as SymbolData if ResourceLoader.exists(path) else null
	_cache[symbol_id] = s
	return s


## Price per count of a symbol id; 0 for an unknown id.
static func price_of(symbol_id: StringName) -> float:
	var s: SymbolData = find(symbol_id)
	return s.price if s != null else 0.0


func is_rare() -> bool:
	return kind == Kind.RARE


func is_blank() -> bool:
	return kind == Kind.BLANK
