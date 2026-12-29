extends RefCounted
## 单独输出美术画卷时隔离窗口与本机输入。普通 F5、F6 与玩家主动录制不受影响。
static func plates_only() -> bool:
	return OS.has_feature("movie") and "--artwork" in OS.get_cmdline_user_args()


static func isolate(window: Window) -> void:
	window.gui_disable_input = true
	window.unfocusable = true
	window.mouse_passthrough = true
	window.position = -window.size * 3


## 参数只在正式录图模式中生效。普通游戏忽略取景要求。
static func setting(option: String, fallback: String) -> String:
	if plates_only() and option in ["season", "landmark", "plate"]:
		var prefix := "--" + option + "="
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with(prefix):
				return arg.trim_prefix(prefix).strip_edges()
	return fallback


## 卷首附图仅用不依赖玩家行程的正式页面，不创建冒险状态、输入事件、示例存档或虚构战果。
static func front_matter(root: Control, art, preferences) -> void:
	var title := root.get_node("Frontispiece")
	match setting("plate", "卷首"):
		"行旅设置":
			title.set_preferences(preferences, false)
			title.get_node("Options").show()
		"行旅指南":
			title.set_sheet_open(true)
			var reader := preload("res://ui/scenes/TravelReader.tscn").instantiate()
			root.add_child(reader)
			reader.present(null, art, false)
		"按键一览":
			title.set_sheet_open(true)
			var sheet := preload("res://ui/scenes/ControlSheet.tscn").instantiate()
			root.add_child(sheet)
			sheet.present("title", art.icon_for("records"))
