extends RefCounted
## 只认导演标记，保留 [C]、[J] 一类操作提示和未识别的普通文本。
## 台本与运行时产生的对白共用入口；extract 可原地调用，也可取返回值。

const PATTERN := "(?i)\\[(SHAKE|FLASH|EMOTE|FX)\\s*:\\s*([^\\]]+)\\]"
const SHAKES := {"L": "light", "M": "medium", "H": "heavy"}
static var _tags: RegEx


static func extract(step: Dictionary) -> Dictionary:
	if not _tags:
		_tags = RegEx.new()
		_tags.compile(PATTERN)
	var actions: Array = []
	var custom: Variant = step.get("director", [])
	if custom is Array:
		actions.append_array(custom)
	elif custom is Dictionary:
		actions.append(custom)
	elif custom is String:
		_collect(custom, actions)
	for field in ["mood", "text"]:
		if step.has(field) and step[field] is String:
			step[field] = _collect(step[field], actions)
	if not actions.is_empty():
		step.director = actions
	if not step.has("stage_key"):
		step.stage_key = "%s.%s.%d" % [step.get("scene_id", ""), step.get("scene_part", ""), step.get("beat", 0)]
	return step


static func _collect(source: String, actions: Array) -> String:
	if not source.contains("["):
		return source
	for found in _tags.search_all(source):
		var parts := found.get_string(2).split("@", true, 1)
		var value := parts[0].strip_edges()
		var actor := parts[1].strip_edges() if parts.size() > 1 else "speaker"
		match found.get_string(1).to_upper():
			"SHAKE":
				actions.append({"op": "camera_shake", "strength": SHAKES.get(value.to_upper(), value.to_lower())})
			"FLASH":
				actions.append({"op": "screen_flash", "color": value.to_lower()})
			"EMOTE":
				actions.append({"op": "emote", "actor": actor, "symbol": value})
			"FX":
				actions.append({"op": "actor_attack_fx", "actor": actor, "effect": value.to_lower()})
	return _tags.sub(source, "", true).strip_edges()
