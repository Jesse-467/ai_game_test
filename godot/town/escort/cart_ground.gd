extends RefCounted
## 木车占地随朝向旋转。车斗与车辕分别按矩形检查，允许长辕过门而不让轮子削过墙角。
## 这里只向当前地图读取实际通行格。纠偏限制在脚印附近，不检索路径或目的地。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const HALF := Grid.TILE * 0.5
const HALF_WIDTH := Grid.TILE * 0.40
const HITCH := Grid.TILE * 1.20
const SHAFT_LENGTH := (HITCH - HALF) * 0.5
const SHAFT_WIDTH := Grid.TILE * 0.27
const MAX_ADJUST := Grid.TILE * 0.54
const MARGIN := 0.32
const SAMPLE := 2.5

var _navigation: Navigation


func _init(navigation: Navigation) -> void:
	_navigation = navigation


func open(start: Vector2, finish: Vector2) -> bool:
	return _navigation.can_stand(start) and _navigation.clear_segment(start, finish)


## 以车轴为参照检查双轮、车斗、车辕与人物脚掌的间距。仅在安置整车时用。
static func space_for_cart(axle: Vector2, heading: Vector2, others: PackedVector2Array) -> bool:
	const FOOT := 15.0
	for foot in others:
		var gap := foot - axle
		var along := heading.dot(gap)
		if along < -HALF - FOOT or along > HITCH + FOOT:
			continue
		var width := HALF_WIDTH if along <= HALF + FOOT else SHAFT_WIDTH
		if absf(heading.cross(gap)) < width + FOOT:
			return false
	return true


## 脚印可能紧贴墙根。只推开与实墙重合的极小距离，且纠偏点必须与原脚印在同一侧。
func fit(ideal: Vector2, forward: Vector2) -> Vector2:
	var position := ideal
	for i in 4:
		var correction := _separation(position, forward)
		if correction == Vector2.ZERO:
			return position if position == ideal or open(ideal, position) else Vector2.INF
		position += correction
		if position.distance_squared_to(ideal) > MAX_ADJUST * MAX_ADJUST:
			break
	return Vector2.INF


## 旋转也会让辕头扫过一段距离。同步细分位移和角度，逐段检查，禁止直接跨过门垛。
func can_roll(start: Vector2, axis: Vector2, finish: Vector2, heading: Vector2) -> bool:
	var yaw := axis.angle_to(heading)
	var reach := start.distance_to(finish) + absf(yaw) * HITCH
	var steps := maxi(1, ceili(reach / SAMPLE))
	for i in range(1, steps + 1):
		var t := float(i) / steps
		if _separation(start.lerp(finish, t), axis.rotated(yaw * t)) != Vector2.ZERO:
			return false
	return true


func _separation(axle: Vector2, axis: Vector2) -> Vector2:
	var bed := _overlap(axle, axis, HALF, HALF_WIDTH)
	if bed != Vector2.ZERO:
		return bed
	return _overlap(axle + axis * (HALF + SHAFT_LENGTH), axis, SHAFT_LENGTH, SHAFT_WIDTH)


## 格子与车体均为矩形。沿世界两轴和车身两轴作分离轴判定，保留最短退出向量。
func _overlap(center: Vector2, axis: Vector2, length: float, width: float) -> Vector2:
	var side := axis.orthogonal()
	var extent := axis.abs() * length + side.abs() * width
	var first := Grid.cell(center - extent)
	var last := Grid.cell(center + extent)
	var reach := HALF * (absf(axis.x) + absf(axis.y))
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if _navigation.open(cell):
				continue
			var delta := center - Grid.middle(cell)
			var world := extent + Vector2(HALF, HALF) - delta.abs()
			var along := length + reach - absf(delta.dot(axis))
			var across := width + reach - absf(delta.dot(side))
			var depth := minf(minf(world.x, world.y), minf(along, across))
			if depth <= 0.0:
				continue
			var normal := Vector2.RIGHT
			if depth == world.y:
				normal = Vector2.DOWN
			elif depth == along:
				normal = axis
			elif depth == across:
				normal = side
			return normal * (depth + MARGIN) * (-1.0 if normal.dot(delta) < 0.0 else 1.0)
	return Vector2.ZERO
