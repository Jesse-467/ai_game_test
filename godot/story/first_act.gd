extends RefCounted
## 按据点分派第一幕交互。对话结束、战斗结果和读档续演共用同一套事件处理器。

const Flow = preload("res://story/story_flow.gd")
const Village = preload("res://story/village.gd")
const Granary = preload("res://story/granary.gd")
const Outskirts = preload("res://story/outskirts.gd")
const Siege = preload("res://story/siege.gd")
const SIEGE_LOCATIONS := ["t1_zhangliang", "t1_reserve", "t1_priest", "t1_body", "t1_water_vat"]

var _flow: Flow
var _village: Village
var _granary: Granary
var _outskirts: Outskirts
var _siege: Siege


func _init(flow: Flow) -> void:
	_flow = flow
	_village = Village.new(flow)
	_granary = Granary.new(flow)
	_outskirts = Outskirts.new(flow)
	_siege = Siege.new(flow)


func interact(id: String) -> void:
	if _flow.state.currentMapId == "changshan_village":
		_village.interact(id)
	elif id == "camp_quartermaster":
		_flow.menu("shop", "camp_shop")
	elif id == "t1_medic":
		if not _flow.has_flag("FLAG_T1_MOHENG_JOINED") and not _flow.has_flag("FLAG_T1_MEDIC_WARNING"):
			_flow.mark("FLAG_T1_MEDIC_WARNING")
			_flow.save()
			_flow.toast("军医助手　近来有人在伤兵棚摇铃兜售符水，叫我放心不下。")
		_flow.menu("shop", "medic_shop")
	elif id == "t1_shadow_vendor":
		_flow.menu("shop", "shadow_shop")
	elif id == "t1_pot":
		_flow.dine(id)
	elif id in Outskirts.IDS:
		_outskirts.interact(id)
	elif id in SIEGE_LOCATIONS or Siege.TACTICS.has(id):
		_siege.interact(id)
	elif id == "t1_luzhi" and _flow.has_flag("FLAG_T1_MOHENG_JOINED"):
		_siege.interact(id)
	else:
		_granary.interact(id)


func detected() -> bool:
	return _siege.detected()


func recover_required() -> bool:
	return _village.recover_required() or _siege.recover_required()


func resume_pending() -> bool:
	return _village.resume_pending() or _granary.resume_pending() or _outskirts.resume_pending() or _siege.resume_pending()
