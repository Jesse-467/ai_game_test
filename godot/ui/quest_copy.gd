extends RefCounted
## 只替换玩家已知行动的键位提示。地点与任务内容由剧情层提供。
const TRAVEL := "M 行脚图　"


static func for_display(instruction: String, gamepad: bool, on_map := false) -> String:
	var text := instruction.strip_edges()
	if text.begins_with(TRAVEL):
		var prefix := "RT + LB 行脚图　" if gamepad else TRAVEL
		text = ("前往　" if on_map else prefix) + text.trim_prefix(TRAVEL)
	return text
