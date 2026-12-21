@tool
extends "res://world/view3d/contraptions/ridge_piece.gd"
## 中路铜炉。烟柱随风向东偏，药末落进炉膛时从底部转白，随后整团余烟飘散。
const Plume = preload("res://world/view3d/plume.gd")
const LIP := 0.983
const VIOLET := Color("ad73eeb8")
const PALE := Color("f8f4ede0")
var _ash: Node3D
var _plumes: Array[MeshInstance3D] = []
var _powder: Array[Node3D] = []


func build_fixture() -> void:
	peak_height = 2.89
	duration = 1.467
	# 烟柱由共用材质驱动，仅在拆炉的一瞬增设动作更新。
	cycles = false
	for i in 3:
		var angle := i * TAU / 3.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		kit.strip(frame, radial * 0.307 + Vector3.UP * TOP,
			radial * 0.205 + Vector3.UP * 0.568, 0.093, "bronze", true)
		kit.bead(frame, radial * 0.293 + Vector3.UP * (TOP + 0.045), Vector3(0.17, 0.083, 0.14), "bronze")
	kit.bead(frame, Vector3.UP * 0.667, Vector3(0.791, 0.589, 0.791), "bronze")
	kit.band(frame, Vector3.UP * 0.622, 0.815, 0.035, "patina")
	kit.band(frame, Vector3.UP * 0.795, 0.756, 0.056, "patina")
	for side: float in [-1.0, 1.0]:
		var ear := Vector3(side * 0.387, 0.927, 0)
		kit.strip(frame, Vector3(side * 0.299, 0.684, 0), ear, 0.082, "bronze", true)
		kit.band(frame, ear, 0.231, 0.042, "bronze", Vector3.RIGHT * PI * 0.5)
	kit.drum(frame, Vector3.UP * 0.896, 0.517, 0.137, "bronze")
	kit.band(frame, Vector3.UP * 0.964, 0.636, 0.071, "bronze")
	kit.drum(frame, Vector3.UP * 0.969, 0.508, 0.023, "cinder")
	_ash = pivot(frame, Vector3.UP * LIP)
	kit.drum(_ash, Vector3.ZERO, 0.458, 0.017, "stone")
	for i in 5:
		var dust := pivot(mechanism)
		kit.rock(dust, Vector3.ZERO, Vector3(0.045, 0.029, 0.044), "linen")
		_powder.append(dust)
	_plumes.append(Plume.emit_at(mechanism, Vector3.UP * (LIP - 0.028), VIOLET, 1.579, 0.216))
	_plumes.append(Plume.emit_at(mechanism, Vector3(-0.142, LIP, -0.06), VIOLET, 1.137, 0.276))


func pose(progress: float, _time: float) -> void:
	var antidote := smoothstep(0.172, 0.43, progress)
	_ash.visible = antidote > 0.01
	if _ash.visible:
		_ash.scale = Vector3(antidote, 1, antidote)
	for i in _powder.size():
		var fall := smoothstep(i * 0.027, 0.203 + i * 0.03, progress)
		var dust := _powder[i]
		dust.visible = stage == Stage.PLAYING and fall > 0 and fall < 1
		if dust.visible:
			dust.position = Vector3(-0.284 + fall * 0.339 + sin(i * 2.15) * 0.132,
				LIP + 0.479 * (1.0 - fall * fall), 0.254 - fall * 0.183)
	var drift := smoothstep(0.336, 1.0, progress)
	for i in _plumes.size():
		var cloud := _plumes[i]
		cloud.visible = watch_active() and drift < 0.999
		if not cloud.visible:
			continue
		var tone := VIOLET.lerp(PALE, smoothstep(0.22 - i * 0.079, 0.48 - i * 0.083, progress))
		tone.a *= (1.0 - drift) * (1.0 if i == 0 else 0.77)
		(cloud.material_override as ShaderMaterial).set_shader_parameter("ink", tone)
		cloud.position.x = -0.142 * i + drift * 0.154
		cloud.position.y = LIP + (0.761 if i == 0 else 0.568) + drift * 0.277
