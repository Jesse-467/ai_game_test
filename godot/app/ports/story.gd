extends "res://app/ports/session_port.gd"
## Narrative commands. No chapter needs direct knowledge of CameraRig3D,
## the save file location, combat animations or individual Godot controls.


func save_game(silent: bool = true) -> bool:
	return _session.save_game(silent)


func refresh() -> void:
	_session.refresh()


func travel(map_id: String) -> void:
	_session.chapter_travel(map_id)


func relocate(cell: Vector2i) -> void:
	_session.world.relocate(cell)


func bubble(text: String) -> void:
	_session.world.labels.say(text)


func open_menu(kind: String, shop: String = "") -> void:
	_session.menus.open(kind, shop)


func season_prompt() -> void:
	if db.MAPS[state.currentMapId].has("parentMap"):
		return
	if not state.get("endingId", "").is_empty():
		_session.review_chronicle()
		return
	_session.chapter.prompt(state, _session.story.unfinished())


func dine(id: String, callback: Callable) -> void:
	_session.dining.open(id, callback)


func intermission(era: String, title: String, body: String, done: Callable) -> void:
	_session.chapter.scroll(era, title, body, done, state.currentSeason)


func ending(ending_id: String) -> void:
	_session.end_chronicle(ending_id)


func dialogue(steps: Array, done: Callable = Callable()) -> void:
	_session.dialogue.open(steps, done)


func fight(encounter_id: String, party: Array, formations: Array, callback: Callable) -> void:
	var enter: Callable = _session.battle.start.bind(
		encounter_id, party, formations, state.skillLevels, callback)
	_session.director.transition(encounter_id, enter)
