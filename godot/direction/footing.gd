extends RefCounted
## 同一个地图脚印约束战前列阵、剧情群像和短距离走位。只读导航，不请求路径。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const RADIUS := Grid.TILE * 6.2
const INTERVAL := Grid.TILE * 1.16
const UNIT := Grid.TILE * 0.61

var player: Vector2
var _land: Navigation
var _taken := PackedVector2Array()


func _init(foot: Vector2, land: Navigation) -> void:
	player = foot
	_land = land
	_taken.append(player)


## 先登记必须留在实景锚点上的演员，其余伙伴再选择错身的位置。
func reserve(point: Vector2) -> void:
	_taken.append(point)


## 宴席允许从桌沿的另一侧入画，仍须在本厅的可站立地板上。
func take(preferred: Vector2, room := Rect2()) -> Vector2:
	var best := Vector2.INF
	var score := INF
	var limited := room.has_area()
	var target := preferred if limited else player + (preferred - player).limit_length(RADIUS)
	for radius in 11:
		var rays := maxi(1, radius * 7)
		var distance := radius * UNIT
		if score < distance:
			break
		for index in rays:
			var direction := Vector2.from_angle(index * TAU / rays)
			var candidate := target + direction * distance
			if limited:
				if not room.has_point(candidate):
					continue
			elif player.distance_squared_to(candidate) > RADIUS * RADIUS:
				continue
			if not _land.can_stand(candidate):
				continue
			var cost := distance + _overlap(candidate)
			if cost >= score:
				continue
			if not limited and not _land.clear_sight(player, candidate):
				continue
			score = cost
			best = candidate
	if not best.is_finite():
		# 只有首选点四周全被封闭时回到玩家所在一侧重选，不翻到墙后找空位。
		if not target.is_equal_approx(player):
			return take(player)
		best = player
	_taken.append(best)
	return best


func _overlap(at: Vector2) -> float:
	var penalty := 0.0
	for previous in _taken:
		var gap := at - previous
		penalty += maxf(0.0, INTERVAL - gap.length()) * 9.0
		# 正北朝向的镜头下，前后并排容易遮脸，优先留下错身距离。
		if absf(gap.y) < 2.25 * Grid.TILE:
			penalty += maxf(0.0, Grid.TILE - absf(gap.x)) * (2.25 - absf(gap.y) / Grid.TILE)
	return penalty


## 按命令给出的上限靠近另一位演员。留出两人间距和沿途旁人脚下的空间。
static func approach(land: Navigation, start: Vector2, goal: Vector2, others: PackedVector2Array,
		maximum: float, gap: float) -> Vector2:
	var span := clampf(start.distance_to(goal) - gap * Grid.TILE, 0.0, maximum * Grid.TILE)
	var bearing := start.direction_to(goal)
	while span > 0.03 * Grid.TILE:
		var finish := start + bearing * span
		if land.clear_segment(start, finish) and _clear_of_others(start, finish, others):
			return finish
		span -= Grid.TILE * 0.1
	return start


static func _clear_of_others(a: Vector2, b: Vector2, others: PackedVector2Array) -> bool:
	for foot in others:
		var closest := Geometry2D.get_closest_point_to_segment(foot, a, b)
		if closest.distance_to(foot) < minf(Grid.TILE * 0.89, a.distance_to(foot)):
			return false
	return true
