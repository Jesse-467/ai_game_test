extends RefCounted
## The frontmost panel gets first refusal. Keyboard and toolbar commands
## converge here so no shortcut can bypass a pending choice or battle.
const MENUS := {KEY_C: "cultivation", KEY_M: "map", KEY_J: "chronicle", KEY_B: "casebook"}
const HOTKEYS := {KEY_ESCAPE: "options", KEY_F5: "save", KEY_TAB: "local_map", KEY_T: "quest"}

var _game


func _init(campaign) -> void:
	_game = campaign


func route(event: InputEventKey) -> void:
	if _game.battle.visible:
		_game.battle.on_key(event)
	elif _game.dining.visible:
		_game.dining.on_key(event)
	elif _game.dialogue.visible:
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
	elif MENUS.has(event.keycode):
		_menu(MENUS[event.keycode])
	elif _game.menus.visible:
		if event.keycode == KEY_ESCAPE:
			_game.menus.dismiss()
		else:
			_game.menus.on_key(event)
	elif event.keycode in [KEY_E, KEY_SPACE]:
		_game.world.interact_nearby()
	elif HOTKEYS.has(event.keycode):
		_game.command(HOTKEYS[event.keycode])


func _menu(section: String) -> void:
	var menus = _game.menus
	if menus.kind == "chronicle" and section == "casebook" and menus.chronicle_tab == "casebook":
		menus.dismiss()
	elif menus.kind == section:
		menus.dismiss()
	else:
		_game.command(section)
