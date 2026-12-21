extends RefCounted
## 导演轨道以毫秒计时。每拍只编译一次，按 atMs、原始顺序稳定执行。
## 时间轴推进、角色姿态和镜头使用同一时钟，顿帧不会打断对白回调。

## 三档冲击按逻辑像素、毫秒、主轴周期数记录，与显示帧率解耦。
const SHAKES := {
	"light": Vector3(5.5, 96, 3.5),
	"medium": Vector3(10, 144, 5.5),
	"heavy": Vector3(18, 208, 8.0)
}
const SPANS := {
	"camera_pan": 420, "camera_zoom": 300, "screen_flash": 160, "hitstop": 80,
	"emote": 800, "actor_step": 220, "actor_hop": 180, "actor_dash": 250,
	"actor_draw_weapon": 235, "actor_kneel": 185, "actor_attack_fx": 385,
	"spark_fx": 340, "formation": 880, "burst": 610, "caption": 880, "prop": 460,
	"token": 420, "ambience": 1200, "camera_sway": 460
}
var commands: Array[Dictionary] = []
var hold_ms := 0.0


func add(at: float, op: String, actor := "", params: Dictionary = {}) -> void:
	var item := params.duplicate()
	item.op = op
	item.atMs = maxf(0, at)
	item.actor = actor
	item.order = commands.size()
	item.durationMs = duration(item)
	commands.append(item)


func hold(ms: float) -> void:
	hold_ms = maxf(ms, hold_ms)


func sorted() -> Array[Dictionary]:
	commands.sort_custom(func(a, b):
		if a.atMs == b.atMs:
			return a.order < b.order
		return a.atMs < b.atMs
	)
	return commands


## 根数组中的命令默认并行；sequence 与 parallel 块可互相嵌套。
func include(data: Variant, start := 0.0, sequential := false) -> float:
	var last := start
	if data is Array:
		for item in data:
			var until := include(item, last if sequential else start)
			last = maxf(last, until)
		return last
	if not data is Dictionary:
		return start
	var at := start + float(data.get("atMs", 0))
	if data.has("parallel"):
		return include(data.parallel, at)
	if data.has("sequence"):
		return include(data.sequence, at, true)
	var op: String = data.get("op", data.get("cmd", ""))
	if op.is_empty():
		return start
	add(at, op, data.get("actor", "speaker"), data)
	var length := duration(commands.back())
	hold(at + (0 if op == "hitstop" else length))
	return at if op == "hitstop" else at + length


static func duration(item: Dictionary) -> float:
	if item.has("durationMs"):
		return maxf(0, float(item.durationMs))
	match item.op:
		"camera_shake":
			var value: Vector3 = SHAKES.get(item.get("strength", "light"), SHAKES.light)
			return value.y
		"actor_step":
			if item.has("speed"):
				return 1000.0 * absf(float(item.get("tiles", 0.5))) / maxf(0.1, float(item.speed))
	return float(SPANS.get(item.op, 0))


func pan(at: float, target: String, ms: int, offset := Vector2.ZERO) -> void:
	add(at, "camera_pan", target, {"durationMs": ms, "offset": offset})


func zoom(at: float, factor: float, ms := 300) -> void:
	add(at, "camera_zoom", "", {"scale": factor, "durationMs": ms})


func shake(at: float, strength := "light") -> void:
	add(at, "camera_shake", "", {"strength": strength})


func flash(at: float, color: String, strength := 0.45, ms := 160) -> void:
	add(at, "screen_flash", "", {"color": color, "alpha": strength, "durationMs": ms})


func freeze(at: float, ms := 80) -> void:
	add(at, "hitstop", "", {"durationMs": ms})


func face(at: float, actor: String, target: String) -> void:
	add(at, "actor_turn", actor, {"target": target})


func step(at: float, actor: String, distance: float, ms := 220, dir := "forward") -> void:
	add(at, "actor_step", actor, {"dir": dir if distance >= 0 else "back", "tiles": absf(distance), "durationMs": ms})


func hop(at: float, actor: String, height := 8.0) -> void:
	add(at, "actor_hop", actor, {"height": height})


func dash(at: float, actor: String, target: String, ms := 240, arc := 14.0, from_height := 0.0) -> void:
	add(at, "actor_dash", actor, {"target": target, "durationMs": ms, "arc": arc, "fromHeight": from_height})


func show_actor(at: float, actor: String, visible := true) -> void:
	add(at, "visibility", actor, {"visible": visible})


func ready_pose(at: float, actor: String, color := "white") -> void:
	add(at, "actor_draw_weapon", actor, {"color": color})


func kneel(at: float, actor: String, down := true, stance := "bow") -> void:
	add(at, "actor_kneel", actor, {"down": down, "stance": stance})


func emote(at: float, actor: String, symbol: String) -> void:
	add(at, "emote", actor, {"symbol": symbol})


func attack(at: float, actor: String, target: String, effect: String, ms := 385,
		color := "white", extras: Dictionary = {}) -> void:
	var args := {"target": target, "effect": effect, "durationMs": ms, "color": color}
	args.merge(extras, true)
	add(at, "actor_attack_fx", actor, args)


func spark(at: float, target: String, color := "gold") -> void:
	add(at, "spark_fx", target, {"color": color})


func burst(at: float, target: String, kind: String, ms := 610) -> void:
	add(at, "burst", target, {"kind": kind, "durationMs": ms})


func formation(at: float, slots: Array, color: String, style := "seal", ms := 880) -> void:
	add(at, "formation", "", {"slots": slots, "color": color, "style": style, "durationMs": ms})


func sound(at: float, key: String) -> void:
	add(at, "sound", "", {"key": key})
