class_name CodexEntry
extends RefCounted
## One Codex entry, built from one content Resource (or a built-in page such
## as Telegraphs). Everything shown comes from the Resource's own fields.

## "<kind>/<id>", for example "card/jab". Used by links and UnlockState.
var key: String = ""
## class, card, die, dice_group, element, status, enemy, encounter,
## modifier, lore or page.
var kind: StringName = &""
## Codex tab: classes, cards, dice, elements, enemies, modifiers, lore.
var category: StringName = &""
var id: StringName = &""
var title: String = ""
var icon: Texture2D
## The Resource this entry describes (null for built-in pages).
var resource: Resource
## One line under the title (category, tier, kind...).
var summary: String = ""
## Rules text, one paragraph per line. Shown when Seen or Known.
var rules: PackedStringArray = PackedStringArray()
## Flavour and lore. Shown only when Known.
var lore: String = ""
## Heading -> PackedStringArray of Codex keys, in display order.
var links: Dictionary = {}
## Filter name -> PackedStringArray of values this entry matches.
var facets: Dictionary = {}
## Lower-case text the search matches: name, rules text and keywords.
var search_text: String = ""
var unlock_hint: String = ""
## How the entry unlocks: "always", "campaign" or "sightings".
var unlock_rule: StringName = &"campaign"
## Campaign Night that opens this entry (0 = not gated by a Night). Night 1
## is always open; Night N opens when Night N-1 is cleared.
var unlock_night: int = 0
## Class whose opening in a campaign makes this entry Known (the class itself,
## its cards and its dice groups). Empty for entries no class opens.
var unlocked_with_class: StringName = &""
## Sort keys.
var sort_cooldown: float = 0.0
var sort_class: String = ""
## Built-in page drawn by a special view: "telegraphs".
var page: StringName = &""


func add_link(heading: String, target_key: String) -> void:
	if target_key == "" or target_key == key:
		return
	var list: PackedStringArray = links.get(heading, PackedStringArray())
	if not list.has(target_key):
		list.append(target_key)
	links[heading] = list


func add_facet(facet: String, value: String) -> void:
	if value == "":
		return
	var list: PackedStringArray = facets.get(facet, PackedStringArray())
	if not list.has(value):
		list.append(value)
	facets[facet] = list


func linked_keys() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for heading: String in links:
		var list: PackedStringArray = links[heading]
		out.append_array(list)
	return out
