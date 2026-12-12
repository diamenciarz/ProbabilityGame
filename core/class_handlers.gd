class_name ClassHandlers
extends RefCounted
## Loads each class module. Adding a class handler does not edit Battle.

const _Affineur = preload("res://core/classes/affineur/register.gd")
const _Bellringer = preload("res://core/classes/bellringer/register.gd")
const _KitchenWitch = preload("res://core/classes/kitchen_witch/register.gd")
const _Lamplighter = preload("res://core/classes/lamplighter/register.gd")
const _Lockkeeper = preload("res://core/classes/lockkeeper/register.gd")
const _NotaryOfTheDeep = preload("res://core/classes/notary_of_the_deep/register.gd")
const _ScrapShepherd = preload("res://core/classes/scrap_shepherd/register.gd")
const _Stoker = preload("res://core/classes/stoker/register.gd")
const _TheHalfDrowned = preload("res://core/classes/the_half_drowned/register.gd")
const _Underwriter = preload("res://core/classes/underwriter/register.gd")

static func register_effects() -> void:
	_Affineur.register_effects()
	_Bellringer.register_effects()
	_KitchenWitch.register_effects()
	_Lamplighter.register_effects()
	_Lockkeeper.register_effects()
	_NotaryOfTheDeep.register_effects()
	_ScrapShepherd.register_effects()
	_Stoker.register_effects()
	_TheHalfDrowned.register_effects()
	_Underwriter.register_effects()

static func register_moves() -> void:
	_Affineur.register_moves()
	_Bellringer.register_moves()
	_KitchenWitch.register_moves()
	_Lamplighter.register_moves()
	_Lockkeeper.register_moves()
	_NotaryOfTheDeep.register_moves()
	_ScrapShepherd.register_moves()
	_Stoker.register_moves()
	_TheHalfDrowned.register_moves()
	_Underwriter.register_moves()
