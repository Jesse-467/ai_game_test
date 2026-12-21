extends RefCounted
## 一段非战演出只占用临时站位。权威数据依次来自台本发言人、现场可见人物、真实地标。
const CastArt = preload("res://art/chapter_cast.gd")
const Footing = preload("res://direction/footing.gd")
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Layouts = preload("res://direction/layouts.gd")
const LISTEN := "T5_TALK"
const NEIGHBOURS := {
	"t2_mother": "extra/2",
	"t5_mother": "extra/1", "t5_daughter": "extra/4"
}
const WINDOW := "t5_window"
const BEHIND_WINDOW := ["t5_li_ru", "pei_wujiu"]

var center := Vector2.ZERO
var at := {}
var art := {}
var aliases := {}
var marks := {}
var _anchors := {}
var _floor: Footing


func _init(world, profile: String, company: Array[String], styles: Dictionary) -> void:
	var hero: Vector2 = world.hero.position
	_floor = Footing.new(hero, world.navigation)
	at.player = hero
	art.player = "protagonist"
	for key in company:
		if key != "player":
			art[key] = _identity(key, styles)
	if profile in ["T5_OLD_FRIEND", "T5_REUNION", "T5_FEAST"]:
		art.cao_cao_t2 = "cao_exile"
	for speaker: String in styles:
		if speaker == "narrator":
			continue
		var role: Variant = art.find_key(_identity(speaker, styles))
		if role != null:
			aliases[speaker] = role
	for point in world.actions.points:
		if point.get("isProp", false) or point.get("node_item", false):
			continue
		if hero.distance_squared_to(point.pos) > Footing.RADIUS * Footing.RADIUS:
			continue
		var key: Variant = art.find_key(CastArt.identity(point))
		if key != null:
			_anchors[key] = point.pos
			aliases[point.id] = key
	if profile in ["T7_LAST_WORDS", "T7_RESCUE_MASTER", "T7_EMBRACE"] and "gu_chenzhou" in company:
		var chained := Grid.middle(world.district.point("t7_master"))
		at.gu_chenzhou = chained
		_floor.reserve(chained)
		if hero.distance_squared_to(chained) < (Grid.TILE * 0.97) ** 2:
			at.player = _floor.take(chained + Vector2(1.07, 0.54) * Grid.TILE)
	match profile:
		"T7_DAWN":
			marks.standard = _floor.take(hero + Vector2(1.66, 0.28) * Grid.TILE)
			_conversation(company)
		Layouts.Road.CHARIOT: _street(world)
		Layouts.Road.LANYARD: _east_bank(world.district)
		Layouts.BANQUET: _supper(world.district, company)
		LISTEN: _listen(world.district)
		_: _conversation(company)


static func _identity(key: String, styles: Dictionary) -> String:
	if NEIGHBOURS.has(key):
		return NEIGHBOURS[key]
	return CastArt.identity({"id": key, "skin": styles.get(key, "")})


func _conversation(company: Array[String]) -> void:
	var hero: Vector2 = at.player
	if company.size() < 2:
		center = hero
		return
	var lead := company[1]
	var preference: Vector2 = _anchors.get(lead, hero + Vector2.RIGHT * Grid.TILE * 2.18)
	if not at.has(lead):
		at[lead] = _floor.take(preference)
	center = hero.lerp(at[lead], 0.5)
	var along := hero.direction_to(at[lead])
	var span := along.rotated(PI * 0.5)
	if span.y > 0.0:
		span *= -1.0
	for i in range(2, company.size()):
		var id := company[i]
		if at.has(id):
			continue
		if id == "t5_daughter" or id == "t5_mother":
			# 被救的母女靠在林昭身后，落点与高顺相反。
			var depth := 1.22 if id == "t5_daughter" else 2.45
			at[id] = _floor.take(hero + (span * 0.42 - along * depth) * Grid.TILE)
			continue
		var flank := 1.0 if i % 2 == 0 else -1.0
		var row := ceilf((i - 1) / 2.0)
		var mark := center + (span * row * 1.42 + along * flank * (1.85 + row * 0.25)) * Grid.TILE
		at[id] = _floor.take(_anchors.get(id, mark))


## 临时人物让出北侧车道。无论玩家从哪边靠近，车马都停在同一处路面。
func _street(world) -> void:
	var street := Grid.middle(world.district.point("t4_cai_yong"))
	var axis := Vector2.RIGHT * Grid.TILE
	var north := Vector2.UP * Grid.TILE
	center = street
	at.player = street - axis * 1.2
	at.t4_cai_yong = street + axis * 0.92 - north * 0.34
	at.t4_cai_girl = street + axis * 1.97 - north * 0.73
	marks.avenue = street + north * 1.94
	marks.carriage = street + north * 3.4
	marks.intercept = street + north * 0.54
	marks.shelter = at.t4_cai_yong + axis * 1.06
	marks.eaves = at.t4_cai_girl + axis * 1.22
	for key in ["player", "t4_cai_yong", "t4_cai_girl"]:
		var target: String = {"player":"intercept", "t4_cai_yong":"shelter", "t4_cai_girl":"eaves"}[key]
		if not world.navigation.can_stand(at[key]):
			at[key] = _floor.take(at[key])
		if not world.navigation.clear_segment(at[key], marks[target]):
			marks[target] = at[key]


func _supper(district: District, company: Array[String]) -> void:
	var table := Rect2()
	for item in district.landmarks:
		if item.kind == "feast":
			table = Grid.bounds(item.area)
			break
	if not table.has_area():
		_conversation(company)
		return
	center = table.get_center()
	var room := Rect2()
	for hall in district.rooms:
		if hall.encloses(table):
			room = hall
			break
	var pairs := maxi(1, ceili((company.size() - 1) * 0.5))
	for i in range(1, company.size()):
		var bank := -1.0 if i % 2 == 1 else 1.0
		var column := (i - 1) >> 1
		var side := (column + (0.39 if bank < 0 else 0.61)) / pairs
		var chair := Vector2(table.position.x + table.size.x * side,
			center.y + bank * (table.size.y * 0.5 + 0.81 * Grid.TILE))
		at[company[i]] = _floor.take(chair, room)


func _listen(district: District) -> void:
	var window := Grid.middle(district.point(WINDOW))
	var side := 1.0 if _floor.player.x < window.x else -1.0
	at.xiao_qi = _floor.take(_floor.player + Vector2.RIGHT * side * Grid.TILE * 1.38)
	# 两道影子由立面窗纸材质表现。这里只保留视线目标，不在院中再造真人。
	for i in BEHIND_WINDOW.size():
		at[BEHIND_WINDOW[i]] = window + Vector2(i - 0.5, -0.5) * Grid.TILE
	center = window.lerp(_floor.player, 0.38)


func _east_bank(district: District) -> void:
	var approach := Grid.middle(district.point("t5_fuse"))
	var opening := Grid.bounds(district.grounds.breakaway)
	var margin := opening.end.x - 1.5 * Grid.TILE
	marks.fuse = approach
	marks.breach = Vector2(margin, opening.get_center().y)
	var choice := Vector2.DOWN if _floor.player.y <= approach.y else Vector2.UP
	at.mo_heng = _floor.take(approach + choice * Grid.TILE * 0.84)
	center = _floor.player.lerp(approach, 0.54)
