extends RefCounted
## Capabilities shared by a campaign's features. A port never owns a second
## copy of the party, nor does it depend on the active view hierarchy.
const Rules = preload("res://core/rules.gd")

var state: Dictionary
var db: Dictionary
var _rules: Rules
var _session


func _init(session) -> void:
	_session = session
	_rules = session.services.rules
	state = session.state
	db = _rules.db


func member(id: String) -> Dictionary:
	for actor in state.party:
		if actor.id == id:
			return actor
	return {}


func stats(ch: Dictionary) -> Dictionary:
	return _rules.stats(ch)


func sound(key: String) -> void:
	_session.services.audio.play(key)


func using_gamepad() -> bool:
	return _session.services.using_gamepad


func toast(message: String) -> void:
	_session.services.notices.send(message)
