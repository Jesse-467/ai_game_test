@tool
extends Node3D
## 相府隔窗对话。窗纸、剪影和窗格都装在同一座实体立面，窗内角色不占据院中脚点。
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Library = preload("res://art/art_library.gd")
const Cast = preload("res://art/chapter_cast.gd")
const SHADOWS := ["t5_li_ru", "pei_wujiu"]

var _images: Array[Sprite3D] = []
var _poses: Array[Dictionary] = []
var _wood: Materials


func furnish(stock: Materials, art: Library, width: float) -> void:
	_wood = stock
	var h := 1.69
	var mid := Vector3.UP * 1.71
	var w := width - 0.08
	_frame(mid, Vector3(w + 0.18, h + 0.16, 0.14), "carved")
	_frame(mid + Vector3.BACK * 0.08, Vector3(w, h, 0.05), "wax_paper")
	for i in SHADOWS.size():
		var key: String = SHADOWS[i]
		var silhouette := Sprite3D.new()
		silhouette.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		silhouette.shaded = false
		silhouette.centered = false
		silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		silhouette.modulate = Color("2e1a1aeb")
		silhouette.flip_h = i == 1
		silhouette.position = Vector3((i - 0.5) * w * 0.47, mid.y - h * 0.5, 0.123)
		silhouette.hide()
		add_child(silhouette)
		_images.append(silhouette)
		_poses.append({"still": art.sprite({"id": key}), "talk": art.sprite({"id": key}, true)})
	var edge := mid + Vector3.BACK * 0.15
	for side: float in [-1.0, 1.0]:
		_frame(edge + Vector3.UP * h * side * 0.5, Vector3(w + 0.27, 0.11, 0.17), "wood_dark")
		_frame(edge + Vector3.RIGHT * w * side * 0.5, Vector3(0.11, h + 0.22, 0.13), "wood_dark")
		_frame(edge + Vector3.UP * h * side * 0.37, Vector3(w, 0.046, 0.05), "carved")
	_frame(edge, Vector3(0.05, h, 0.065), "wood_dark")
	for i in range(-5, 6):
		if i != 0:
			_frame(edge + Vector3.RIGHT * i * w / 12, Vector3(0.025, h, 0.035), "carved")


func project(current: String, time: float) -> void:
	for i in _images.size():
		var sprite := _images[i]
		sprite.visible = not current.is_empty()
		if not sprite.visible:
			continue
		var speaking: bool = current == SHADOWS[i]
		var gesture := sin(time * (3.5 if speaking else 1.4) + i) > (0.0 if speaking else 0.89)
		var image: Texture2D = _poses[i].talk if gesture else _poses[i].still
		if sprite.texture == image:
			continue
		var pivot := Cast.pivot(SHADOWS[i], image, gesture)
		var size := image.get_size()
		sprite.texture = image
		sprite.pixel_size = 1.60 / size.y
		sprite.offset = -size * Vector2(1.0 - pivot.x if sprite.flip_h else pivot.x, 1.0 - pivot.y)


func _frame(at: Vector3, extent: Vector3, key: String) -> void:
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = extent
	block.mesh = box
	block.position = at
	block.material_override = _wood.material(key)
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(block)
