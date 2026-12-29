extends HBoxContainer
## 这里仅呈现世界层已选中的操作，不自行决定距离、遮挡或目标顺序。

@onready var _interact: Label = $InteractPrompt
@onready var _name: Label = $NearbyName
@onready var _cycle: Label = $CycleHint

var _id := ""
var _badge := ""
var _title := ""
var _index := 0
var _count := 0
var _gamepad := false


func clear() -> void:
	_id = ""
	hide()


func refresh(actions, gamepad: bool) -> void:
	var near: Dictionary = actions.nearest
	if near.is_empty():
		if visible:
			clear()
		return
	var badge: String = near.get("badge", "")
	var count: int = actions.candidate_count
	var index: int = actions.candidate_index
	# 门和多人选择使用世界层已过滤过的称谓。匿名物件即便可互动也不能揭名。
	var portal := near.has("portal")
	var title: String = actions.candidate_name if count > 1 or portal else ""
	if visible and near.id == _id and badge == _badge and title == _title \
			and index == _index and count == _count and _gamepad == gamepad:
		return
	_id = near.id
	_badge = badge
	_title = title
	_index = index
	_count = count
	_gamepad = gamepad
	var verb := _verb(near, badge)
	if portal and not title.is_empty():
		verb = title if near.leaving else "进入" + title
	_interact.text = ("A" if gamepad else "E") + "　·　" + verb
	_name.visible = not title.is_empty() and not portal
	_name.text = title
	_cycle.visible = count > 1
	if _cycle.visible:
		_cycle.text = "%d / %d　%s 切换" % [index, count, "RB" if gamepad else "Q"]
	show()


static func _verb(near: Dictionary, badge: String) -> String:
	if near.has("resident"):
		return "交谈"
	match badge:
		"商铺", "备药", "军需", "酒肆", "补给": return "买卖"
		"饮食", "敬酒": return "察看饮食"
		"机关", "物证", "勘查", "线索", "伏笔", "奇遇", "暗流", "虎啸": return "查探"
		"行脚": return "查看行脚图"
		"同行", "主线", "高人", "知己", "招募", "传闻", "军门", "囚车", "降营", "故人", "证人": return "交谈"
		"军情", "急信", "机巧", "法场", "宫变": return "查探"
		"来敌", "追兵", "巡骑", "战斗": return "迎敌"
		"已备": return "查看"
		_: return badge if not badge.is_empty() else "查看"
