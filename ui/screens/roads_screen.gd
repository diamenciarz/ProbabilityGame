extends MenuScreen
## Play, Roads (menus.md; onboarding.md 2): the Road at Dusk of every unlocked
## hero that has one, Out the Door included. Each beat shows whether this
## profile has done it and a lamp for its Gold, and can be replayed on its
## own. Replays change no flag (RoadScreen).
##
## Out the Door replays with the hero the profile walked it with, else the
## first unlocked hero with a kit for it.

const LAMP_LIT: String = "● Gold"
const LAMP_DARK: String = "○ Gold"

var book: RoadBook
var _list: VBoxContainer


func build() -> void:
	app.refresh_codex_campaigns()
	book = RoadBook.load_default()
	var c: VBoxContainer = layout("Roads")
	c.add_child(UiKit.dim("Every hero's walk across town at dusk. Replay any beat; a lamp lights for each Gold."))
	_list = UiKit.vbox(6)
	c.add_child(UiKit.scroll(_list))
	_fill()


func on_shown() -> void:
	if _list != null:
		_fill()
	super.on_shown()


## The roads listed, in order: Out the Door, then each unlocked hero's.
func listed_roads() -> Array[RoadData]:
	var out: Array[RoadData] = []
	var otd: RoadData = book.out_the_door()
	if otd != null and otd_hero() != null:
		out.append(otd)
	for r: RoadData in book.roads:
		if not r.is_out_the_door() and app.codex.class_open(r.class_id):
			out.append(r)
	return out


## The hero Out the Door replays with.
func otd_hero() -> ClassData:
	var otd: RoadData = book.out_the_door()
	if otd == null:
		return null
	var walked: StringName = StringName(app.unlocks.out_the_door_class)
	if walked != &"" and otd.kit_for(walked) != null:
		return app.codex.find_class(walked)
	for k: RoadKitData in otd.kits:
		if app.codex.class_open(k.class_id):
			return app.codex.find_class(k.class_id)
	return null


func _fill() -> void:
	UiKit.clear(_list)
	for r: RoadData in listed_roads():
		var hero: ClassData = otd_hero() if r.is_out_the_door() else app.codex.find_class(r.class_id)
		if hero == null:
			continue
		var lit: int = 0
		for b: RoadBeatData in r.beats:
			if app.unlocks.has_gold(r.id, b.index):
				lit += 1
		var head: Label = UiKit.header("%s (%s) · lamps %d of %d" % [r.display_name, hero.display_name, lit, r.beats.size()])
		head.name = "Road_%s" % r.id
		_list.add_child(head)
		for b: RoadBeatData in r.beats:
			var row: HBoxContainer = UiKit.hbox()
			row.name = "%s_%d" % [r.id, b.index]
			row.add_child(UiKit.label("%d. %s" % [b.index, b.title]))
			row.add_child(UiKit.dim("walked" if app.unlocks.beat_done(r.id, b.index) else "not walked"))
			var lamp: Label = UiKit.label(LAMP_LIT if app.unlocks.has_gold(r.id, b.index) else LAMP_DARK)
			lamp.name = "Lamp"
			row.add_child(lamp)
			var play: Button = UiKit.button("Replay", replay.bind(r.id, b.index))
			play.name = "Replay"
			row.add_child(play)
			_list.add_child(row)


func replay(road_id: StringName, index: int) -> void:
	var r: RoadData = book.find(road_id)
	if r == null:
		return
	var hero: ClassData = otd_hero() if r.is_out_the_door() else app.codex.find_class(r.class_id)
	app.push(&"road", {"class_data": hero, "replay_road": road_id, "replay_beat": index, "autoplay": app.session.autoplay})
