@tool
extends Node3D
## 广宗火警和废窑。烟从仓檐和灌木间升起。取证是否有效仍由原剧情和行动距离决定。
const Ember = preload("res://world/view3d/embers.gd")
const Plume = preload("res://world/view3d/plume.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")

var _fire: Node3D
var _traces: Node3D
var _plumes: Node3D
var _embers: Array[OmniLight3D] = []
var _kind := ""
var _burning := false
var _did_sync := false
var _heat := 0.0


func build(feature: Dictionary, stock: Stock) -> void:
	_kind = feature.kind
	var kit := Workshop.new(stock)
	_plumes = Node3D.new()
	add_child(_plumes)
	if _kind == "granary_signal":
		_storehouse(Vector2(feature.area.size), kit)
	else:
		set_meta(&"site", feature.site)
		_kiln(kit)
	kit.flush()


func sync(flags: Dictionary) -> void:
	if _kind == "kiln_draft":
		visible = flags.get("FLAG_T1_SEARCH_BROTHER", false) and not flags.get("FLAG_T1_SIBLINGS_DONE", false)
		return
	var alarm: bool = flags.get("FLAG_T1_GRANARY_FIRE", false)
	_burning = alarm and not flags.get("FLAG_T1_MOHENG_JOINED", false)
	_traces.visible = alarm
	if not _did_sync:
		_heat = 1.0 if _burning else 0.0
		_did_sync = true
	_pose(0.0)


func advance(delta: float, time: float) -> void:
	if not _fire or (not _burning and _heat <= 0.0):
		return
	_heat = move_toward(_heat, 1.0 if _burning else 0.0, delta * (2.1 if _burning else 0.63))
	_pose(time)


func _pose(time: float) -> void:
	var power := smoothstep(0.18, 1.0, _heat)
	_fire.visible = power > 0.005
	_plumes.visible = _heat > 0.01
	_fire.scale.y = maxf(0.02, power)
	_plumes.scale.y = maxf(0.02, smoothstep(0.0, 0.62, _heat))
	for i in _embers.size():
		var pulse := sin(time * 7.61 + i * 1.83) + 0.35 * sin(time * 13.7 + i)
		_embers[i].light_energy = power * (2.63 + pulse * 0.54)


func _storehouse(span: Vector2, kit: Workshop) -> void:
	_fire = Node3D.new()
	_traces = Node3D.new()
	add_child(_fire)
	add_child(_traces)
	# 只烧粮仓檐下两侧的草垫，保留正门、证人和后栅的视线。
	var front := span.y * 0.5
	_plumes.position = Vector3(0, 0.65, front + 0.41)
	_fire.position = Vector3(0, 0.05, front + 0.31)
	for side: float in [-1.0, 1.0]:
		var spot := span.x * side * 0.348
		var light := OmniLight3D.new()
		light.light_color = Color("ff6d31")
		light.omni_range = 5.5
		light.omni_attenuation = 1.26
		light.position = Vector3(spot, 1.09, 0.58)
		_fire.add_child(light)
		_embers.append(light)
		for i in 6:
			var x := spot + side * (i - 2.58) * 0.276
			var bed := Vector3(x, 0.07 + 0.032 * (i % 3), front + 0.13)
			kit.rock(_traces, bed, Vector3(0.387, 0.193, 0.291), "cinder", Vector3(0, 0.37 * i, 0))
			kit.box(_traces, bed + Vector3.UP * 0.174, Vector3(0.102, 0.6, 0.103),
				"dark_ink" if i % 2 else "wood_dark", Vector3(-0.23, 0.0, i * 0.47))
			var tall := 0.95 + 0.72 * sin(i * 2.37 + side) + (0.83 if i in [1, 3, 4] else 0.39)
			Ember.light(_fire, Vector3(x, 0.066, 0.132 * sin(i)), tall, 0.19)
		for offset: float in [-0.32, 0.28]:
			var base := Vector3(spot + offset, 0.0, 0.139 + offset * 0.3)
			Plume.emit_at(_plumes, base, Color("485d70cd"), 4.5 + side * 0.42 + offset, -0.193)


func _kiln(kit: Workshop) -> void:
	# 低伏的芦根和灰石留在地面，灶烟是辨识废窑的远景线索。
	for i in 7:
		var bottom := Vector3(0.28 * sin(i * 3.75), 0.047, 0.208 * cos(i * 3.75))
		kit.rock(self, bottom, Vector3(0.177, 0.112, 0.167), "mountain_slate")
		kit.strip(self, bottom, bottom + Vector3(-0.09, 0.32 + 0.084 * (i % 3), 0.12), 0.033, "bamboo")
	Plume.emit_at(_plumes, Vector3.UP * 0.18, Color("f3f4dee0"), 2.38, 0.146)
	Plume.emit_at(_plumes, Vector3(-0.08, 0.28, 0.02), Color("e7eeed8e"), 1.77, 0.063)
