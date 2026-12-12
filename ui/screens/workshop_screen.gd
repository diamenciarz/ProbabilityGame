extends MenuScreen
## Workshop after fights 2 and 4 (menus.md, Workshop): Remove one card or
## Upgrade one card. Upgrade shows before and after; Remove is blocked at the
## minimum deck size with the reason shown.

const UPGRADE_NAMES: Dictionary = {
	RunDeck.Upgrade.LISTED: "Listed upgrade",
	RunDeck.Upgrade.DAMAGE: "+damage",
	RunDeck.Upgrade.COOLDOWN: "-cooldown",
	RunDeck.Upgrade.DURATION: "+duration",
	RunDeck.Upgrade.RANGE: "+range",
}

var remove_blocked_reason: String = ""
var _list: VBoxContainer
var _compare: HBoxContainer
var _mode: StringName = &"remove"


func build() -> void:
	layout("Workshop", false)
	var tabs: HBoxContainer = UiKit.hbox()
	tabs.add_child(UiKit.button("Remove a card", _set_mode.bind(&"remove")))
	tabs.add_child(UiKit.button("Upgrade a card", _set_mode.bind(&"upgrade")))
	content.add_child(tabs)
	_compare = UiKit.hbox(40)
	content.add_child(_compare)
	_list = UiKit.vbox(6)
	content.add_child(UiKit.scroll(_list))
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	_fill()


func on_tab(_direction: int) -> bool:
	_set_mode(&"upgrade" if _mode == &"remove" else &"remove")
	return true


func _set_mode(mode: StringName) -> void:
	_mode = mode
	_fill()


func _fill() -> void:
	UiKit.clear(_list)
	UiKit.clear(_compare)
	var d: RunDeck = app.session.run_deck
	remove_blocked_reason = ""
	if d.deck.size() <= app.rules.deck_min:
		remove_blocked_reason = "Your deck is at the minimum of %d cards, so nothing can be removed." % app.rules.deck_min
	if _mode == &"remove":
		_list.add_child(UiKit.header("Remove one card"))
		if remove_blocked_reason != "":
			var why: Label = UiKit.label(remove_blocked_reason)
			why.name = "RemoveBlocked"
			_list.add_child(why)
		var seen: Array[StringName] = []
		for c: CardData in d.deck:
			if seen.has(c.id):
				continue
			seen.append(c.id)
			var b: Button = UiKit.button("Remove %s" % c.display_name, _remove.bind(c.id))
			b.disabled = remove_blocked_reason != ""
			_list.add_child(b)
	else:
		_list.add_child(UiKit.header("Upgrade one card"))
		var seen: Array[StringName] = []
		for c: CardData in d.keepsakes + d.deck:
			if seen.has(c.id):
				continue
			seen.append(c.id)
			var row: HBoxContainer = UiKit.hbox()
			row.add_child(UiKit.label(c.display_name))
			for kind: RunDeck.Upgrade in UPGRADE_NAMES:
				var up: CardData = d.upgraded(c, kind)
				if up == null:
					continue
				row.add_child(UiKit.button(String(UPGRADE_NAMES[kind]), _preview.bind(c, kind)))
			_list.add_child(row)
	focus_first()


func _card_box(title: String, c: CardData) -> Control:
	var box: VBoxContainer = UiKit.vbox(4)
	box.custom_minimum_size.x = 420
	box.add_child(UiKit.header(title))
	box.add_child(UiKit.label(c.display_name))
	box.add_child(UiKit.label("%s · cooldown %s s · range %d · %d damage" % [CodexIndex.GROUP_NAMES[c.group], str(c.cooldown_seconds), c.range_hexes, c.base_damage()]))
	for fx: EffectData in c.effects:
		box.add_child(UiKit.dim("• " + app.codex.effect_text(fx)))
	if c.rite_status != null:
		box.add_child(UiKit.dim("• Rite for %d Bells" % c.duration_bells))
	return box


func _preview(c: CardData, kind: RunDeck.Upgrade) -> void:
	UiKit.clear(_compare)
	var up: CardData = app.session.run_deck.upgraded(c, kind)
	if up == null:
		return
	_compare.add_child(_card_box("Before", c))
	_compare.add_child(_card_box("After", up))
	var apply: Button = UiKit.button("Upgrade", _upgrade.bind(c.id, kind))
	apply.name = "ApplyUpgrade"
	_compare.add_child(apply)
	apply.grab_focus()


func _remove(card_id: StringName) -> void:
	if app.session.run_deck.remove_card(card_id):
		_leave()


func _upgrade(card_id: StringName, kind: RunDeck.Upgrade) -> void:
	if app.session.run_deck.upgrade_card(card_id, kind):
		_leave()


func _leave() -> void:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.WORKSHOP and app.session.hosting:
		run.leave_workshop()
	app.pop()


func has_unsaved_choice() -> bool:
	return true
