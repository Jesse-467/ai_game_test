extends RefCounted
## 街巷与后院共用的脚点绘制器。身体可以抬起，接地影始终留在原位。
const Iso = preload("res://world/iso.gd")
const Objects = preload("res://world/view/objects.gd")
const Scenery = preload("res://world/view/scenery.gd")
const Library = preload("res://art/art_library.gd")
const Motion = preload("res://art/animation_library.gd")
const Traveler = preload("res://world/traveler.gd")

var _art: Library
var _hero: Traveler
var pictures := {}
var time := 0.0


func _init(art: Library, hero: Traveler) -> void:
	_art = art
	_hero = hero


func sync(points: Array[Dictionary]) -> void:
	pictures.clear()
	for actor in points:
		var style := Objects.illustration(actor, _art)
		style.position = actor.pos
		style.phase = float(actor.id.hash() % 1477) / 113.0
		pictures[actor.id] = style


func draw(canvas: Node2D, entry: Dictionary) -> void:
	var actor: Dictionary = entry.actor
	var at: Vector2 = entry.spot
	if actor.has("departure"):
		_leaving(canvas, at, actor)
	elif actor.id == "player":
		_traveler(canvas, at)
	elif actor.id == "patrol":
		_patrol(canvas, at, actor.guard)
	elif actor.has("animal"):
		_animal(canvas, at, actor.species, actor.frame, actor.height, actor.left, actor.bob)
	elif actor.has("resident"):
		_resident(canvas, at, actor)
	else:
		_site(canvas, at, actor)


func _traveler(canvas: Node2D, at: Vector2) -> void:
	var tall := Iso.ACTOR_HEIGHT
	canvas.draw_set_transform(at, 0, Vector2(1, 0.47))
	canvas.draw_arc(Vector2.ZERO, 24, 0, TAU, 28, Color("aaffefbe"), 2.4)
	canvas.draw_set_transform(Vector2.ZERO)
	var pose := _art.motion.hero(_hero.facing, _hero.frame)
	var pivot: Vector2 = Motion.PIVOTS[_hero.facing]
	Scenery.shadow(canvas, at, tall * 0.65)
	canvas.draw_texture_rect(pose, Rect2(at - pivot * tall, Vector2.ONE * tall), false)
	var y := at.y - tall - 9 + roundf(sin(time * 3) * 2)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 5, y), Vector2(at.x + 5, y),
		Vector2(at.x, y + 5)]), Color("ffe58e"))


func _resident(canvas: Node2D, at: Vector2, actor: Dictionary) -> void:
	var speaks: bool = not actor.speech.is_empty()
	var gesture := Motion.gestures(time, actor.phase) or (speaks and sin(time * 4) > -0.3)
	var frame := _art.motion.villager(actor.resident, actor.facing, actor.stride, actor.walking, gesture)
	var tall := 53.0 if actor.resident in [3, 4, 14] else 63.0
	var lift := 1.0 if actor.walking and sin(actor.stride * TAU * 2.0) > 0.5 else 0.0
	_place(canvas, at, frame, tall, actor.facing == Iso.Facing.WEST, 0.955, lift)


func _patrol(canvas: Node2D, at: Vector2, guard: Dictionary) -> void:
	var heading := Iso.Facing.WEST if guard.left else Iso.Facing.EAST
	var frame := _art.motion.villager(21, heading, guard.stride, true, false)
	_place(canvas, at, frame, 65.0, guard.left, 0.96)
	var flame := at + Vector2(-23 if guard.left else 23, -63)
	canvas.draw_line(at - Vector2(0, 22), flame, Color("502d17"), 5.0)
	canvas.draw_circle(flame, 10 + sin(8 * time), Color("ff8624"))
	canvas.draw_circle(flame, 6, Color("fff4a0"))


func _animal(canvas: Node2D, at: Vector2, species: String, frame: int, height: float, left: bool, lift: float) -> void:
	var pose := _art.motion.animal(species, frame)
	_place(canvas, at, pose, height, left, Motion.animal_contact(species), lift)


func _leaving(canvas: Node2D, at: Vector2, visitor: Dictionary) -> void:
	var fade := 1.0 - smoothstep(0.25, 1.0, visitor.departure)
	var frame: int = [0, 1, 0, 3][floori(visitor.departure * 8.0) % 4]
	var picture := _art.sheets.tile("locals", Library.LOCALS[visitor.id] * 4 + frame)
	Scenery.shadow(canvas, at, 41.0, fade)
	Scenery.draw_image(canvas, picture, Rect2(at - Vector2(34, 66), Vector2.ONE * 68), true, Color(1, 1, 1, fade))


func _site(canvas: Node2D, at: Vector2, actor: Dictionary) -> void:
	var style: Dictionary = pictures.get(actor.id, {})
	if style.is_empty() or not style.texture:
		return
	if not style.item:
		var turn := at.x > Iso.project(_hero.position).x + 8.0
		var gesture := Motion.gestures(time, style.phase)
		var frame := _art.sprite(actor, true) if gesture else style.texture as Texture2D
		_place(canvas, at, frame, style.size * 1.34, turn, 0.975)
		if actor.id == "t1_cook" or (actor.id == "t1_dongming" and actor.badge == "对质"):
			Objects.spark(canvas, at + Vector2(21 if turn else -21, -14), time)
		return
	var tall: float = style.size * 1.12
	if actor.id == "t1_seed_thief":
		_animal(canvas, at, "donkey", 2 if fposmod(time, 5.37) < 1.88 else 0, tall, true, 0)
	else:
		_place(canvas, at, style.texture, tall, false, Objects.CONTACT.get(actor.id, 0.94))
	Objects.spark(canvas, at - Vector2(0, tall + 5), time)


static func _place(canvas: Node2D, at: Vector2, frame: Texture2D, height: float,
		flip: bool, contact: float, lift: float = 0.0) -> void:
	Scenery.shadow(canvas, at, height * 0.65)
	var corner := at - Vector2(height * 0.5, height * contact + lift)
	Scenery.draw_image(canvas, frame, Rect2(corner, Vector2.ONE * height), flip, Color.WHITE)
