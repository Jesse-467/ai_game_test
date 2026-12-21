extends RefCounted
## 小道具与群演共享投影坐标，随镜头移动。可动部分由分镜改变进度，不能写回地图。

const Cast = preload("res://direction/cast.gd")
const Paint = preload("res://direction/visuals/pigment.gd")


static func render(c: Control, cast: Cast, camera, art, now: float) -> void:
	var scale: float = camera.actor_scale()
	if cast.props.has("ride"):
		cast.props.ride.paint(c, camera, art, now)
	if cast.props.get("standard", false) and cast.profile == "T7_DAWN":
		var foot := cast.point("standard", now)
		_vanguard(c, art, camera.project(foot), 0.0, camera.actor_scale(foot))
	elif cast.props.get("standard", false):
		var at: Vector2 = camera.project(cast.point("standard", now))
		var pole: Texture2D = art.sheets.tile("traces", 6)
		var flag := Rect2(at + Vector2(-51, -111) * scale, Vector2.ONE * 113 * scale)
		c.draw_texture_rect(pole, flag, false)
		var top := at - Vector2(0, 98) * scale
		var trail := PackedVector2Array()
		for j in range(16):
			trail.append(top + Vector2(6 * j, sin(0.46 * j - now * 0.009) * (j * 0.55) - 4) * scale)
		c.draw_polyline(trail, Color("c0801b"), 6 * scale)
		c.draw_polyline(trail, Color("f7be50"), 3 * scale)
	if cast.props.get("rein", false):
		var a: Vector2 = camera.project(cast.point("steed", now)) - Vector2(31, 58) * scale
		var b: Vector2 = camera.project(cast.point("horse_thief_1", now)) - Vector2(17, 27) * scale
		c.draw_polyline(PackedVector2Array([a, a.lerp(b, 0.45) + Vector2(0, 16), b]), Color("77512f"), 2.2)
	if cast.props.get("rope", false):
		var a: Vector2 = camera.project(cast.point("mother", now)) - Vector2(0, 25) * scale
		var b: Vector2 = camera.project(cast.point("elder", now)) - Vector2(0, 21) * scale
		var p: Vector2 = camera.project(cast.point("z_boss", now)) - Vector2(0, 18) * scale
		c.draw_polyline(PackedVector2Array([a, p + Vector2(26, 0), b]), Color("dcaf74"), 3 * scale)
	for item in ["gate", "rail"]:
		if cast.props.get(item, false):
			var at: Vector2 = camera.project(cast.point(item, now))
			_fence(c, at, cast.props.get("gateOpen", 0.0), scale)


## 手中物件要晚于演员绘制，开合程度由独立道具轨道更新。
static func held(c: Control, cast: Cast, camera, now: float) -> void:
	var zoom: float = camera.actor_scale()
	if cast.props.get("annals", 1.0) < 1.0:
		var reader := cast.role("gy_1")
		var torso: Vector2 = camera.project(reader.foot(now))
		torso += Vector2(reader.facing * 13, -31) * zoom
		_annals(c, torso, cast.props.annals, zoom, reader.facing)


static func _annals(c: Control, center: Vector2, fold: float, zoom: float, facing: float) -> void:
	var width := lerpf(32.0, 7.0, fold)
	var place := center + Vector2(0, 12 * fold) * zoom
	c.draw_set_transform(place.round(), facing * (0.11 - 0.68 * fold), Vector2.ONE * zoom)
	c.draw_rect(Rect2(-width * 0.5 - 2, -10, width + 4, 22), Color("563b25"))
	for i in range(8):
		var x := (i - 3.5) * width / 8.0
		var bamboo := Color("fbe3a5") if i % 2 == 0 else Color("d6aa60")
		c.draw_line(Vector2(x, -9), Vector2(x, 9), bamboo, maxf(1.0, width / 8.0 - 0.4))
		c.draw_line(Vector2(x, -4), Vector2(x, 1 + i % 4), Color("745236"), 1.3)
	for y in [-6, 6]:
		c.draw_line(Vector2(-width * 0.5, y), Vector2(width * 0.5, y), Color("9d5731"), 1.7)
	c.draw_set_transform(Vector2.ZERO)


static func _fence(c: Control, center: Vector2, open: float, zoom: float) -> void:
	var axis := Vector2(1, -0.46) * zoom
	for side in [-1, 1]:
		var offset: Vector2 = axis * side
		var anchor: Vector2 = center + offset * (3 + open * 55)
		for i in range(3):
			var at: Vector2 = anchor + offset * (3 + 19 * i)
			var up := Vector2(0, -41 * zoom)
			c.draw_line(at, at + up, Color("33251d"), 10 * zoom)
			c.draw_line(at, at + up, Color("93643b"), 6 * zoom)
			c.draw_line(at + up, at + up + Vector2(0, 6), Color("d5a569"), 7 * zoom)
		for height in [13, 27]:
			var p: Vector2 = anchor - Vector2(0, height) * zoom
			c.draw_line(p, p + offset * 53, Color("392719"), zoom * 9)
			c.draw_line(p, p + offset * 53, Color("aa7443"), zoom * 5)


static func prop(c: Control, art, at: Vector2, end: Vector2, type: String, p: float, zoom: float) -> void:
	var progress := smoothstep(0, 1, p)
	var alpha := clampf((1.0 - p) * 5.0, 0.0, 1.0)
	match type:
		"fallen_standard":
			_vanguard(c, art, at, p, zoom)
		"grain":
			var grain: Texture2D = art.icon_for("wheat")
			var hand := at - Vector2(0, 38 * zoom)
			var back := end - Vector2(0, 63 * zoom)
			var place := hand.lerp(back, progress) - Vector2(0, sin(PI * p) * 27) * zoom
			var bundle := Rect2(place - Vector2.ONE * 17 * zoom, Vector2.ONE * 34 * zoom)
			c.draw_texture_rect(grain, bundle, false, Color(1, 1, 1, alpha))
			for i in range(12):
				var offset := Vector2(cos(i * 5) * 28 * p, i * 1.8 + 71 * p * p)
				Paint.speck(c, place + offset * zoom, 2.2 * zoom, Color(Paint.TONES.gold, alpha))
		"paper", "scroll":
			var paper: Texture2D = art.icon_for("military_scroll" if type == "scroll" else "sealed_letter")
			var position := at.lerp(end, progress) + Vector2(sin(p * TAU) * 14, -38 - 62 * sin(PI * p)) * zoom
			c.draw_set_transform(position.round(), sin(p * 9.0) * 0.36)
			c.draw_texture_rect(paper, Rect2(-18 * zoom, -18 * zoom, 36 * zoom, 36 * zoom), false, Color(1, 1, 1, alpha))
			c.draw_set_transform(Vector2.ZERO)
		"drop", "disarm":
			var base := at + Vector2(11 + 114 * progress, -36 + 36 * p * p) * zoom
			if type == "disarm":
				base.y -= sin(p * PI) * 96 * zoom
			var dir := Vector2.from_angle(PI * (p * (2.1 if type == "disarm" else 0.7) - 0.65))
			Paint.streak(c, base - dir * 29 * zoom, base + dir * 29 * zoom, 3.8 * zoom, Color(Color("e1eaf8"), alpha))
			Paint.star(c, base + dir * 29 * zoom, 11 * zoom, Color(Color.WHITE, alpha))
		"guard":
			var shield: Texture2D = art.icon_for("mojia_aegis")
			var box := Rect2(at + Vector2(-7, -71) * zoom, Vector2.ONE * 68 * zoom)
			Paint.glow(c, box.get_center(), 48 * zoom, Color(Paint.TONES.gold, alpha))
			c.draw_texture_rect(shield, box, false, Color(1, 1, 1, alpha))


## 木杆以落点为轴受力。布面稍后下坠，横杆触地时回弹一次，余烬随旗消散。
static func _vanguard(c: Control, art, foot: Vector2, p: float, zoom: float) -> void:
	var progress := minf(1.0, p / 0.77)
	var turn := PI * 0.5 * progress * progress
	if p > 0.77:
		turn -= sin((p - 0.77) / 0.23 * PI) * 0.13
	var pole := Vector2.UP.rotated(turn)
	var top := foot + pole * 105.0 * zoom
	var alpha := 1.0 - smoothstep(0.83, 1.0, p)
	var corner := top - pole * 58.0 * zoom
	var brass := Color(Color("cb8a4e"), alpha)
	c.draw_line(foot, corner, Color(Color("351b1b"), alpha), 5.2 * zoom)
	c.draw_line(foot, corner, brass, 2.1 * zoom)
	var fabric: Texture2D = art.relic("banner")
	var bend := sin(progress * PI) * 0.25
	c.draw_set_transform(top, turn - bend, Vector2.ONE * zoom)
	c.draw_texture_rect(fabric, Rect2(-10, -3, 71, 71), false, Color(1.0, 0.91, 0.8, alpha))
	c.draw_set_transform(Vector2.ZERO)
	if p > 0.58:
		var drift := (p - 0.58) * 2.38
		for i in 12:
			var dx := 79.0 + sin(29 * i) * (20.0 + 23.0 * drift)
			var lift := sin(PI * drift) * (7.0 + 24.0 * fposmod(i * 0.57, 1.0))
			Paint.speck(c, foot + Vector2(dx, -lift) * zoom, zoom * 1.5, brass)
