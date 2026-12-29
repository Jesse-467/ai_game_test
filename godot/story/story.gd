extends RefCounted
## 主控入口。地图层负责距离和可见性，章节只负责已经发生的交互。
## 流程层负责宿主通信，奖励层负责变更存档，台本与演出节点互不依赖。

const Flow = preload("res://story/story_flow.gd")
const Prologue = preload("res://story/prologue.gd")
const Inn = preload("res://story/inn.gd")
const FirstAct = preload("res://story/first_act.gd")
const Journal = preload("res://story/journal.gd")
const MapRules = preload("res://story/map_rules.gd")
const TriggerAreas = preload("res://story/trigger_areas.gd")
const InnPlan = preload("res://world/regions/inn_plan.gd")
const Journey = preload("res://story/acts/journey.gd")
const Seasons = preload("res://core/seasons.gd")

const PRACTICE_GUESTS := ["zhao_yun", "mo_heng"]
const PRACTICE_FORMATIONS := ["fengshi", "sancai", "heyi", "bagua", "liangyi"]

var _flow: Flow
var _inn: Inn
var _prologue: Prologue
var _first_act: FirstAct
var _journal: Journal
var _map: MapRules
var _areas: TriggerAreas
var _journey: Journey


func setup(host) -> void:
	dispose()
	_flow = Flow.new(host)
	_journey = Journey.new(_flow)
	if _flow.state.currentSeason in Journey.CHAPTERS:
		return
	_inn = Inn.new(_flow)
	_prologue = Prologue.new(_flow)
	_first_act = FirstAct.new(_flow)
	_journal = Journal.new(_flow)
	_map = MapRules.new(_flow)
	_areas = TriggerAreas.new(_flow, _map, host.db.MAPS)


## 玩家离开这卷行程时主动撤下事件注册，避免旧对白回调继续持有整章数据。
func dispose() -> void:
	if _journey != null:
		_journey.dispose()
		_journey = null
	_release_early()
	if _flow != null:
		_flow.dispose()
		_flow = null


## 广宗复命并正式南下后，早期地点与交锋信号不再参与续演。
func _release_early() -> void:
	if _areas != null:
		_areas.dispose()
		_areas = null
	_first_act = null
	_prologue = null
	_journal = null
	_inn = null
	_map = null


func begin() -> void:
	if _prologue != null:
		_prologue.begin()
	elif _journey != null and _journey.active():
		_journey.resume()


func interact(npc: Dictionary) -> void:
	if npc.is_empty() or _flow.in_battle or not _flow.pending.is_empty():
		return
	if not requires_interact(npc.id) or not visible(npc.id):
		return
	_flow.click()
	if npc.get("isSign", false):
		_flow.menu("map")
	else:
		_dispatch(npc.id)


func _dispatch(id: String) -> void:
	if _journey.active():
		_journey.activate(id)
	elif id in Inn.VISITORS:
		_inn.interact(id)
	elif _flow.state.currentSeason == "T0":
		_prologue.interact(id)
	elif _flow.state.currentSeason == "T1":
		_first_act.interact(id)


## 读卷轴时，宿主先重建上一幕的底图。洛阳等跨幕共用地区必须等真正落地，
## 才能把新人物送进探索记录和 HUD。续演本身仍由 resume_pending 接管。
func _on_site() -> bool:
	return _flow != null and not _flow.state.is_empty() \
		and (_flow.pending.is_empty() or not Seasons.is_scroll(_flow.state))


func quest() -> String:
	if not _on_site():
		return ""
	if _flow.state.currentMapId in MapRules.COURTYARDS:
		return "可在院内走访，出南门回涿郡街市"
	return _journey.guide()[1] if _journey.active() else _journal.quest()


func objective() -> String:
	if not _on_site():
		return ""
	if _flow.state.currentMapId in MapRules.COURTYARDS:
		return ""
	return _journey.guide()[0] if _journey.active() else _journal.objective()


func unfinished() -> PackedStringArray:
	return _journey.pending_matters() if _journey.active() else _journal.unfinished()


func visible(npc_id: String) -> bool:
	if not _on_site():
		return false
	if _journey.active():
		return _journey.visible(npc_id)
	return _map != null and _map.visible(npc_id)


func badge(npc_id: String, fallback: String) -> String:
	if _journey != null and _journey.active():
		return _journey.badge(npc_id, fallback)
	return _map.badge(npc_id, fallback) if _map != null else fallback


func requires_interact(id: String) -> bool:
	if _journey != null and _journey.active():
		return _journey.manual(id)
	return _areas != null and _areas.requires_interact(id)


func search_area() -> Rect2i:
	return _areas.search_area() if _areas != null and not _flow.state.is_empty() else Rect2i()


func allows_step(cell: Vector2i) -> bool:
	if _journey != null and _journey.active():
		return _journey.allows_step(cell)
	# 序章遭遇战前夕封锁西厢侧门，防止玩家从后院马厩绕出客栈跳过正门伏击。
	if _flow != null and not _flow.state.is_empty() \
			and _flow.state.currentSeason == "T0" \
			and _flow.state.currentMapId == "zhuojun_inn" \
			and int(_flow.state.t0Stage) <= 1 \
			and cell.x < InnPlan.SIDE.position.x:
		return false
	if _areas != null and _areas.retreating():
		return _areas.toward_inn(cell)
	var area := search_area()
	return not area.has_area() or area.has_point(cell)


func deny_reason() -> String:
	if _journey != null and _journey.active():
		return _journey.deny_reason()
	if _areas != null and _areas.retreating():
		return "林昭　门外的伏兵还在。先退回客栈，再作打算。"
	if _flow != null and not _flow.state.is_empty() \
			and _flow.state.currentSeason == "T0" \
			and int(_flow.state.t0Stage) <= 1:
		return "林昭　后院侧门风雪封堵，要查探门外暗桩还得从客栈正门出去。"
	return "林昭　已向卢公立下军令状，查清粮仓的火因再走。"


func approach(cell: Vector2i, position: Vector2, can_see: Callable, delta: float = 0.0) -> bool:
	if _flow.in_battle or not _flow.pending.is_empty():
		return false
	_flow.patrol.advance(_flow.state, cell)
	if _journey.active():
		return _journey.approach(cell, position, can_see, delta)
	var id := _areas.approach(cell, position, can_see)
	if id.is_empty():
		return false
	_dispatch(id)
	return true


func detected() -> bool:
	if _flow.in_battle or not _flow.pending.is_empty() or _flow.patrol.held():
		return false
	if _journey.active():
		return _journey.spotted()
	return _flow.state.currentMapId == "guangzong_camp" and _first_act.detected()


func transition() -> void:
	if _flow.in_battle:
		return
	if _flow.state.currentMapId in MapRules.COURTYARDS:
		_flow.bubble("林昭　先出南门回到街市，再同大伙儿商议动身。")
		return
	if _flow.state.currentSeason == "T0":
		_prologue.transition()
	else:
		_journey.transition()
		if _areas != null and _flow.state.currentSeason in Journey.CHAPTERS:
			_release_early()


func status_line() -> String:
	return _journey.status_line() if _on_site() and _journey != null and _journey.active() else ""


func can_open_evidence(id: String) -> bool:
	return _journey != null and _journey.active() and _journey.can_open(id)


func open_evidence(id: String) -> void:
	if can_open_evidence(id):
		_journey.open_item(id)


func arena() -> void:
	_flow.fight("arena_test", _flow.victory, PRACTICE_GUESTS, PRACTICE_FORMATIONS)


## 读档后续演，绝不重走战斗结算。无效的待续记录不能阻断探索和对话。
func resume_pending() -> bool:
	if _flow.in_battle:
		return false
	if _journey.active():
		return _journey.resume()
	if _inn.resume_pending() or _prologue.resume_pending():
		return true
	if _flow.state.currentSeason == "T1" and _first_act.resume_pending():
		return true
	_flow.state.erase("pendingStory")
	if _prologue.recover_required():
		return true
	return _flow.state.currentSeason == "T1" and _first_act.recover_required()
