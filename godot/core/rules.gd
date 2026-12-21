extends RefCounted
## Immutable content and read-only projections shared by all game modes.

const Seasons = preload("res://core/seasons.gd")
const Store = preload("res://core/json_store.gd")
const Regions = preload("res://core/region_catalog.gd")
const Grid = preload("res://world/grid.gd")
const Attributes = preload("res://core/attributes.gd")
const Skills = preload("res://core/skill_math.gd")
const CATALOGS := [
	"heroes", "skills", "training", "equipment", "formations", "encounters",
	"chronicle", "battle_tuning", "items"
]
const STARTING_SKILLS := ["basic_sword", "basic_needle", "pierce_cloud", "qingxin_heal"]
const VERSION := 3

var db: Dictionary
var _attributes: Attributes


func _init(catalog: Dictionary = {}) -> void:
	db = catalog
	if db.is_empty():
		for kind in CATALOGS:
			db.merge(Store.read("res://data/%s.json" % kind))
		db.MAPS = Regions.load_maps()
	Seasons.configure(db.TIMELINE)
	_attributes = Attributes.new(db)


func fresh_state() -> Dictionary:
	var spawn: Dictionary = db.MAPS.zhuojun_inn.spawn
	var start := Grid.at(spawn.x, spawn.y)
	var levels := {}
	for key in STARTING_SKILLS:
		levels[key] = 1
	return {
		"version": VERSION, "currentSeason": "T0", "currentMapId": "zhuojun_inn",
		"t0Stage": 0, "t1Stage": 0, "exp": 30, "silver": 40,
		"party": [db.CHARACTER_TEMPLATES.protagonist.duplicate(true), db.CHARACTER_TEMPLATES.su_qingyi.duplicate(true)],
		"unlockedSkills": STARTING_SKILLS.duplicate(), "skillLevels": levels,
		"unlockedNeigong": ["daoyin_basic"], "unlockedFormations": ["liangyi", "fengshi"],
		"inventory": [], "worldFlags": {}, "openedChests": {},
		"items": {}, "foodEffects": {}, "preparations": {}, "exploration": {},
		"playerPos": {"x": start.x, "y": start.y, "walkFrame": 0, "animTimer": 0.0}
	}


func stats(ch: Dictionary) -> Dictionary:
	return _attributes.project(ch)


func power(skill: Dictionary, level: int = 1) -> Array:
	return Skills.power(skill, level)


func preview(skill: Dictionary, unit_stats: Dictionary, level: int = 1) -> String:
	return Skills.preview(skill, unit_stats, level, db.BATTLE_TUNING)
