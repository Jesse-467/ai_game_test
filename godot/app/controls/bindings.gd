extends RefCounted
## 键位表同时供输入和画面查阅。每行依次为手柄按钮、键盘快捷键、动作名称。
## 按键只交给现有界面，并不直接调用战斗、购买、存档或剧情结果。
const LT := 30
const RT := 31
const WITH_LT := 64
const WITH_RT := 128
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	LT: "LT", RT: "RT"
}
const BACK := [JOY_BUTTON_B, KEY_ESCAPE, "返回上一层"]
const OK := [JOY_BUTTON_A, KEY_ENTER, "确认"]
const PREV := [JOY_BUTTON_LEFT_SHOULDER, KEY_TAB | KEY_MASK_SHIFT, "上一项"]
const NEXT := [JOY_BUTTON_RIGHT_SHOULDER, KEY_TAB, "下一项"]
const UP := [LT, KEY_PAGEUP, "向上翻阅"]
const DOWN := [RT, KEY_PAGEDOWN, "向下翻阅"]
const RECALL := [JOY_BUTTON_Y, KEY_Y, "灯下回想"]
const SAVE := [JOY_BUTTON_START, KEY_F5, "记下此行"]
const LOG := [JOY_BUTTON_Y, KEY_L, "战报"]
const INSPECT := [JOY_BUTTON_X, KEY_I, "查看人物"]
const SPEED := [JOY_BUTTON_LEFT_STICK, KEY_V, "交锋倍速"]
const STRATEGY := [JOY_BUTTON_START, KEY_H, "战斗说明"]
const CLOSE := [JOY_BUTTON_B, KEY_ESCAPE, "合卷"]
const SKILLS := [
	[JOY_BUTTON_LEFT_SHOULDER, KEY_1, "第一招"],
	[JOY_BUTTON_RIGHT_SHOULDER, KEY_2, "第二招"],
	[LT, KEY_3, "第三招"],
	[RT, KEY_4, "第四招"]
]
const EXPLORING := [
	[JOY_BUTTON_A, KEY_E, "近身交互"],
	[JOY_BUTTON_RIGHT_SHOULDER, KEY_Q, "切换近处目标"],
	[JOY_BUTTON_LEFT_SHOULDER, KEY_TAB, "随行舆图"],
	[JOY_BUTTON_X, KEY_C, "武学行囊"],
	[JOY_BUTTON_Y, KEY_J, "山河志"],
	[JOY_BUTTON_RIGHT_STICK, KEY_HOME, "视角回正"],
	[JOY_BUTTON_START, KEY_ESCAPE, "小憩与设置"],
	[WITH_LT + JOY_BUTTON_Y, KEY_Y, "灯下回想"],
	[WITH_LT + JOY_BUTTON_X, KEY_T, "收展任务"],
	[WITH_LT + JOY_BUTTON_RIGHT_SHOULDER, KEY_F5, "记下此行"],
	[WITH_LT + JOY_BUTTON_LEFT_SHOULDER, KEY_H, "行旅指南"],
	[WITH_RT + JOY_BUTTON_Y, KEY_B, "证物袋"],
	[WITH_RT + JOY_BUTTON_X, KEY_P, "燕赵演武"],
	[WITH_RT + JOY_BUTTON_LEFT_SHOULDER, KEY_M, "异地行脚"]
]
const PREPARING := [
	[JOY_BUTTON_A, KEY_SPACE, "选人或落位"],
	[JOY_BUTTON_B, KEY_ESCAPE, "取消选人"],
	[JOY_BUTTON_LEFT_SHOULDER, KEY_TAB | KEY_MASK_SHIFT, "上一阵"],
	[JOY_BUTTON_RIGHT_SHOULDER, KEY_TAB, "下一阵"],
	[LT, KEY_Z, "撤销布阵"],
	[RT, KEY_F, "依阵落位"],
	INSPECT, LOG, SPEED,
	[JOY_BUTTON_START, KEY_ENTER, "开战"]
]
const IN_TURN := [
	[JOY_BUTTON_A, KEY_ENTER, "确认目标或查人"],
	[JOY_BUTTON_B, KEY_ESCAPE, "收招"],
	INSPECT, LOG, SPEED,
	[JOY_BUTTON_RIGHT_STICK, KEY_R, "调息，耗一次行动"],
	STRATEGY
]
const OPTION_ROWS := [
	[JOY_BUTTON_A, KEY_ENTER, "确认或下一档"],
	[JOY_BUTTON_X, KEY_ENTER | KEY_MASK_SHIFT, "上一档"],
	PREV, NEXT, BACK
]
const STANDARD := [OK, BACK, PREV, NEXT]


static func rows(context: String) -> Array:
	match context:
		"walk": return EXPLORING
		"title_options": return OPTION_ROWS
		"options": return OPTION_ROWS + [SAVE, RECALL, [JOY_BUTTON_LEFT_STICK, KEY_H, "行旅指南"]]
		"reader": return [CLOSE, PREV, NEXT, UP, DOWN, [JOY_BUTTON_X, KEY_HOME, "卷首"], [JOY_BUTTON_Y, KEY_END, "卷末"]]
		"atlas": return [CLOSE, [JOY_BUTTON_LEFT_SHOULDER, KEY_LEFT, "上一处"], [JOY_BUTTON_RIGHT_SHOULDER, KEY_RIGHT, "下一处"], UP, DOWN]
		"revealing": return [[JOY_BUTTON_A, KEY_ENTER, "展开本句"]]
		"dialogue": return [[JOY_BUTTON_A, KEY_ENTER, "继续"], RECALL]
		"reply", "proof":
			var choice: Array = [
				OK, [JOY_BUTTON_B, KEY_ESCAPE, "撤销选中"], RECALL, PREV, NEXT,
				[LT, KEY_PAGEUP, "第一项"], [RT, KEY_PAGEDOWN, "最后一项"]
			]
			if context == "proof":
				choice.append([JOY_BUTTON_X, KEY_F, "留作比照"])
			return choice
		"ride_scroll": return [[JOY_BUTTON_A, KEY_ENTER, "展开或继续"], UP, DOWN]
		"company": return [CLOSE, UP, DOWN]
		"ending": return [OK, PREV, NEXT, UP, DOWN]
		"chapter": return [
			[JOY_BUTTON_A, KEY_ENTER, "展卷或确认"], [JOY_BUTTON_B, KEY_ESCAPE, "启程前暂留"],
			PREV, NEXT, UP, DOWN, [JOY_BUTTON_START, KEY_F5, "启程前存档"]
		]
		"title": return [OK, [JOY_BUTTON_B, KEY_ESCAPE, "取消选中"], PREV, NEXT]
		"roster": return STANDARD + [UP, DOWN, [JOY_BUTTON_X, KEY_Q, "上一位同伴"], [JOY_BUTTON_Y, KEY_E, "下一位同伴"]]
		"shop": return STANDARD + [UP, DOWN, [JOY_BUTTON_X, KEY_C, "整理行囊"]]
		"pages", "review": return STANDARD + [UP, DOWN]
		"dining": return STANDARD
		"banquet": return STANDARD + [[JOY_BUTTON_X, KEY_F, "搁盏叙话"]]
		"satchel": return [OK, BACK, PREV, NEXT, [LT, KEY_PAGEUP, "上一组"], [RT, KEY_PAGEDOWN, "下一组"]]
		"meal_confirm": return [OK, [JOY_BUTTON_B, KEY_ESCAPE, "撤销决定"]]
		"riding": return [[JOY_BUTTON_B, KEY_ESCAPE, "中止行脚"]]
		"prep": return PREPARING
		"turn", "target": return SKILLS + IN_TURN
		"busy": return [INSPECT, LOG, SPEED, STRATEGY]
		"result": return [OK, LOG, UP, DOWN]
		"inspect": return [CLOSE, [JOY_BUTTON_LEFT_SHOULDER, KEY_Q, "上一人"], [JOY_BUTTON_RIGHT_SHOULDER, KEY_E, "下一人"], UP, DOWN]
		"log", "guide": return [CLOSE, UP, DOWN]
		"staging": return []
	return STANDARD


static func command(context: String, button: int) -> int:
	for pair in rows(context):
		if pair[0] == button:
			return pair[1]
	return KEY_NONE


static func pad_name(code: int) -> String:
	if code >= WITH_RT:
		return "RT + " + PAD_NAMES[code - WITH_RT]
	if code >= WITH_LT:
		return "LT + " + PAD_NAMES[code - WITH_LT]
	return PAD_NAMES[code]


static func key_name(code: int) -> String:
	match code:
		KEY_ESCAPE: return "Esc"
		KEY_SPACE: return "空格"
		KEY_ENTER: return "Enter"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_PAGEUP: return "PgUp"
		KEY_PAGEDOWN: return "PgDn"
	return OS.get_keycode_string(code)


static func key_event(code: int) -> InputEventKey:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = (code & KEY_CODE_MASK) as Key
	key.shift_pressed = (code & KEY_MASK_SHIFT) != 0
	return key
