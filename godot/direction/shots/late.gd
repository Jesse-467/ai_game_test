extends RefCounted
## 逐场演出只读取地点、发言拍号和已经发生的选择。胜负、奖励和入队由剧情层处理。
const Timeline = preload("res://direction/timeline.gd")
const Engagements = preload("res://direction/engagements.gd")
const HIDDEN := {
	"t2_side_broken_sword": true, "t3_side_taishan_elder": true,
	"t4_side_imperial_clinic": true, "t4_side_jingke_pavilion": true,
	"t6_side_taiji_daoist": true, "t6_side_sword_tomb": true, "t6_side_han_vault": true
}
const SUNRISE := ["adversary", "flank", "rear-1", "rear1", "guard"]


static func record(track: Timeline, step: Dictionary, flags: Dictionary, entering: bool) -> void:
	var id: String = step.get("encounter_id", "")
	var beat := int(step.get("beat", 0))
	if not Engagements.has(id):
		_calm(track, step)
		return
	var scene := Engagements.scene(id)
	if entering:
		track.face(0, "player", "adversary")
		track.face(0, "adversary", "player")
		track.pan(10, "center", 330)
		track.ready_pose(130, "player", "white")
	if id == "t5_gaoshun_clash" and step.get("scene_part", "") == "T5_IRON":
		_iron(track, beat)
		return
	if id in HIDDEN:
		_secrets(track, id, beat, flags)
		return
	if beat == 0:
		match id:
			"t2_changshe_road", "t3_taihang_rear", "t5_curfew_patrol", "t6_yangren_huaxiong":
				track.sound(0, "distant_hoof")
				track.burst(78, "adversary", "dust")
				track.emote(125, "companion", "!")
			"t2_boss_bocai":
				_fire_line(track, flags)
			"t2_grass_patrol", "t4_xiaoqi_alley", "t7_tingwei_jailbreak":
				track.ready_pose(34, "guard", "ember")
				track.emote(84, "adversary", "!")
			"t2_academy_spy", "t2_caocao_map", "t2_herb_hoarder":
				track.hop(0, "guard", 18)
				track.burst(120, "adversary", "leaves")
			"t2_dianwei_pursuit":
				if flags.get("FLAG_T2_TRAP_LOG", false):
					track.burst(70, "guard", "wood")
					track.sound(65, "SFX_WOOD_BREAK")
				if flags.get("FLAG_T2_TRAP_ROPE", false):
					track.kneel(169, "adversary", true, "crouch")
					track.burst(170, "adversary", "dust")
			"t2_tiger_hunt":
				track.sound(0, "forest_tiger")
				track.add(0, "gesture", "adversary", {"frame": 1, "durationMs": 660})
				track.burst(153, "adversary", "leaves")
				track.hop(183, "guard", 12)
			"t2_boss_yingchuan", "t4_mojia_rival", "t7_boss_peiwujiu_final":
				track.sound(32, "gate_chain")
				track.burst(121, "guard", "gold")
				track.formation(149, ["adversary", "guard"], scene.tint, "pillars", 775)
				if id == "t7_boss_peiwujiu_final" and flags.get("FLAG_T7_CELL_OPEN", false):
					track.pan(15, "gu_chenzhou", 409)
					track.face(48, "companion", "gu_chenzhou")
					track.hold(895)
			"t3_zuofeng_convoy":
				track.sound(0, "thunder_rain")
				if flags.get("FLAG_T3_CONVOY_ROCK", false):
					track.burst(120, "guard", "stone")
			"t3_guangzong_mercy":
				track.ready_pose(5, "companion", "red")
				track.burst(119, "companion", "dust")
			"t3_boss_wancheng", "t6_luoyang_fire":
				track.burst(0, "guard", "fire")
				track.sound(0, "beacon")
				track.add(1, "ambience", "", {"kind": "mist", "durationMs": 1250})
			"t4_xushu_rescue":
				track.sound(0, "gong")
				if flags.get("FLAG_T4_XUSHU_TRAPS_OFF", false):
					track.burst(150, "guard", "wood")
				else:
					track.attack(105, "guard", "center", "arrow_volley", 390, "red")
			"t4_taishici_beihai":
				track.ready_pose(15, "companion", "gold")
			"t4_boss_peiwujiu_1":
				track.burst(46, "adversary", "fire")
				track.add(80, "ambience", "", {"kind": "poison", "durationMs": 1210})
			"t5_boss_lubu_hold", "t5_zhangliao_duel":
				track.sound(0, "distant_hoof")
				track.add(0, "ambience", "", {"kind": "blizzard", "durationMs": 1700})
				var landing := 493 if id == "t5_boss_lubu_hold" else 321
				track.burst(landing, "adversary", "snow")
				track.ready_pose(landing + 30, "adversary", scene.tint)
				if id == "t5_boss_lubu_hold":
					track.shake(landing, "heavy")
					track.hold(635)
			"t6_yangren_gaoshun":
				track.formation(0, ["adversary", "guard"], "blue", "seal")
				track.sound(90, "SFX_HEAVY_STOMP")
			"t6_ganning_cameo":
				track.hop(0, "adversary", 24)
				track.sound(35, "SFX_TOKEN_CLICK")
				track.burst(151, "adversary", "leaves")
			"t7_boss_zhueque_final":
				var line := ["player", "companion"]
				if flags.get("FLAG_GAOSHUN_BOND", false):
					line.append("reinforce")
				track.formation(33, line, "gold", "pillars", 840)
				track.burst(121, "guard", "fire")
				track.shake(187, "heavy")
			_:
				track.ready_pose(92, "adversary", scene.tint)
	elif beat == 1:
		if id == "t7_boss_peiwujiu_final" and flags.get("FLAG_T7_CELL_OPEN", false):
			track.pan(0, "center", 483)
		track.face(14, "companion", "adversary")
		track.ready_pose(41, "companion", scene.tint)


static func _iron(t: Timeline, beat: int) -> void:
	match beat:
		0:
			t.face(0, "companion", "guard")
			t.face(10, "adversary", "guard")
			t.face(22, "player", "mother")
			t.kneel(45, "daughter", true, "crouch")
			t.emote(52, "mother", "!")
			t.ready_pose(84, "companion", "ice")
		1:
			# 刀弧与震动来自台本标签，同拍只绘制一次。
			t.spark(126, "guard", "ice")
			t.kneel(137, "guard", true, "crouch")
			t.freeze(140, 68)
			t.burst(165, "guard", "dust", 530)
			t.kneel(180, "brigand")
			t.kneel(223, "rearguard")
			t.add(240, "actor_fade", "guard", {"durationMs": 480})
			t.hold(705)
		2:
			t.face(0, "adversary", "player")
			t.pan(0, "center", 355)
			t.face(0, "player", "adversary")
			t.face(24, "companion", "adversary")
		3:
			t.kneel(65, "player")
			t.kneel(345, "player", false)
			t.ready_pose(386, "adversary", "blue")


## 台本只描述出招效果。交锋前斩违纪士卒这一击需指向他本人。
static func cues(step: Dictionary) -> Variant:
	if step.get("scene_part", "") != "T5_IRON" or int(step.get("beat", 0)) != 1:
		return step.director
	var commands: Array = step.director.duplicate(true)
	for cmd in commands:
		if cmd.get("op", "") == "actor_attack_fx":
			cmd.target = "guard"
		elif cmd.get("op", "") == "camera_shake":
			cmd.atMs = 132
	return commands


static func _fire_line(t: Timeline, flags: Dictionary) -> void:
	var keys := ["FLAG_T2_FIRE_WEST", "FLAG_T2_FIRE_MIDDLE", "FLAG_T2_FIRE_EAST"]
	var targets := ["guard", "center", "adversary"]
	for i in 3:
		if flags.get(keys[i], false):
			t.burst(i * 129, targets[i], "fire")
			t.sound(i * 129, "beacon")
			if i == 2:
				t.flash(321, "ember", 0.28)
				t.shake(333, "heavy")


static func _secrets(t: Timeline, encounter: String, beat: int, flags: Dictionary) -> void:
	match encounter:
		"t2_side_broken_sword":
			if beat == 0:
				t.add(0, "ambience", "", {"kind": "mist", "durationMs": 1650})
				t.sound(33, "brook_distant")
			elif beat == 2:
				t.burst(0, "adversary", "stone")
				t.sound(0, "SFX_HEAVY_STOMP")
				t.formation(97, ["adversary"], "gold", "seal", 850)
			elif beat == 3:
				t.formation(0, ["guard", "adversary", "flank"], "ice", "pillars")
		"t3_side_taishan_elder":
			if beat == 0:
				t.burst(0, "adversary", "stone")
				t.formation(100, ["adversary"], "gold")
				t.emote(130, "companion", "!")
			elif beat == 2:
				t.burst(0, "guard", "dust")
				t.burst(115, "flank", "dust")
				t.sound(150, "gate_chain")
		"t4_side_imperial_clinic":
			if beat == 0:
				t.hop(0, "adversary", 23)
				t.burst(120, "adversary", "wood")
			elif beat == 1:
				t.ready_pose(0, "companion", "jade")
			elif beat == 2:
				t.attack(0, "adversary", "doctor", "arrow_volley", 360, "purple", {"deflect": true})
				t.attack(40, "companion", "center", "arrow_volley", 320, "white")
				t.spark(195, "center")
				t.freeze(199)
		"t4_side_jingke_pavilion":
			if beat == 0:
				t.hop(0, "adversary", 32)
				t.burst(147, "guard", "leaves")
			elif beat == 1:
				t.formation(0, ["musician", "player", "companion"], "gold", "seal")
				t.burst(138, "musician", "gold")
			elif beat == 2:
				t.ready_pose(7, "player", "white")
				t.ready_pose(74, "companion", "ice")
		"t6_side_taiji_daoist":
			if beat == 0:
				t.add(0, "ambience", "", {"kind": "leaves", "durationMs": 1600})
				t.burst(132, "adversary", "leaves")
			elif beat == 1:
				var spear: bool = flags.get("FLAG_ZHAOYUN_OATH", false)
				t.attack(0, "companion", "adversary", "spear_thrust" if spear else "slash_arc", 341,
					"ice" if spear else "gold")
				t.formation(153, ["adversary"], "white", "taiji", 785)
				t.spark(175, "adversary")
			elif beat == 2:
				t.burst(9, "companion", "dust")
				t.hop(28, "companion", 7)
				t.add(28, "actor_step", "companion", {"away":"adversary", "tiles":1.12, "durationMs":312})
			elif beat == 4:
				t.formation(6, ["guard", "adversary", "flank"], "gold", "taiji", 970)
		"t6_side_sword_tomb":
			if beat == 0:
				t.add(0, "ambience", "", {"kind": "mist", "durationMs": 1450})
				t.burst(31, "adversary", "stone")
				t.formation(96, ["adversary"], "ice", "pillars")
			elif beat == 2:
				for actor in ["flank", "guard"]:
					t.hop(0, actor, 32.0)
					t.attack(110, actor, "center", "slash_arc", 360, "gold")
		"t6_side_han_vault":
			if beat == 0:
				t.formation(0, SUNRISE, "gold", "pillars", 1100)
				for i in SUNRISE.size():
					t.burst(i * 105, SUNRISE[i], "fire", 485)
				t.hold(770)
			elif beat == 2:
				t.sound(0, "gong")
				t.formation(40, SUNRISE, "red", "seal")


static func _calm(t: Timeline, step: Dictionary) -> void:
	var source: String = step.get("scene_part", "")
	if int(step.get("beat", 0)) != 0:
		return
	match source:
		"T4_ODE", "T4_DOCTOR_THANKS", "T2_SWORD_PRIZE", "T3_WALL_PRIZE", "T6_SOUL_PRIZE", "T6_TAI_PRIZE", "T6_BANNER":
			t.spark(99, "player", "gold")


static func engage(t: Timeline, id: String) -> String:
	var scene := Engagements.scene(id)
	var hue: String = scene.tint
	var weapon: String = scene.weapon
	if weapon == "wave":
		t.formation(0, ["adversary"], hue, "taiji" if id == "t6_side_taiji_daoist" else "seal", 470)
		t.burst(86, "center", "stone" if id == "t3_side_taishan_elder" else "leaves")
	elif weapon == "claw":
		t.add(0, "gesture", "adversary", {"frame": 2, "durationMs": 155})
		t.hop(74, "adversary", 14)
		t.attack(87, "adversary", "player", weapon, 332, hue)
	elif weapon == "halberd":
		t.attack(8, "adversary", "center", weapon, 462, hue)
		t.burst(164, "center", "snow")
	else:
		t.attack(12, "adversary", "center", weapon, 380, hue)
	t.attack(39, "player", "center", "slash_arc", 366, "white")
	t.ready_pose(90, "companion", "gold")
	return hue
