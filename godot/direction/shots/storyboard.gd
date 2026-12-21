extends RefCounted
## 只把台本转换成镜头指令，不决定剧情与战斗胜负。

const Road = preload("res://direction/shots/road.gd")
const Vignettes = preload("res://direction/shots/vignettes.gd")
const Late = preload("res://direction/shots/late.gd")
const Timeline = preload("res://direction/timeline.gd")
const Prologue = preload("res://direction/shots/prologue.gd")
const Village = preload("res://direction/shots/village.gd")
const Camp = preload("res://direction/shots/camp.gd")


static func plan(step: Dictionary, flags: Dictionary, entering: bool, staged: bool) -> Timeline:
	var track := Timeline.new()
	if entering:
		track.pan(0, "center", 381)
		track.hold(195)
	var scene: String = step.get("scene_id", "")
	if scene.begins_with("T0_"):
		Prologue.record(track, step)
	elif scene.begins_with("T1_"):
		if int(scene.right(2)) <= 6:
			Village.record(track, step)
		else:
			Camp.record(track, step, flags)
	elif staged:
		if step.scene_part in [Road.CHARIOT, Road.HALT, Road.CROSS, Road.LANYARD, Road.BLAST]:
			Road.record(track, step)
		elif step.scene_part == "T7_TABLE":
			_supper(track, step)
		else:
			Vignettes.record(track, step, flags, entering)
	elif scene.left(2) in ["T2", "T3", "T4", "T5", "T6", "T7"]:
		Late.record(track, step, flags, entering)
	if step.has("director"):
		var start := Road.IGNITION if step.get("scene_part", "") == Road.BLAST else 0
		track.include(Late.cues(step), start)
	track.hold(step.get("prelude_ms", 0))
	return track


## 饯行宴的发言顺序来自实际同行者。全景留出长桌，发言时只作轻微移镜。
static func _supper(t: Timeline, step: Dictionary) -> void:
	var first := int(step.beat) == 0
	t.pan(0, "center" if first else "toast", 445)
	t.face(45, "speaker", "center")
	t.add(80, "gesture", "speaker", {"frame": 0, "durationMs": 370})
	if not first:
		t.face(0, "player", "speaker")
	t.hold(205)


## 未单列分镜的和平互动，仅对明确的线索反馈使用克制的画面提示。
static func ambient(step: Dictionary) -> bool:
	return step.get("stage_key", "") in [
		"T1_S04.ARROW_POISON.0", "T1_S04.TREATMENT.0", "T1_S05.REPAIRED.0",
		"T1_S08.WRENCH.0", "T1_S10.POT.2", "T1_S10.COOK.2", "T1_S13.PATIENT.0"
	]


static func detail(track: Timeline, step: Dictionary) -> void:
	match step.stage_key:
		"T1_S04.ARROW_POISON.0", "T1_S04.TREATMENT.0", "T1_S13.PATIENT.0":
			track.emote(0, "speaker", "💡")
			track.shake(33)
			track.spark(41, "speaker")
		"T1_S05.REPAIRED.0", "T1_S08.WRENCH.0":
			track.emote(0, "speaker", "💡")
		"T1_S10.POT.2":
			track.emote(0, "speaker", "💢")
			track.hop(22, "speaker")
			track.shake(146, "medium")
		"T1_S10.COOK.2":
			track.emote(0, "speaker", "💦")
