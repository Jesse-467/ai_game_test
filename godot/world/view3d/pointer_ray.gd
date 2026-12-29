extends RefCounted
## 只在可操作的地图上复用一条相机射线。立像、器物与地表脚印都用沿射线的距离排序。
## 屏幕拾取不生成地面目的地，最终的交互距离与通视仍由世界层判定。
var point := Vector2.ZERO
var eye := Vector3.ZERO
var direction := Vector3.FORWARD
var figures: Dictionary[String, float] = {}
var limit := INF


func cast(camera: Camera3D, at: Vector2) -> void:
	point = at
	eye = camera.project_ray_origin(at)
	direction = camera.project_ray_normal(at)
	figures.clear()
	limit = INF


func depth(position: Vector3) -> float:
	return direction.dot(position - eye)


func box(bounds: AABB) -> float:
	var hit: Variant = bounds.intersects_ray(eye, direction)
	return INF if hit == null else depth(hit)


func figure(id: String, sprite: Sprite3D) -> void:
	# 同一组相依的角色（如母女）共用交互点，点击任一立像均能交谈。
	figures[id] = minf(figures.get(id, INF), sprite_depth(sprite))


func occlude(sprite: Sprite3D) -> void:
	# 主角、同行者、家禽与巡哨没有可点的地点编号，但不透明像素仍挡住身后实物。
	if sprite.modulate.a >= 0.5:
		limit = minf(limit, sprite_depth(sprite))


## 演员是沿 XY 平面直立的 Sprite3D。读本帧材质裁切、脚底偏移和朝向，
## 让斗笠、衣摆等超出中央躯干的部分可点击，透明边缘仍能点到背后的人。
func sprite_depth(sprite: Sprite3D) -> float:
	if not sprite.is_visible_in_tree() or not sprite.texture or is_zero_approx(direction.z):
		return INF
	var base := sprite.global_position
	var distance := (base.z - eye.z) / direction.z
	if distance < 0.0:
		return INF
	var local := (eye + direction * distance - base) / sprite.pixel_size
	var size := Vector2i(sprite.texture.get_size())
	var x := floori(local.x - sprite.offset.x)
	var y := size.y - 1 - floori(local.y - sprite.offset.y)
	if x < 0 or x >= size.x or y < 0 or y >= size.y:
		return INF
	if sprite.flip_h:
		x = size.x - 1 - x
	if sprite.flip_v:
		y = size.y - 1 - y
	return distance if sprite.texture.is_pixel_opaque(x, y) else INF
