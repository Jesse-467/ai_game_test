@tool
extends RefCounted
## Interactive item silhouettes. Most props are diegetic sprites. A small
## floating spark distinguishes a clue from ordinary street dressing.
const Relics = preload("res://art/story_relics.gd")
const Waiting = preload("res://art/witness_pose.gd")
const Cast = preload("res://art/chapter_cast.gd")
const Library = preload("res://art/art_library.gd")
const PROPS := {
	"t0_hot_tea": ["traces", 0, 34], "t1_millet": ["traces", 1, 40],
	"t1_water_vat": ["traces", 2, 57], "t0_bridle": ["traces", 8, 40],
	"t0_black_arrow": ["traces", 11, 48], "t1_arrow": ["traces", 13, 45],
	"t0_blood_scroll": ["traces", 14, 40],
	"t1_spear_page": ["findings", 5, 63],
	"t1_cart": ["findings", 0, 126], "t1_seed_thief": ["herd", 12, 79],
	"t1_pot": ["traces", 3, 53], "t1_stove": ["findings", 11, 62], "t1_hearth": ["props", 12, 36],
	"t1_campfire": ["traces", 3, 68], "t1_lamp": ["traces", 4, 70],
	"t1_incense": ["traces", 5, 63], "t1_banner": ["traces", 6, 98],
	"t1_smoke": ["market", 13, 44], "t1_perilla": ["findings", 4, 54],
	"t1_shadow": ["market", 14, 62], "t1_hidden_bag": ["traces", 7, 36],
	"t1_footprint": ["findings", 1, 41], "t1_fire_pot": ["traces", 12, 39],
	"t1_rag": ["traces", 15, 36], "t1_thread": ["findings", 2, 85],
	"t1_wheat": ["findings", 3, 41], "t1_atie": ["findings", 15, 87],
	"t1_wrench": ["findings", 6, 40], "t1_body": ["findings", 10, 55],
	"t1_quiver": ["findings", 8, 41], "t1_wax_note": ["findings", 7, 95],
	"t1_reserve": ["findings", 9, 45],
	"t0_ash": ["traces", 10, 37], "t0_hoof": ["traces", 9, 41]
}


## 仅地面痕迹使用横向地表尺寸。人物和动物始终直立。
const TRACE_SIZE := {
	"t0_hoof": Vector2(1.10, 1.33), "t0_ash": Vector2(0.86, 0.98),
	"t0_bridle": Vector2(1.00, 0.86), "t0_black_arrow": Vector2(1.05, 0.95),
	"t1_footprint": Vector2(1.07, 1.31), "t1_wheat": Vector2(0.98, 1.02),
	"t1_rag": Vector2(0.89, 0.84), "t2_paw": Vector2(1.32, 1.39),
	"t2_fur": Vector2(0.89, 0.91), "t2_scrap": Vector2(0.61, 0.69),
	"t4_blood_cloud": Vector2(0.83, 0.91), "t4_charm": Vector2(0.64, 0.85),
	"t6_hidden_chain": Vector2(1.03, 1.28), "t7_guest_exit": Vector2(0.95, 1.21)
}

const CONTACT := {
	"t1_cart": 0.91, "t1_wheat": 0.84, "t1_perilla": 0.90, "t1_spear_page": 0.90,
	"t1_wrench": 0.86, "t1_wax_note": 0.92, "t1_quiver": 0.89, "t1_reserve": 0.88,
	"t1_atie": 0.92, "t1_stove": 0.93, "t1_thread": 0.93,
	"t0_hot_tea": 0.87, "t1_millet": 0.93, "t1_shadow": 0.91,
	"t1_footprint": 0.92, "t0_hoof": 0.79, "t0_ash": 0.74,
	"t0_blood_scroll": 0.79, "t1_lamp": 0.91, "t1_hidden_bag": 0.89
}


## 角色高度以米计，舞台、头顶信息与指针命中共用同一份轮廓。
static func prop_key(actor: Dictionary) -> String:
	if PROPS.has(actor.id):
		return actor.id
	return actor.get("skin", actor.id)


static func human(actor: Dictionary) -> bool:
	if actor.has("resident") or actor.id in Library.Escorts.NEIGHBOURS or actor.id == "t5_cao":
		return true
	if actor.get("isProp", false) or PROPS.has(actor.id) or Relics.SITES.has(actor.id):
		return false
	var key := Cast.identity(actor)
	return key in Library.FACES or key in Library.LOCALS or key in Cast.BEASTS or not Cast.slot(key).is_empty()


static func height(actor: Dictionary) -> float:
	if actor.id in Waiting.ROW:
		return Waiting.METRES
	if TRACE_SIZE.has(actor.id):
		return 0.12
	if actor.has("resident"):
		return 1.28 if actor.resident in [3, 4, 14] else 1.50
	match actor.id:
		"t6_family": return 1.61
		"t6_elder": return 1.49
		"t6_little_girl": return 1.12
	if Relics.SITES.has(actor.id):
		return Relics.SITES[actor.id][1]
	var identity := Cast.identity(actor)
	if identity in Cast.Riders.START:
		return Cast.Riders.METRES
	if identity in Cast.Troops.MOUNTED:
		return 2.40
	if actor.id == "t2_tiger":
		return 2.12
	if human(actor):
		return 1.91 if actor.get("isBoss", false) else 1.63
	if actor.get("node_item", false):
		return 0.60
	if actor.get("isSign", false):
		return 1.84
	var skin := prop_key(actor)
	var size_px: float = PROPS[skin][2] if PROPS.has(skin) else 30.0
	return clampf(size_px * 1.12 / 42.0, 0.72, 2.2)


static func illustration(actor: Dictionary, art: Library) -> Dictionary:
	var id: String = actor.id
	if Relics.SITES.has(id):
		var key: String = Relics.SITES[id][0]
		return {"texture": art.relic(key), "item": true, "size": Relics.SITES[id][1] * 40, "contact": art.relic_base(key)}
	if actor.get("node_item", false):
		return {"texture": null, "size": 55, "item": true}
	if id == "chest_waterwheel":
		return {"texture": null, "size": 30, "item": true}
	if actor.get("isSign", false):
		return {"texture": art.sheets.tile("findings", 13), "size": 69, "item": true}
	var skin := prop_key(actor)
	if PROPS.has(skin):
		var prop: Array = PROPS[skin]
		return {"texture": art.sheets.tile(prop[0], prop[1]), "size": prop[2], "item": true}
	if human(actor):
		return {"texture": art.sprite(actor), "size": 60 if actor.get("isBoss", false) else 51, "item": false}
	if actor.has("icon_id"):
		return {"texture": art.icon_for(actor.icon_id), "size": 28, "item": true}
	return {"texture": art.sheets.tile("props", 0), "size": 30, "item": true}


static func spark(canvas: CanvasItem, at: Vector2, time: float) -> void:
	var factor := sin(time * 4.0 + at.x) * 0.4 + 0.6
	var tint := Color(1.0, 0.95, 0.55, factor)
	canvas.draw_rect(Rect2(at - Vector2(1, 7), Vector2(2, 14)), tint)
	canvas.draw_rect(Rect2(at - Vector2(5, 1), Vector2(10, 2)), tint)
	canvas.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color("fff5c8"))
