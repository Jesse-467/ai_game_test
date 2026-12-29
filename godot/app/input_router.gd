extends RefCounted
## 设备提示与按键分发共用最前层的判定，确认或结算期间不会把快捷键送到背后。
const MENUS := {KEY_C: "cultivation", KEY_M: "map", KEY_J: "chronicle", KEY_B: "casebook"}
const HOTKEYS := {
	KEY_ESCAPE: "options", KEY_F5: "save", KEY_TAB: "local_map", KEY_T: "quest",
	KEY_Y: "history", KEY_H: "help", KEY_P: "arena"
}

var _game
var _views: Array


func _init(campaign) -> void:
	_game = campaign
	_views = [campaign.reader, campaign.battle, campaign.dining, campaign.dialogue,
		campaign.chapter, campaign.options, campaign.chart, campaign.menus]


func _front():
	if _game.director.busy:
		return _game.director
	for view in _views:
		if view.visible:
			return view
	return _game.world


func context() -> String:
	var view = _front()
	if view == _game.director:
		return "staging"
	if view == _game.world:
		return "walk"
	if view == _game.reader:
		return "reader"
	if view == _game.options:
		return "options"
	if view == _game.chart:
		return "atlas"
	return view.control_context()


func route(event: InputEventKey) -> void:
	var view = _front()
	if view == _game.director:
		return
	if view == _game.dialogue and event.keycode == KEY_Y:
		_game.command("history")
	elif view == _game.chart and event.keycode in [KEY_ESCAPE, KEY_TAB]:
		_game.chart.hide()
	elif view == _game.menus and event.keycode == KEY_ESCAPE:
		_game.menus.dismiss()
	elif view in [_game.world, _game.menus] and MENUS.has(event.keycode) and _shortcut_enabled(event.keycode):
		_menu(MENUS[event.keycode])
	elif view != _game.world:
		view.on_key(event)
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
	if menus.kind == "chronicle" and section in ["casebook", "chronicle"]:
		var evidence: bool = menus.chronicle_tab == "casebook"
		if evidence == (section == "casebook"):
			menus.dismiss()
		else:
			menus.switch_tab("casebook" if section == "casebook" else menus.last_journal_tab)
	elif menus.kind == section:
		menus.dismiss()
	else:
		_game.command(section)
