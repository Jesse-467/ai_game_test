extends "res://direction/shots/vignettes/acting.gd"
## 酸枣、阳人与洛阳 · 军粮、医棚、三证与辞别。

static func record(t: Timeline, key: String, actors: Array[String], flags: Dictionary) -> void:
	match key:
		"T6_LISTEN.0", "T6_LISTEN.1":
			_exchange(t, "t6_yuan_shao", "t6_zhang_miao")
			t.face(0, ZHAO, "t6_yuan_shao")
		"T6_LISTEN.2":
			_exchange(t, PLAYER, ZHAO)
		"T6_CAO.0":
			_exchange(t, CAO, "t6_yuan_shao")
			t.face(0, "t6_zhang_miao", CAO)
			t.face(0, ZHAO, CAO)
			t.add(0, "gesture", CAO, {"frame": 0, "durationMs": 315})
		"T6_CAO.1":
			_exchange(t, CAO, PLAYER)
			t.add(62, "prop", CAO, {"kind": "paper", "target": PLAYER, "durationMs": 394})
		"T6_SIGN_HINT.0", "T6_COST_HINT.0":
			_exchange(t, PLAYER, ZHAO if key == "T6_SIGN_HINT.0" else MO)
			t.face(0, MERCHANT, PLAYER)
		"T6_RECOVER_GRAIN.0":
			_exchange(t, PLAYER, MERCHANT)
			t.face(0, ZHAO, MERCHANT)
			t.face(0, MO, MERCHANT)
			t.add(40, "gesture", PLAYER, {"frame": 0, "durationMs": 325})
		"T6_DELIVER_GRAIN.0":
			_exchange(t, PLAYER, SUN)
		"T6_WENTAI.0":
			_approach(t, SUN, PLAYER, 0.68, 1.07)
			t.face(0, ZHAO, SUN)
			if flags.get("FLAG_T6_GRAIN_DELIVERED", false):
				# 确认交粮后才递交割书。单独驰援时不凭空出现军粮。
				t.add(115, "prop", PLAYER, {"kind": "paper", "target": SUN, "durationMs": 405})
		"T6_WENTAI.1":
			t.face(0, PLAYER, SUN)
		"T6_ALARM.0", "T6_ASSAULT.0":
			# 孙坚在问如何接战，不在这里展示战中席位或预选分支。
			_exchange(t, SUN, PLAYER)
			t.face(0, ZHAO, SUN)
			t.add(62, "gesture", SUN, {"frame": 0, "durationMs": 375})
		"T6_HOLDOUT.0":
			# 当时若在阵外策应，此刻才走近会合。华雄已退场，不随军报再出镜。
			if not flags.get("FLAG_T6_SUN_IN_RANKS", false):
				_approach(t, SUN, PLAYER, 0.81, 1.12, 325)
			t.face(0, ZHAO, SUN)
		"T6_HOLDOUT.1":
			_exchange(t, ZHAO, PLAYER)
			t.face(0, SUN, ZHAO)
		"T6_MERCY.0":
			t.kneel(0, GAO, true, "crouch")
			t.kneel(0, "t6_veteran", true, "crouch")
			t.face(0, SU, "t6_veteran")
			t.face(0, WU, "t6_veteran")
		"T6_WRAP.0":
			t.kneel(0, "t6_veteran", true, "crouch")
			_approach(t, WU, "t6_veteran", 0.5)
			t.kneel(76, SU, true, "crouch")
		"T6_PROMISE.0":
			t.kneel(0, GAO)
			t.kneel(0, "t6_veteran", true, "crouch")
			t.face(0, SU, "t6_veteran")
			t.face(0, WU, "t6_veteran")
		"T6_PROMISE.1":
			t.kneel(0, GAO, false)
			_bow(t, GAO, PLAYER, 165)
			t.pan(52, GAO, 410)
		"T6_RUBBLE.0":
			t.face(0, PLAYER, MO)
			t.face(0, WU, SU)
		"T6_RUBBLE.1":
			t.kneel(0, SU, true, "crouch")
			_approach(t, PLAYER, SU, 0.64, 1.0, 275)
		"T6_SHELTER_CHILD.0":
			# 两组一起到时，吴普陪老人候在一旁。安置母女之后再接下一位。
			_exchange(t, SU, SHELTER_CHILD)
			t.face(0, PLAYER, SHELTER_MOTHER)
			t.face(0, SHELTER_MOTHER, SHELTER_CHILD)
			_approach(t, SU, SHELTER_CHILD, 0.55, 0.91, 172)
			t.kneel(175, SU, true, "crouch")
			if SHELTER_ELDER in actors:
				_exchange(t, WU, SHELTER_ELDER)
		"T6_SHELTER_ELDER.0":
			_exchange(t, WU, SHELTER_ELDER)
			t.face(0, PLAYER, SHELTER_ELDER)
			_approach(t, WU, SHELTER_ELDER, 0.62, 1.03, 352)
			t.pan(24, SHELTER_ELDER, 425)
		"T6_BOOKS.0":
			var helper := XU if XU in actors else PLAYER
			_exchange(t, MO, helper)
			_approach(t, helper, MO, 0.52)
		"T6_REFUGEES.0":
			_bow(t, "t6_survivor", SU)
			t.face(0, SU, "t6_survivor")
			if SHELTER_ELDER in actors:
				_approach(t, SHELTER_ELDER, "t6_survivor", 0.46, 1.14, 470)
		"T6_REFUGEES.1":
			_exchange(t, PLAYER, ZHAO)
		"T6_JADE_SEAL.0", "T6_SOUTH.0":
			_exchange(t, SUN, PLAYER)
			t.face(0, SU, SUN)
		"T6_JADE_SEAL.1":
			t.face(0, MO, PLAYER)
		"T6_NO_WARNING.0":
			_exchange(t, SU, PLAYER)
		"T6_REPLY_1.0", "T6_REPLY_2.0":
			_exchange(t, PLAYER, SUN)
			if XU in actors:
				t.face(0, XU, SUN)
		"T6_REPLY_3.0":
			_exchange(t, SU, SUN)
		"T6_REPLY_3.1":
			_bow(t, SUN, PLAYER, 110)
			if XU in actors:
				t.face(0, XU, SUN)
		"T6_REPLY_3.2":
			t.kneel(0, SUN, false)
			_approach(t, WU, SUN, 0.65)
			t.face(30, SUN, WU)
		"T6_FIRELIGHT.0":
			_approach(t, PLAYER, ZHAO, 0.53, 1.18, 495)
			t.kneel(0, ZHAO, true, "crouch")
			t.kneel(495, PLAYER, true, "crouch")
		"T6_FIRELIGHT.1":
			t.pan(0, ZHAO, 610)
		"T6_FIRELIGHT.2":
			t.face(0, ZHAO, "center")
		"T6_FIRELIGHT.3":
			_exchange(t, PLAYER, ZHAO)
			t.pan(0, "center", 560)
		"T6_CHOICE.0", "T6_OATH.0", "T6_FAREWELL.0":
			# 新句可独立重挂。两条去留分支均从火边对坐接上，问句不预演结果。
			_exchange(t, PLAYER, ZHAO)
			t.kneel(0, PLAYER, true, "crouch")
			t.kneel(0, ZHAO, true, "crouch")
		"T6_OATH.1":
			t.kneel(0, ZHAO, false)
			t.add(28, "gesture", ZHAO, {"frame": 0, "durationMs": 450})
			t.burst(84, ZHAO, "dust", 330)
			t.kneel(145, PLAYER, false)
		"T6_FAREWELL.1":
			t.kneel(0, ZHAO, false)
			_approach(t, PLAYER, ZHAO, 0.36, 1.03, 265)
			t.add(75, "prop", ZHAO, {"kind": "scroll", "target": PLAYER, "durationMs": 370})
			_bow(t, ZHAO, PLAYER, 215)
			t.kneel(290, PLAYER)
		"T6_GAN_AFTER.0":
			_approach(t, "t6_ganning", PLAYER, 0.43, 1.1, 278)
			_bow(t, PLAYER, "t6_ganning", 142)
		"T6_SOUL_PRIZE.0":
			_sword_farewell(t)
		"T6_BANNER.0":
			_guard_salute(t, XU if XU in actors else SHI)


## 先散去残魂，再把金芒引到林昭的剑锋。守阵的两道剑影止于战斗，不参加传剑。
static func _sword_farewell(t: Timeline) -> void:
	_exchange(t, SWORD_SPIRIT, PLAYER)
	t.spark(36, SWORD_SPIRIT)
	t.add(68, "actor_fade", SWORD_SPIRIT, {"durationMs": 390})
	t.spark(229, "center")
	t.pan(243, PLAYER, 397)
	t.add(368, "gesture", PLAYER, {"frame": 0, "durationMs": 240})
	t.spark(408, PLAYER)
	t.kneel(615, PLAYER)


## 沿用本场阵灵将和四具古兵傀的实有身份。选择展开阵图之后才由剧情发放阵法成长。
static func _guard_salute(t: Timeline, reader: String) -> void:
	t.face(0, reader, HAN_GUARD)
	t.face(0, MO, HAN_GUARD)
	for id: String in [HAN_GUARD] + HAN_FILES:
		t.face(0, id, PLAYER)
		t.kneel(40, id)
		t.add(192, "actor_fade", id, {"durationMs": 435})
	t.add(163, "ambience", "", {"kind": "mist", "durationMs": 590})
	t.sound(624, "SFX_CHEST_CLICK")
	t.pan(625, MO, 361)
	t.spark(647, MO)
	t.face(655, PLAYER, MO)
	t.face(655, reader, MO)
