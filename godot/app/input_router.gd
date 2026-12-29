extends RefCounted
## The frontmost panel gets first refusal. Keyboard and toolbar commands
## converge here so no shortcut can bypass a pending choice or battle.
const MENUS := {KEY_C: "cultivation", KEY_M: "map", KEY_J: "chronicle", KEY_B: "casebook"}
const HOTKEYS := {
	KEY_ESCAPE: "options", KEY_F5: "save", KEY_TAB: "local_map", KEY_T: "quest",
	KEY_Y: "history", KEY_H: "help", KEY_P: "arena"
}

var _game


func _init(campaign) -> void:
	_game = campaign


func context() -> String:
	if _game.director.busy:
		return "staging"
	if _game.reader.visible:
		return "reader"
	if _game.battle.visible:
		return _game.battle.control_context()
	if _game.dining.visible:
		return _game.dining.control_context()
	if _game.dialogue.visible:
		return _game.dialogue.control_context()
	if _game.chapter.visible:
		return _game.chapter.control_context()
	if _game.options.visible:
		return "options"
	if _game.chart.visible:
		return "atlas"
	if _game.menus.visible:
		var menus = _game.menus
		if menus.blocks_shortcuts():
			return "review"
		if menus.riding:
			return "riding"
		match menus.kind:
			"cultivation": return "roster"
			"shop": return "shop"
		return "pages"
	return "walk"


func route(event: InputEventKey) -> void:
	if _game.reader.visible:
		_game.reader.on_key(event)
	elif _game.battle.visible:
		_game.battle.on_key(event)
	elif _game.dining.visible:
		_game.dining.on_key(event)
	elif _game.dialogue.visible:
		if event.keycode == KEY_Y:
			_game.command("history")
		else:
			_game.dialogue.on_key(event)
	elif _game.chapter.visible:
		_game.chapter.on_key(event)
	elif _game.options.visible:
		if event.keycode == KEY_ESCAPE:
			_game.options.hide()
		else:
			_game.options.on_key(event)
	elif _game.chart.visible:
		if event.keycode in [KEY_ESCAPE, KEY_TAB]:
			_game.chart.hide()
		else:
			_game.chart.on_key(event)
	elif MENUS.has(event.keycode) and _shortcut_enabled(event.keycode):
		_menu(MENUS[event.keycode])
	elif _game.menus.visible:
		if event.keycode == KEY_ESCAPE:
			_game.menus.dismiss()
		else:
			_game.menus.on_key(event)
	elif event.keycode in [KEY_E, KEY_SPACE]:
		_game.world.interact_nearby()
	elif event.keycode == KEY_Q:
		_game.world.cycle_nearby()
	elif event.keycode == KEY_HOME:
		_game.world.reset_zoom()
	elif HOTKEYS.has(event.keycode):
		_game.command(HOTKEYS[event.keycode])


func _shortcut_enabled(key: int) -> bool:
	if not _game.menus.visible:
		return true
	return not _game.menus.blocks_shortcuts() and (not _game.menus.riding or key == KEY_M)


func _menu(section: String) -> void:
	var menus = _game.menus
	if menus.kind == "chronicle" and section == "casebook" and menus.chronicle_tab == "casebook":
		menus.dismiss()
	elif menus.kind == section:
		menus.dismiss()
	else:
		_game.command(section)
