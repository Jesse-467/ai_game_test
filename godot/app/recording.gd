extends RefCounted
## 单独输出美术画卷时隔离窗口与本机输入。普通 F5、F6 与玩家主动录制不受影响。
static func plates_only() -> bool:
	return OS.has_feature("movie") and "--artwork" in OS.get_cmdline_user_args()


static func isolate(window: Window) -> void:
	window.gui_disable_input = true
	window.unfocusable = true
	window.mouse_passthrough = true
	window.position = -window.size * 3


## 参数只在正式录图模式中生效。只接受现存地区的时节和地标名，普通游戏忽略。
static func setting(option: String, fallback: String) -> String:
	if plates_only() and option in ["season", "landmark"]:
		var prefix := "--" + option + "="
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with(prefix):
				return arg.trim_prefix(prefix).strip_edges()
	return fallback
