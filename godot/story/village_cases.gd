extends RefCounted
## 毒箭双点搜证和麦种案线索逐步出现。追踪每一步均是地图物件的真实交互。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Lines = preload("res://story/content/village.gd")
const SOURCE := "arrow_source"
const POISON := "arrow_poison"
const RETRY_POISON := "arrow_poison_retry"
const CURE := "elder_treatment"
const AFTER_CURE := "elder_healed"
const WHEEL := "wheel_repaired"
const CONFESSION := "temple_confession"
const MEDICINE_REQUIRED := 25
const TRACKS := {
	"t1_footprint": ["CLUE_CS_FOOTPRINT", "林昭　脚印极深，至少两个大汉扛着重物往东南走。"],
	"t1_thread": ["CLUE_CS_THREAD", "赵云　是村里装麦种特有的红线麻袋！就在前头！"],
	"t1_wheat": ["CLUE_CS_WHEAT", "苏清漪　麦粒一路漏进前面那座破土庙里了！"],
}

var _flow: Flow


func _init(flow: Flow) -> void:
	_flow = flow


func interact(id: String) -> void:
	if TRACKS.has(id):
		var trace: Array = TRACKS[id]
		_flow.discover(trace[0], trace[1])
		return
	match id:
		"t1_injured_elder":
			_elder()
		"t1_perilla":
			if _flow.medicine("su_qingyi") >= 20:
				_flow.mark("CLUE_CS_GOLD_HERB")
				_flow.toast("师姐额外辨出一株【金疮草】。")
			_flow.discover("CLUE_CS_PERILLA", "苏清漪　叶背泛紫，这是退毒紫苏。")
		"t1_arrow":
			_flow.discover("CLUE_CS_BROKEN_ARROW", "林昭　箭杆暗青细纹，尾部有刀刮痕迹，箭头渗出青黑冰寒的黏液。")
		"chest_waterwheel":
			_flow.offer(Lines.WHEEL, [_inspect_wedge])
		"t1_seed_thief":
			var battle := _flow.fight.bind("t1_changshan_bandits", _won_temple)
			_flow.offer(Lines.TEMPLE, [battle, _intimidate])


func _elder() -> void:
	if _flow.has_flag("FLAG_T1_HEALED_ELDER"):
		_flow.bubble("周伯　多亏苏女侠这手银针，老汉才又能站起身来。")
	elif _flow.has_flag("FLAG_T1_ARROW_DEDUCED"):
		_flow.save(CURE)
		resume_pending()
	elif not _flow.has_flag("FLAG_T1_ELDER_CASE"):
		_flow.talk(Lines.ELDER, _open_case, {"request": _needed()})
	else:
		_open_case()


func _needed() -> String:
	var arrow := _flow.has_flag("CLUE_CS_BROKEN_ARROW")
	var herb := _flow.has_flag("CLUE_CS_PERILLA")
	if arrow:
		return Lines.READY_TO_TREAT if herb else Lines.NEED_HERB
	return Lines.NEED_ARROW if herb else Lines.NEED_BOTH


func _open_case() -> void:
	_flow.mark("FLAG_T1_ELDER_CASE")
	if not _flow.has_flag("CLUE_CS_BROKEN_ARROW"):
		_flow.save()
		_flow.toast("去清溪木桥，从焦木桩上拔出昨夜残箭。")
	elif not _flow.has_flag("CLUE_CS_PERILLA"):
		_flow.save()
		_flow.toast("去村西青囊庐旁的药圃采摘紫苏。")
	else:
		_flow.save(SOURCE)
		resume_pending()


func _wrong_wood() -> void:
	if _flow.pending != SOURCE:
		return
	_flow.mark("FLAG_T1_ARROW_MISS")
	_flow.save(SOURCE)
	_flow.toast("赵云摇头道，不对，这箭簇打磨极精良！")
	resume_pending()


func _inspect_poison() -> void:
	if _flow.pending == SOURCE:
		_flow.save(POISON)
		resume_pending()


func _wrong_poison() -> void:
	if _flow.pending not in [POISON, RETRY_POISON]:
		return
	_flow.mark("FLAG_T1_ARROW_MISS")
	_flow.save(RETRY_POISON)
	_flow.toast("苏清漪摇头道，蛇毒不会让人脉象寒涩如冰。")
	resume_pending()


func _deduced() -> void:
	if _flow.pending not in [POISON, RETRY_POISON] or _flow.has_flag("FLAG_T1_ARROW_DEDUCED"):
		return
	_flow.mark("FLAG_T1_ARROW_DEDUCED")
	if not _flow.has_flag("FLAG_T1_ARROW_MISS"):
		var state := _flow.state
		var hero := _flow.member("protagonist")
		hero.attrs["int"] += 2
		state.exp += 35
		_flow.mark("FLAG_T1_ARROW_PERFECT")
		_flow.toast("【明察秋毫】查明毒箭来历，林昭悟性 +2，修为 +35。")
	_flow.save(CURE)
	resume_pending()


func _heal_elder() -> void:
	if _flow.pending != CURE:
		return
	if _flow.medicine("su_qingyi") < MEDICINE_REQUIRED:
		_flow.save()
		_flow.toast("医术不足，先精进医术再来施针。")
		return
	var su := _flow.member("su_qingyi")
	su.arts.medical += 5
	Rewards.bond(su, 10)
	var state := _flow.state
	state.inventory.append("herbal_pouch")
	_flow.mark("FLAG_T1_HEALED_ELDER")
	_flow.save(AFTER_CURE)
	resume_pending()


func _inspect_wedge() -> void:
	_flow.offer(Lines.WEDGE, [_repair])


func _repair() -> void:
	if _flow.has_flag("CLUE_CS_WEDGE"):
		return
	_flow.mark("CLUE_CS_WEDGE")
	var hero := _flow.member("protagonist")
	hero.arts.mechanism += 5
	var opened: Dictionary = _flow.state.openedChests
	opened.chest_waterwheel = true
	_flow.save(WHEEL)
	resume_pending()


func _intimidate() -> void:
	_flow.talk(Lines.THREAT, _confession)


func _confession() -> void:
	_flow.save(CONFESSION)
	resume_pending()


func _won_temple(encounter: Dictionary, growth: Array) -> void:
	_flow.victory(encounter, growth, CONFESSION)
	resume_pending()


func _wheat_returned() -> void:
	if _flow.pending != CONFESSION:
		return
	_flow.mark("CLUE_CS_BLACK_CLOAK")
	var state := _flow.state
	state.inventory.append("iron_bracer")
	state.exp += 45
	Rewards.bond(_flow.member("zhao_yun"), 5)
	_flow.save()
	_flow.toast("春麦物归原主，获【精铁护腕】，修为 +45、赵云羁绊 +5。", true)


func resume_pending() -> bool:
	match _flow.pending:
		SOURCE:
			_flow.offer(Lines.ARROW_SOURCE, [_wrong_wood, _inspect_poison])
		POISON:
			_flow.offer(Lines.ARROW_POISON, [_deduced, _wrong_poison])
		RETRY_POISON:
			_flow.reoffer(Lines.ARROW_POISON, [_deduced, _wrong_poison])
		CURE:
			_flow.offer(Lines.TREATMENT, [_heal_elder], {"medicine": _flow.medicine("su_qingyi")})
		AFTER_CURE:
			_flow.aftermath(Lines.HEALED, "查实官造毒箭，获【百草青囊】。苏清漪医术 +5、羁绊 +10！", true)
		WHEEL:
			_flow.aftermath(Lines.REPAIRED, "水车复转，机关 +5。沿东南泥地寻找草鞋印。", true)
		CONFESSION:
			_flow.talk(Lines.CONFESSION, _wheat_returned)
		_:
			return false
	return true
