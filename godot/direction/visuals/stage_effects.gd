extends RefCounted
## 临时绘制队列。地面符纹在演员脚下，弹道、气泡和屏幕反馈在演员之上。

const Cast = preload("res://direction/cast.gd")
const Paint = preload("res://direction/visuals/pigment.gd")
const Attack = preload("res://direction/visuals/attack.gd")
const Burst = preload("res://direction/visuals/burst.gd")
const Sigils = preload("res://direction/visuals/sigils.gd")
const Emote = preload("res://direction/visuals/emote.gd")
const Props = preload("res://direction/visuals/stage_props.gd")
const Ink = preload("res://ui/ink.gd")

var entries: Array[Dictionary] = []
var flash_strength := 1.0
var _heading: Font


func _init() -> void:
	_heading = Ink.heading()


func spawn(item: Dictionary, cast: Cast, now: float) -> void:
	var fx := item.duplicate()
	fx.started = now
	fx.actor = cast.normalize(item.actor)
	fx.origin = cast.point(fx.actor, now)
	fx.destination = cast.point(item.get("target", item.get("targetPos", "center")), now)
	fx.expiry = now + maxf(1.0, item.durationMs)
	fx.p = 0.0
	if fx.op == "formation":
		fx.anchors = PackedVector2Array()
		for name in fx.slots:
			fx.anchors.append(cast.point(name, now))
	if fx.op == "emote":
		for i in range(entries.size() - 1, -1, -1):
			if entries[i].op == "emote" and entries[i].actor == fx.actor:
				entries.remove_at(i)
	entries.append(fx)


func advance(now: float, cast: Cast) -> void:
	for i in range(entries.size() - 1, -1, -1):
		var fx := entries[i]
		fx.p = clampf((now - fx.started) / (fx.expiry - fx.started), 0, 1)
		if fx.op == "prop" and fx.kind == "open":
			cast.props.gateOpen = smoothstep(0, 1, fx.p)
		if fx.op == "prop" and fx.kind == "close":
			cast.props.annals = smoothstep(0, 1, fx.p)
		if now >= fx.expiry:
			entries.remove_at(i)


func render(c: Control, camera, art, cast: Cast, now: float) -> void:
	var scale: float = camera.actor_scale()
	Props.render(c, cast, camera, art, now)
	for item in entries:
		if item.op == "formation":
			var points := PackedVector2Array()
			for pt in item.anchors:
				points.append(camera.project(pt))
			Sigils.render(c, points, Paint.tone(item.color), item.p, scale, item.style)
		elif item.op == "ambience":
			_ambience(c, item.kind, item.p)
	cast.render(c, camera, now)
	Props.held(c, cast, camera, now)
	for item in entries:
		_foreground(c, camera, art, cast, now, item, scale)
	for item in entries:
		if item.op == "screen_flash" and flash_strength > 0.0:
			var alpha: float = item.get("alpha", 0.45) * pow(1.0 - item.p, 2.4) * flash_strength
			var hue := Paint.tone(item.get("color", "white"))
			c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(hue, alpha))


func _foreground(c: Control, camera, art, cast: Cast, now: float, fx: Dictionary, zoom: float) -> void:
	var origin: Vector2 = camera.project(fx.origin)
	var end: Vector2 = camera.project(fx.destination)
	match fx.op:
		"actor_draw_weapon":
			var figure := cast.role(fx.actor)
			if figure:
				Attack.glint(c, camera.project(figure.foot(now)) - Vector2(0, 34) * zoom, fx.p,
					zoom, Paint.tone(fx.get("color", "white")), figure.facing)
		"actor_attack_fx":
			Attack.render(c, fx, origin, end, fx.p, zoom, art)
		"emote":
			var rider := cast.vehicle_speaker(fx.actor)
			if rider.is_finite():
				Emote.render(c, rider, fx.symbol, fx.p, zoom)
				return
			var actor := cast.role(fx.actor)
			if actor and actor.visible:
				var head: Vector2 = camera.project(actor.foot(now))
				head.y -= (actor.height + actor.lift(now) - (10 if actor.kneeling else 0)) * camera.actor_scale(actor.foot(now))
				Emote.render(c, head, fx.symbol, fx.p, zoom)
		"spark_fx":
			Burst.render(c, origin - Vector2(0, 31 * zoom), fx.get("color", "gold"), fx.p, zoom)
		"burst":
			Burst.render(c, origin, fx.kind, fx.p, zoom)
		"prop":
			Props.prop(c, art, origin, end, fx.kind, fx.p, camera.actor_scale(fx.origin))
		"caption":
			_caption(c, fx.text, fx.p, fx.get("color", "gold"))


func _caption(c: Control, text: String, t: float, hue: String) -> void:
	var alpha := minf(1.0, (1.0 - t) * 4.5)
	var y := c.size.y * 0.17 - smoothstep(0, 0.25, t) * 19
	var color := Color(Paint.tone(hue), alpha)
	var width := _heading.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 39).x + 42.0
	var start := Vector2((c.size.x - width) * 0.5, y)
	var ink := Color(Paint.NIGHT, 0.92 * alpha)
	Paint.streak(c, start - Vector2(47, 15), start + Vector2(width + 47, 15), 60, ink)
	c.draw_string_outline(_heading, start, text, HORIZONTAL_ALIGNMENT_CENTER, width, 39, 7, ink)
	c.draw_string(_heading, start, text, HORIZONTAL_ALIGNMENT_CENTER, width, 39, color)


static func _ambience(c: Control, kind: String, p: float) -> void:
	var alpha := minf(1.0, (1 - p) * 4)
	match kind:
		"blizzard", "petals", "leaves":
			var hue := Color("dbedff") if kind == "blizzard" else Color("ffaaa6" if kind == "petals" else "bda449")
			for i in ceili(c.size.x * c.size.y / 12280.0):
				var x := fposmod(i * 97.0 + p * (310 + 27 * (i % 13)), c.size.x + 90.0) - 45
				var y := fposmod(i * 177.0 + p * 380 + sin(11.0 * p + i) * 18, c.size.y + 66.0) - 33
				var at := Vector2(x, y).round()
				c.draw_line(at, at + Vector2(6, 3), Color(hue, alpha * 0.77), 2 + i % 3)
				if kind == "petals" and i % 11 == 0:
					var feather := Vector2.from_angle(p * 7.1 + i)
					Paint.streak(c, at - feather * 15, at + feather * 12, 3.5, Color(Paint.NIGHT, alpha * 0.87))
					c.draw_line(at - feather * 16, at + feather * 5, Color(Color("a4aeb9"), alpha), 1.5)
		"mist", "poison":
			var hue := Color("d8e8ed") if kind == "mist" else Color("a464e7")
			for i in ceili(c.size.x / 86.0):
				var x := fposmod(145.0 * i - 460.0 * p, c.size.x + 250.0) - 125
				var y := c.size.y * (0.34 + sin(i * 2.4 + p * 3.1) * 0.188)
				c.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.8, 0.45))
				Paint.glow(c, Vector2.ZERO, 113.0, Color(hue, alpha * 0.35))
			c.draw_set_transform(Vector2.ZERO)
