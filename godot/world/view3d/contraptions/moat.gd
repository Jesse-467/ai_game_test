@tool
extends "res://world/view3d/contraptions/piece.gd"
## 宛城城壕。铜管错开后露出暗口，城头箭垛的短暂明火只在本次动作中出现。
var _pipe: Array[Node3D] = []
var _clasp: Node3D
var _stack: Node3D
var _shafts: Node3D
var _ash: Node3D
var _flames: Array[Node3D] = []
var _embers: Array[Node3D] = []


func model() -> Vector2:
	if site == "t3_oil_pipe":
		peak_height = 0.92
		_conduit()
		return Vector2(2, 1)
	peak_height = 1.91
	_quivers()
	return Vector2(2, 2)


func _conduit() -> void:
	duration = 0.744
	kit.box(frame, Vector3.UP * 0.068, Vector3(1.95, 0.136, 0.902), "stone_wall")
	for half: float in [-1, 1]:
		var x := half * 0.802
		kit.box(frame, Vector3(x, 0.253, 0), Vector3(0.238, 0.326, 0.582), "wood_dark")
		kit.box(frame, Vector3(x, 0.409, 0), Vector3(0.265, 0.152, 0.529), "iron")
		var pipe := pivot(frame, Vector3(x, 0.573, 0))
		var laid := Vector3(0, 0, PI * 0.5)
		kit.drum(pipe, Vector3(-0.324 * half, 0, 0), 0.29, 0.912, "bronze", laid)
		for edge: float in [0.06, 0.633]:
			kit.band(pipe, Vector3(-edge * half, 0, 0), 0.351, 0.077, "patina", laid)
		kit.drum(pipe, Vector3(-0.782 * half, 0, 0), 0.219, 0.014, "dark_ink", laid)
		_pipe.append(pipe)
	_clasp = pivot(mechanism, Vector3(0, 0.573, 0))
	kit.drum(_clasp, Vector3.ZERO, 0.381, 0.241, "patina", Vector3(0, 0, PI * 0.5))
	kit.drum(_clasp, Vector3.UP * 0.18, 0.107, 0.154, "iron")
	kit.band(_clasp, Vector3.UP * 0.248, 0.254, 0.045, "bronze")


func _quivers() -> void:
	duration = 2.456
	kit.box(frame, Vector3.UP * 0.081, Vector3(1.795, 0.162, 1.522), "wood_dark")
	kit.box(frame, Vector3.UP * 0.162, Vector3(1.681, 0.066, 1.413), "wood_warm")
	_stack = pivot(frame, Vector3.UP * 0.192)
	_shafts = pivot(_stack)
	_ash = pivot(mechanism, Vector3.UP * 0.211)
	for z: float in [-0.562, 0.562]:
		kit.box(_stack, Vector3(0, 0.19, z), Vector3(1.616, 0.32, 0.127), "wood_warm")
		kit.box(_stack, Vector3(0, 0.372, z), Vector3(1.703, 0.068, 0.141), "bronze")
		kit.box(_ash, Vector3(0, 0.077, z), Vector3(1.611, 0.178, 0.167), "cinder")
	for i in 5:
		var x := (i - 2) * 0.31
		var slope := (i - 2) * 0.062
		var sheaf := pivot(_shafts, Vector3(x, 0, sin(i * 2.389) * 0.219), Vector3(0, 0, slope))
		kit.drum(sheaf, Vector3.UP * 0.309, 0.297, 0.614, "wood_dark")
		kit.band(sheaf, Vector3.UP * 0.539, 0.351, 0.059, "grain")
		for shaft in 5:
			var p := Vector3(cos(shaft * 2.4) * 0.097, 0.524, sin(shaft * 2.4) * 0.089)
			var end := p + Vector3(sin(shaft) * 0.056, 0.441 + shaft * 0.062, -0.019)
			kit.strip(sheaf, p, end, 0.035, "wood_warm")
			kit.box(sheaf, end, Vector3(0.078, 0.171, 0.049), "linen" if shaft % 3 else "vermillion",
				Vector3(0, 0, -0.233))
		kit.bead(_ash, Vector3(x, 0.076, cos(i * 3.452) * 0.084),
			Vector3(0.483, 0.294 + (i % 3) * 0.035, 0.798), "cinder" if i % 2 else "dark_ink")
		kit.strip(_ash, Vector3(x - 0.117, 0.151, -0.505), Vector3(x + 0.138, 0.315, 0.274),
			0.061, "iron")
	for i in 8:
		var seed := Vector3(cos(i * 2.419) * 0.639, 0.24, sin(i * 2.419) * 0.447)
		var flame := pivot(mechanism, seed)
		kit.box(flame, Vector3.UP * 0.416, Vector3(0.313, 0.889, 0.29),
			"ember", Vector3(0, 0.25 * i, -0.113))
		kit.box(flame, Vector3(-0.041, 0.535, 0.095), Vector3(0.198, 1.032, 0.18),
			"fire_core", Vector3(0, 0.387 * i, 0.182))
		kit.box(flame, Vector3(0.04, 0.196, 0.166), Vector3(0.135, 0.394, 0.083), "gleam")
		_flames.append(flame)
		var mote := pivot(mechanism)
		kit.box(mote, Vector3.ZERO, Vector3(0.042, 0.094, 0.039), "fire_core", Vector3(0, 0, 0.437))
		_embers.append(mote)


func pose(progress: float, time: float) -> void:
	if _clasp:
		_break_pipe(progress)
		return
	var fall := smoothstep(0.23, 0.75, progress)
	_shafts.visible = stage != Stage.SEALED
	_stack.visible = fall < 0.974
	_stack.scale.y = maxf(0.03, 1.0 - fall)
	_ash.visible = progress >= 0.385
	for i in _flames.size():
		var flame := _flames[i]
		var mote := _embers[i]
		var start := 0.129 * (0.5 + 0.5 * sin(i * 8.278))
		var rise := smoothstep(start, start + 0.204, progress)
		var fade := 1.0 - smoothstep(0.54 + start, 0.857 + start, progress)
		var brightness := rise * fade
		flame.visible = brightness > 0.018
		mote.visible = brightness > 0.079
		if not flame.visible:
			continue
		var dancing := 1.174 + 0.224 * sin(11.639 * time + i) + 0.092 * sin(17.321 * time + i * 3.0)
		flame.scale.y = brightness * dancing
		flame.scale.x = 0.77 + brightness * 0.23
		var age := fposmod(1.391 * time + i * 0.226, 1.0)
		mote.position = flame.position + Vector3(0.088 * sin(age * 4.41 + i),
			brightness * 0.633 + 0.917 * age, -0.034)
		mote.scale = Vector3.ONE * maxf(0.03, sin(age * PI) * brightness)


func _break_pipe(progress: float) -> void:
	var fall := smoothstep(0.06, 0.672, progress)
	var recoil := sin(PI * smoothstep(0.64, 1.0, progress))
	_clasp.position.y = 0.573 - fall * 0.239 + 0.024 * recoil
	_clasp.position.z = 0.254 * fall
	_clasp.rotation.x = 0.247 * fall
	_clasp.rotation.z = -0.157 * fall
	for i in _pipe.size():
		var end := _pipe[i]
		var bend := smoothstep(i * 0.069, 0.931, progress)
		end.rotation.z = (-0.259 if i == 0 else 0.243) * (bend - 0.086 * recoil)
		end.rotation.y = bend * 0.254
		end.position.y = 0.573 + i * 0.035 * bend
