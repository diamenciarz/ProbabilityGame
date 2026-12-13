class_name SymbolData
extends Resource
## One face symbol (dice rules 1.1). Saved as res://data/symbols/<id>.tres.
## RulesData.symbols lists them; SymbolData.find(id) loads one by id.

enum Kind { COMMON, RARE, BLANK }
enum BasicUse { NONE, CHARGE, STEP, COVER, WIND, HAUL, SPARK, STAND_IN, PICK }

const DIR: String = "res://data/symbols/%s.tres"

static var _cache: Dictionary[StringName, SymbolData] = {}

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.COMMON
## The socket it fills (SocketData.Kind). Blank fills none (-1).
@export var socket: int = -1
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


static func price_of(symbol_id: StringName) -> float:
	var s: SymbolData = find(symbol_id)
	return s.price if s != null else 0.0
