@tool
extends RefCounted
## 地面与建筑共用原画纹理，细小物件和光效使用程序材质缓存。
## 原画按 3×3 打包，导入后以独立可重复材质采样，防止邻格串色。
const BANKS := preload("res://world/view3d/shaders/ground_edges.gdshader")
const CREEK := preload("res://world/view3d/shaders/creek.gdshader")
const PATROL := preload("res://world/view3d/shaders/patrol.gdshader")
const SWATCH := {
	"grass": 0, "path": 1, "stone": 2, "earth": 3, "snow": 4, "board": 5,
	"brick_wall": 6, "stone_wall": 6, "wood_dark": 7, "wood_warm": 5, "roof_tile": 8
}
const CRAFT := {
	"window_glow": 0, "plaster_wall": 1, "carved": 2,
	"tiger_flag": 3, "crane_flag": 4, "sun_flag": 5,
	"lantern_red": 6, "cloud_lintel": 7, "roof_snow": 8
}
const CLOTH := {
	"tent_canvas": 0, "command_silk": 1, "navy_silk": 2, "straw": 3,
	"grain": 4, "valance": 5, "canvas_entry": 6, "command_entry": 7, "oak_gate": 8
}
const WORKROOM := {
	"command_map": 0, "gong_plate": 1, "bronze_tiger": 2, "blue_brocade": 3,
	"bamboo_book": 4, "carved_red": 5, "mountain_slate": 6, "medicine_drape": 7, "parchment": 8
}

const WEST_MARKET := {
	"canopy_madder": 0, "canopy_pine": 1, "canopy_reeds": 2, "wine_banner": 3,
	"catch_banner": 4, "money_banner": 5, "weave": 6, "chestnuts": 7, "pebbles": 8
}
const TOWNSHIP := {
	"bamboo_view": 0, "lattice": 1, "adobe": 2, "old_paving": 3,
	"moss_rock": 4, "phoenix_rug": 5, "sunbird": 6, "rice_banner": 7, "store_canvas": 8
}
## 原画分隔线实测归一值，保留末排较高的竖幅纹样。
const TOWNSHIP_ROWS := [0.0, 0.3126, 0.6252, 1.0]

var _sources := {}
var _materials: Dictionary = {}
var _textures: Dictionary = {}


func material(key: String) -> Material:
	if _materials.has(key):
		return _materials[key]
	var mat := _build_material(key)
	_materials[key] = mat
	return mat


func texture(key: String) -> Texture2D:
	if _textures.has(key):
		return _textures[key]
	var tex: Texture2D
	if SWATCH.has(key):
		tex = _swatch("earthworks", SWATCH[key])
	elif CRAFT.has(key):
		tex = _swatch("craftwork", CRAFT[key])
	elif CLOTH.has(key):
		tex = _swatch("encampment", CLOTH[key])
	elif WORKROOM.has(key):
		tex = _swatch("workroom", WORKROOM[key])
	elif WEST_MARKET.has(key):
		tex = _swatch("west_market", WEST_MARKET[key])
	elif TOWNSHIP.has(key):
		tex = _swatch("township", TOWNSHIP[key])
	else:
		tex = _build_texture(key)
	_textures[key] = tex
	return tex


func _swatch(source: String, index: int) -> ImageTexture:
	if not _sources.has(source):
		var atlas: Texture2D = load("res://art/%s.png" % source)
		var original := atlas.get_image()
		if original.is_compressed():
			original.decompress()
		_sources[source] = original
	var canvas: Image = _sources[source]
	var side := floori(canvas.get_width() / 3.0)
	var start := Vector2i(index % 3, floori(index / 3.0)) * side
	var span := Vector2i.ONE * side
	if source == "township":
		var row := floori(index / 3.0)
		start.y = roundi(canvas.get_height() * TOWNSHIP_ROWS[row])
		span.y = roundi(canvas.get_height() * TOWNSHIP_ROWS[row + 1]) - start.y
	var swatch := canvas.get_region(Rect2i(start, span).grow(-3))
	swatch.generate_mipmaps()
	return ImageTexture.create_from_image(swatch)


func terrain(key: String) -> Material:
	if key not in ["path", "stone", "old_paving", "earth", "pebbles"]:
		return material(key)
	var cache_key := "ground_" + key
	if not _materials.has(cache_key):
		var ground := ShaderMaterial.new()
		ground.shader = BANKS
		ground.set_shader_parameter("ground_tex", texture(key))
		for adjacent in ["grass", "snow", "earth", "path"]:
			var binding := "soil" if adjacent == "earth" else str(adjacent)
			ground.set_shader_parameter(binding + "_tex", texture(adjacent))
		ground.set_shader_parameter("margin", 0.19 if key == "stone" else 0.51)
		ground.set_shader_parameter("mottled", key == "old_paving")
		_materials[cache_key] = ground
	return _materials[cache_key]


func _build_material(key: String) -> Material:
	if key in ["water_sheet", "water_foam"]:
		var flow := StandardMaterial3D.new()
		flow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flow.albedo_color = Color("ade5f0a6") if key == "water_sheet" else Color("e6fffdda")
		flow.roughness = 0.26
		return flow
	if key == "water":
		return _water_material()
	if key == "patrol_cone":
		var cone := ShaderMaterial.new()
		cone.shader = PATROL
		return cone
	if key in ["go_wood", "go_white", "go_black"]:
		var go := StandardMaterial3D.new()
		go.roughness = 0.51
		go.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if key == "go_wood":
			go.albedo_texture = texture("parchment")
			go.albedo_color = Color("e7aa69")
		else:
			go.albedo_color = Color("f6efdc") if key == "go_white" else Color("1b2232")
			go.roughness = 0.27
		return go
	if key == "wax_paper":
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = texture("plaster_wall")
		paper.albedo_color = Color("f6ae65")
		paper.emission_enabled = true
		paper.emission = Color("ffad51")
		paper.emission_energy_multiplier = 0.82
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		return paper
	if key == "shadow_disc":
		var sd := StandardMaterial3D.new()
		sd.albedo_texture = texture("shadow_disc")
		sd.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sd.no_depth_test = false
		return sd
	if key in ["hero_ring", "shelter_ring"]:
		var ring := StandardMaterial3D.new()
		ring.albedo_texture = texture(key)
		ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.emission_enabled = true
		ring.emission = Color("84ca51") if key == "shelter_ring" else Color("99ffe8")
		ring.emission_energy_multiplier = 0.9
		return ring

	if key == "woven_runner":
		var runner := material("blue_brocade").duplicate() as StandardMaterial3D
		runner.albedo_color = Color("747888")
		runner.uv1_scale = Vector3(1.5, 1.4, 1.0)
		return runner
	if key == "moss_rock":
		var cliff := StandardMaterial3D.new()
		cliff.albedo_texture = texture("moss_rock")
		cliff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		cliff.uv1_triplanar = true
		cliff.uv1_scale = Vector3.ONE * 0.67
		cliff.roughness = 0.94
		return cliff
	if key in ["snow_coping", "stone_coping"]:
		var coping := material("snow" if key == "snow_coping" else "stone").duplicate() as StandardMaterial3D
		coping.uv1_triplanar = true
		coping.uv1_scale = Vector3.ONE * 0.3
		return coping
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture(key)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.uv1_triplanar = key in ["brick_wall", "plaster_wall", "stone_wall", "wood_dark", "wood_warm", "tent_canvas", "command_silk", "navy_silk"]
	if mat.uv1_triplanar:
		mat.uv1_scale = Vector3.ONE * (0.22 if key.ends_with("_wall") else 0.39)
	elif key in ["grass", "path", "earth", "snow", "stone", "board", "grain"]:
		mat.uv1_scale = Vector3.ONE * (0.36 if key != "board" else 0.56)
	elif key in ["window_glow", "cloud_lintel", "command_entry", "canvas_entry", "valance", "oak_gate", "straw", "carved_red",
			"blue_brocade", "bamboo_book", "mountain_slate", "lattice", "adobe", "store_canvas",
			"canopy_madder", "canopy_pine", "canopy_reeds", "weave", "chestnuts"]:
		# BoxMesh 每面只取 3×2 图集中的一格。
		mat.uv1_scale = Vector3(3.0, 2.0, 1.0)

	match key:
		"bamboo_view":
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color("e4fff1")
			mat.emission_energy_multiplier = 0.28
		"gong_plate":
			mat.metallic = 0.32
			mat.roughness = 0.67
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		"window_glow":
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color("ffcb93")
			mat.emission_energy_multiplier = 0.37
			mat.roughness = 0.75
		"lantern_red":
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color("ffb985")
			mat.emission_energy_multiplier = 0.34
			mat.albedo_color = Color("ec9694")
			mat.roughness = 0.65
		"fire_core":
			mat.emission_enabled = true
			mat.emission = Color("ff932e")
			mat.emission_energy_multiplier = 1.16
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"gold_trim":
			mat.metallic = 0.35
			mat.roughness = 0.45
			mat.emission_enabled = true
			mat.emission = Color("c9983a")
			mat.emission_energy_multiplier = 0.35
		"roof_tile", "roof_snow":
			mat.roughness = 0.86
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		"snow":
			mat.roughness = 0.88
	return mat


func _water_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CREEK
	return mat


func _build_texture(key: String) -> ImageTexture:
	var size := 64 if key == "shelter_ring" else 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hd2d_tex_" + key)

	match key:
		"shadow_disc":
			for y in size:
				for x in size:
					var dx := (float(x) + 0.5) / size * 2.0 - 1.0
					var dy := (float(y) + 0.5) / size * 2.0 - 1.0
					var d := sqrt(dx * dx + dy * dy)
					var a := clampf((1.0 - smoothstep(0.25, 0.98, d)) * 0.42, 0.0, 1.0)
					img.set_pixel(x, y, Color(0.04, 0.05, 0.08, a))
		"hero_ring":
			for y in size:
				for x in size:
					var dx := (float(x) + 0.5) / size * 2.0 - 1.0
					var dy := (float(y) + 0.5) / size * 2.0 - 1.0
					var d := sqrt(dx * dx + dy * dy)
					var band := 1.0 - absf(d - 0.78) / 0.12
					var a := clampf(band * 0.75, 0.0, 0.85)
					img.set_pixel(x, y, Color(0.65, 1.0, 0.91, a))
		"shelter_ring":
			_leaf_ring(img)
		"bamboo":
			_plank_fill(img, rng, Color("58764d"), Color("90a765"), Color("324936"))
		"leaf":
			_noise_fill(img, rng, Color("395045"), Color("486650"), Color("213c32"))
		"pottery":
			_noise_fill(img, rng, Color("65423b"), Color("7e5445"), Color("462d29"))
		"celadon":
			_noise_fill(img, rng, Color("abc3ab"), Color("dbd8ae"), Color("609280"))
		"bronze":
			_noise_fill(img, rng, Color("78623b"), Color("967855"), Color("3b4e40"))
		"petal":
			_noise_fill(img, rng, Color("cb7074"), Color("f9b999"), Color("853845"))
		"petal_pale":
			_noise_fill(img, rng, Color("ecb9b5"), Color("ffecce"), Color("c77c82"))
		"field":
			for y in size:
				var ridge := (y % 8) < 4
				for x in size:
					var n := rng.randf_range(-0.04, 0.04)
					var base := Color("59422b") if ridge else Color("3f5a31")
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1), 1.0))
		"banner_red":
			_noise_fill(img, rng, Color("992924"), Color("b83730"), Color("6e1b17"))
			for x in size:
				img.set_pixel(x, 1, Color("e6bd63"))
				img.set_pixel(x, size - 2, Color("e6bd63"))
		"fire_core":
			img.fill(Color("ffaa33"))
		"gold_trim":
			img.fill(Color("d9ad4e"))
		_:
			_noise_fill(img, rng, Color("80786c"), Color("948b7e"), Color("665f55"))

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## 六枚相扣的弧叶与日常整圈轮廓有别。即使不辨颜色，也能按缺口识别伏草。
static func _leaf_ring(img: Image) -> void:
	var center := img.get_width() * 0.5
	var sector := TAU / 6.0
	for y in img.get_height():
		for x in img.get_width():
			var point := (Vector2(x + 0.5, y + 0.5) / center) - Vector2.ONE
			var along := fposmod(point.angle(), sector) * 2.0 / sector - 1.0
			var width := 0.13 * (1.0 - along * along) - 0.018
			var vein := point.length() - (0.81 + along * 0.075)
			if absf(vein) >= width:
				continue
			var color := Color("e9ffb9") if absf(vein) < 0.022 else Color("49d990")
			if vein < -0.035:
				color = Color("269e74")
			color.a = smoothstep(0.0, 0.03, width - absf(vein))
			img.set_pixel(x, y, color)


static func _noise_fill(img: Image, rng: RandomNumberGenerator, mid: Color, hi: Color, lo: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var r := rng.randf()
			img.set_pixel(x, y, hi if r > 0.72 else (lo if r < 0.25 else mid))


static func _plank_fill(img: Image, rng: RandomNumberGenerator, mid: Color, hi: Color, seam: Color) -> void:
	for y in img.get_height():
		var is_seam := (y % 8) == 0
		for x in img.get_width():
			if is_seam:
				img.set_pixel(x, y, seam)
			else:
				var grain := hi if ((x + y * 3) % 11 == 0 or rng.randf() > 0.78) else mid
				img.set_pixel(x, y, grain)
