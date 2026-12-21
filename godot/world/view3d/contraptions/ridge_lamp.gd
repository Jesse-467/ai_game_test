@tool
extends "res://world/view3d/contraptions/ridge_piece.gd"
## 西坡青铜灯。双耳间的铜芯抽落，火花仅在拆芯那一瞬离开灯盏。
const CUP := 1.436
var _wire: Node3D
var _flame: Node3D
var _glow: OmniLight3D
var _sparks: Array[Node3D] = []


func build_fixture() -> void:
	peak_height = 2.24
	duration = 0.849
	kit.drum(frame, Vector3.UP * (TOP + 0.074), 0.527, 0.149, "bronze")
	kit.drum(frame, Vector3.UP * 0.825, 0.199, 1.049, "bronze")
	kit.bead(frame, Vector3.UP * 0.44, Vector3(0.403, 0.36, 0.403), "bronze")
	for level: float in [0.361, 0.517, 0.609, 1.113, 1.247]:
		kit.band(frame, Vector3.UP * level, 0.395 if level < 0.55 else 0.311, 0.043, "patina")
	for side: float in [-1.0, 1.0]:
		var arm := Vector3(side * 0.377, CUP + 0.086, 0)
		kit.strip(frame, Vector3(0, 1.113, 0), arm, 0.071, "bronze", true)
		kit.strip(frame, arm, Vector3(side * 0.205, CUP + 0.096, 0.073), 0.043, "bronze", true)
		kit.band(frame, arm, 0.193, 0.038, "bronze", Vector3.RIGHT * PI * 0.5)
		kit.bead(frame, arm + Vector3.UP * 0.112, Vector3(0.077, 0.119, 0.077), "patina")
	kit.bead(frame, Vector3.UP * 1.329, Vector3(0.705, 0.224, 0.705), "bronze")
	kit.band(frame, Vector3.UP * 1.383, 0.746, 0.077, "bronze")
	kit.drum(frame, Vector3.UP * 1.42, 0.564, 0.029, "cinder")
	_wire = pivot(frame)
	kit.strip(_wire, Vector3(-0.212, 0.096, 0), Vector3.ZERO, 0.039, "bronze", true)
	kit.strip(_wire, Vector3(0.212, 0.096, 0), Vector3.ZERO, 0.039, "bronze", true)
	kit.bead(_wire, Vector3.ZERO, Vector3(0.097, 0.119, 0.097), "patina")
	_ignite()


func _ignite() -> void:
	_flame = pivot(mechanism, Vector3.UP * CUP)
	kit.drum(_flame, Vector3.UP * 0.016, 0.495, 0.033, "fire_core")
	kit.bead(_flame, Vector3.UP * 0.201, Vector3(0.298, 0.416, 0.249), "fire_core")
	kit.bead(_flame, Vector3(0, 0.178, 0.069), Vector3(0.169, 0.352, 0.187), "gleam")
	kit.strip(_flame, Vector3(0, 0.244, 0), Vector3(-0.105, 0.52, 0), 0.088, "fire_core")
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, CUP + 0.211, 0.097)
	_glow.light_color = Color("ffbd62")
	_glow.omni_range = 2.764
	_glow.shadow_enabled = false
	mechanism.add_child(_glow)
	for i in 7:
		var spark := pivot(mechanism)
		kit.box(spark, Vector3.ZERO, Vector3(0.029, 0.077, 0.029), "gleam")
		_sparks.append(spark)


func pose(progress: float, time: float) -> void:
	var fall := smoothstep(0.044, 0.813, progress)
	_wire.position = Vector3(0, CUP, 0.073).lerp(Vector3(0.148, TOP + 0.047, 0.274), fall)
	_wire.position.z += sin(PI * fall) * 0.196
	_wire.rotation = Vector3(1.063, -0.935, 0.112) * fall
	var power := (1.0 - smoothstep(0.118, 0.397, progress)) if watch_active() else 0.0
	_flame.visible = power > 0.01
	_glow.visible = _flame.visible
	if _flame.visible:
		var flicker := sin(time * 8.117) * 0.074 + sin(time * 13.55) * 0.123
		_flame.rotation.z = 0.107 + flicker * 0.584
		_flame.scale = Vector3(1, 0.956 + flicker, 1) * power
		_glow.light_energy = power * (1.394 + flicker + sin(PI * smoothstep(0.0, 0.23, progress)) * 0.76)
	for i in _sparks.size():
		var t := smoothstep(0.073 + i * 0.015, 0.53 + i * 0.039, progress)
		var spark := _sparks[i]
		spark.visible = stage == Stage.PLAYING and t > 0 and t < 1
		if spark.visible:
			var angle := i * 2.399
			spark.position = Vector3(0.493 * cos(angle) * t, CUP + 0.106 + t * (1.55 - 1.91 * t),
				0.365 * sin(angle) * t)
			spark.rotation.z = -cos(angle) * (0.71 + t)
