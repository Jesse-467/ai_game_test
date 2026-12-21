extends TextureRect
## A 16-pose loop projected with a small orthographic cloth stage. A static
## clean plate fills the revealed scenery, including the water under the hem.
const Garment = preload("res://ui/title/garment.gd")
const WIND_SHADER = preload("res://ui/title/wind.gdshader")
const SCENE := preload("res://art/title_still.png")
const COVER := preload("res://art/title.png")
const N := 16
const PERIOD := 2.0
const PIECES := [
	[Garment.COAT, 0.0, 1, 0.0, 4],
	[Garment.BAG, 60.0, 0, 0.0, 0],
	[Garment.UPPER_TAIL, 95.0, 2, 0.76, 4],
	[Garment.LOWER_TAIL, 164.0, 2, 0.2, 4],
	[Garment.SCARF, 231.0, 2, 0.2, 3],
	[Garment.RIBBON, 259.0, 3, 1.4, 3],
	[Garment.WISP, 280.0, 3, 1.8, 3]
]

var _materials: Array[ShaderMaterial] = []
var _clock := 0.0
var _stage: SubViewport


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	texture = SCENE
	var currents := preload("res://ui/title/river.gd").new()
	add_child(currents)
	_stage = SubViewport.new()
	_stage.name = "Wind"
	_stage.size = Garment.PANEL_SIZE
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_stage)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = Garment.PANEL_SIZE.y
	lens.far = 1100
	lens.position.z = 650.0
	_stage.add_child(lens)
	lens.make_current()
	for pattern in PIECES:
		_piece(pattern)
	var cloth := TextureRect.new()
	cloth.name = "Silk"
	cloth.mouse_filter = MOUSE_FILTER_IGNORE
	cloth.texture_filter = TEXTURE_FILTER_NEAREST
	cloth.texture = _stage.get_texture()
	cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(cloth)
	resized.connect(_align_cover.bind(currents, cloth))
	_align_cover(currents, cloth)
	_tick(0)


## 与底图 KEEP_ASPECT_COVERED 共用居中裁切。窗口改变时只对齐画层，不重建衣片或重放动画。
func _align_cover(currents: Node2D, cloth: TextureRect) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var ratio := size / Garment.ART_SIZE
	var zoom := maxf(ratio.x, ratio.y)
	var origin := (size - Garment.ART_SIZE * zoom) * 0.5
	currents.position = origin
	currents.scale = Vector2.ONE * zoom
	cloth.size = Vector2(Garment.PANEL_SIZE) * zoom
	cloth.position = origin + Garment.ORIGIN * zoom - cloth.size * 0.5


func _piece(pattern: Array) -> void:
	var part := MeshInstance3D.new()
	part.mesh = Garment.make(pattern[0], pattern[1], pattern[4])
	var fabric := ShaderMaterial.new()
	fabric.shader = WIND_SHADER
	fabric.set_shader_parameter("textile", COVER)
	fabric.set_shader_parameter("fabric", pattern[2])
	fabric.set_shader_parameter("offset", pattern[3])
	part.material_override = fabric
	part.extra_cull_margin = 54
	_materials.append(fabric)
	_stage.add_child(part)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _stage:
		return
	_clock = fposmod(_clock + delta, PERIOD)
	# 16 个相位之间逐帧采样风场，显示刷新率不会改变循环时长。
	_tick(_clock * N / PERIOD)


func _tick(frame: float) -> void:
	for fabric in _materials:
		fabric.set_shader_parameter("phase", float(frame) / N)
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
