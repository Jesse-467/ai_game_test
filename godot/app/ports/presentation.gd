extends "res://app/ports/session_port.gd"
## Shared resources for the combat and character views.
const Ink = preload("res://ui/ink.gd")
const Library = preload("res://art/art_library.gd")
var heading_font: Font = Ink.heading()
var _art: Library:
	get: return _session.services.art


func portrait(ch: Dictionary) -> Texture2D:
	return _art.portrait(ch)


func sprite(ch: Dictionary) -> Texture2D:
	return _art.sprite(ch)


func gesture(ch: Dictionary) -> Texture2D:
	return _art.sprite(ch, true)


func pose(ch: Dictionary, index: int) -> Texture2D:
	return _art.pose(Library.Cast.identity(ch), index)


func skill_pose(actor: Dictionary, skill_id: String, phase: int) -> Texture2D:
	return _art.skill_pose(actor, skill_id, phase)


func battle_key(encounter_id: String, recon_count := -1) -> String:
	return Library.battle_key(encounter_id, recon_count, state.currentSeason)


func battle_backdrop(encounter_id: String, recon_count := -1) -> Texture2D:
	return _art.battle_backdrop(encounter_id, recon_count, state.currentSeason)


func evidence_icon(id: String, fallback: String) -> Texture2D:
	return _art.evidence_icon(id, fallback)


func icon_for(id: String) -> Texture2D:
	return _art.icon_for(id)


func backdrop(key: String) -> Texture2D:
	return _art.backdrop(key)


func preview(skill: Dictionary, sheet: Dictionary, level: int = 1) -> String:
	return _rules.preview(skill, sheet, level)


func power(skill: Dictionary, level: int = 1) -> Array:
	return _rules.power(skill, level)
