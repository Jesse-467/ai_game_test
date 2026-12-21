@tool
extends Node3D
## 前列驾马、黄门车夫与双缰。图集只换帧，不旋转或扭曲马身。
const Art = preload("res://art/art_library.gd")
const Motion = preload("res://art/animation_library.gd")
const Cast = preload("res://art/chapter_cast.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Grid = preload("res://world/grid.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Approach = preload("res://world/view3d/procession/approach.gd")
const DRIVER_HEIGHT := 1.551
const DRIVER := "yellow_gate_clerk"
const SPECIES := ["horse", "white_horse"]
const HORSE_HEIGHT := [2.036, 1.98]
const REIN_SEGMENTS := 5

var _steeds: Array[Sprite3D] = []
var _shadows: Array[Node3D] = []
var _bridles: Array[Node3D] = []
var _driver: Sprite3D
var _frames: Array[Texture2D] = []
var _soles := PackedFloat32Array()
var _driver_frames: Array[Texture2D] = []


func build(kit: Workshop, art: Art) -> void:
	for species: String in SPECIES:
		for frame in 4:
			_frames.append(art.motion.animal(species, frame, Grid.Facing.SOUTH))
			_soles.append(Motion.animal_contact(species, frame, Grid.Facing.SOUTH))
		_steeds.append(_upright())
		var shadow := Node3D.new()
		add_child(shadow)
		kit.film(shadow, Vector3.UP * 0.016, Vector2(1.11, 0.621), "shadow_disc")
		_shadows.append(shadow)
		for k in REIN_SEGMENTS:
			var section := Node3D.new()
			add_child(section)
			kit.strip(section, Vector3.ZERO, Vector3.UP, 0.018, "wood_dark", true)
			_bridles.append(section)
	_driver = _upright()
	_driver_frames.append(art.sprite({"id": DRIVER}))
	_driver_frames.append(art.sprite({"id": DRIVER}, true))


func _upright() -> Sprite3D:
	var face := Sprite3D.new()
	face.centered = false
	face.rotation = Vector3.ZERO
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	face.shaded = true
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(face)
	return face


func update_team(land: District, path: Approach, platform: Vector3) -> void:
	var drive := path.phase == Approach.Phase.APPROACH
	var calling := path.elapsed < (0.672 if drive else 0.198)
	var clothes := _driver_frames[int(calling)]
	_driver.position = platform
	_pose(_driver, clothes, DRIVER_HEIGHT, Cast.pivot(DRIVER, clothes, calling))
	var front := path.origin + Vector3.BACK * path.travel
	for i in _steeds.size():
		var side := -1.0 if i == 0 else 1.0
		var step := _step(i, path)
		var horse := _steeds[i]
		var stride := sin(path.travel * 4.266 + i * 1.371)
		var moving := minf(1.0, path.velocity * 0.325)
		var at := front + Vector3(side * 0.524, 0, side * 0.035 + stride * moving * 0.029)
		at.y = Space.ground_y(land, Space.to_2d(at))
		horse.position = at
		_shadows[i].position = at
		var index := i * 4 + step
		_pose(horse, _frames[index], HORSE_HEIGHT[i], Vector2(0.5, _soles[index]))
		var hand := platform + Vector3(side * 0.181, 0.529, 0.02)
		var height := 0.226 if step == 2 else (1.092 if i == 0 else 1.059)
		var bit := at + Vector3(-0.113 * side, height, -0.014)
		_rein(i, hand, bit, path.pull)


func _pose(actor: Sprite3D, texture: Texture2D, height: float, anchor: Vector2) -> void:
	if actor.texture == texture:
		return
	actor.texture = texture
	var size := texture.get_size()
	actor.pixel_size = height / maxf(1.0, size.y)
	actor.offset = Vector2(-size.x * anchor.x, -(1.0 - anchor.y) * size.y)


func _step(index: int, path: Approach) -> int:
	if path.phase == Approach.Phase.HALT:
		var t := path.elapsed - 0.041 * index
		if t >= 0.282 and t < 0.442:
			return 1 if index == 0 else 3
		if t >= 0.442 and t < 0.589:
			return 2
	if path.velocity > 0.426:
		var step := posmod(floori(path.travel * 2.727) + 2 * index, 4)
		return Motion.SIDESTEPS[step]
	# 等候选择时只偶尔刨蹄。压低马首留给真正勒缰的一拍。
	if path.elapsed > 2.02 and fposmod(path.elapsed + 1.933 * index, 4.677) < 0.246:
		return 1 if index == 0 else 3
	return 0


func _rein(index: int, hand: Vector3, bit: Vector3, pull: float) -> void:
	var start := hand
	for i in REIN_SEGMENTS:
		var section := _bridles[index * REIN_SEGMENTS + i]
		var t := float(i + 1) / REIN_SEGMENTS
		var end := hand.lerp(bit, t) - Vector3.UP * (0.19 * (1.0 - pull) * sin(PI * t))
		var direction := end - start
		var facing := Basis(Quaternion(Vector3.UP, direction.normalized()))
		section.transform = Transform3D(facing.scaled_local(Vector3(1.0, direction.length(), 1.0)), start)
		start = end


func caller_head() -> Vector3:
	return _driver.global_position + Vector3.UP * DRIVER_HEIGHT
