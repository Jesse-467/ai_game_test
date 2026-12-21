extends "res://direction/shots/vignettes/acting.gd"
## 宵禁与陈留 · 朝堂旧事、窥谈与雪中酒席。

static func record(t: Timeline, key: String, actors: Array[String]) -> void:
	match key:
		"T5_LU.0":
			# 先见卢植在朝堂上直斥董卓。下一拍才回到林昭收信的街头。
			t.show_actor(0, PLAYER, false)
			t.show_actor(0, "t5_household", false)
			_exchange(t, LU, "t5_dong")
			t.face(0, "t4_cai_yong", LU)
			t.pan(0, LU, 376)
		"T5_LU.1":
			for official: String in [LU, "t5_dong", "t4_cai_yong"]:
				t.show_actor(0, official, false)
			t.show_actor(0, PLAYER)
			t.show_actor(0, "t5_household")
			t.pan(0, "center", 362)
			_approach(t, "t5_household", PLAYER, 0.89, 1.09, 227)
			t.face(0, PLAYER, "t5_household")
			t.add(134, "prop", "t5_household", {"kind": "paper", "target": PLAYER, "durationMs": 445})
		"T5_LU.2":
			t.face(0, "t5_household", PLAYER)
		"T5_SOLDIER.0":
			t.add(0, "gesture", PLAYER, {"frame": 0, "durationMs": 260})
			t.face(0, ZHAO, GAO)
			t.face(0, "t5_mother", "t5_daughter")
			t.face(42, PLAYER, "t5_daughter")
			t.face(55, XIAO, GAO)
			_approach(t, "t5_daughter", PLAYER, 0.65, 1.03, 255, 72)
		"T5_SOLDIER.1":
			t.face(0, PLAYER, GAO)
			_bow(t, GAO, PLAYER, 82)
			_approach(t, "t5_mother", "t5_daughter", 0.75, 0.92, 325, 47)
			t.kneel(150, PLAYER)
		"T5_SOLDIER.2":
			t.kneel(0, PLAYER, false)
			t.kneel(0, GAO, false)
			_exchange(t, PLAYER, XIAO)
			_exchange(t, "t5_daughter", "t5_mother")
			t.kneel(32, "t5_mother", true, "crouch")
		"T5_MARK.0":
			_exchange(t, PLAYER, XIAO)
			t.kneel(49, XIAO, true, "crouch")
		"T5_CLIMB.0":
			_exchange(t, MO, XIAO)
			t.face(0, PLAYER, XIAO)
		"T5_TALK.0", "T5_TALK.1":
			_exchange(t, "t5_li_ru", "pei_wujiu")
			t.face(0, PLAYER, "t5_li_ru")
			t.face(0, XIAO, "pei_wujiu")
			t.kneel(0, PLAYER, true, "crouch")
			t.kneel(0, XIAO, true, "crouch")
		"T5_TALK.2":
			_exchange(t, PLAYER, XIAO)
			t.pan(0, PLAYER, 380)
		"T5_FLEE.0":
			t.face(0, XIAO, "t5_envoy")
		"T5_FLEE.1":
			_approach(t, "t5_envoy", PLAYER, 0.74, 1.21, 210)
			t.face(0, PLAYER, "t5_envoy")
		"T5_OLD_FRIEND.0", "T5_FEAST.0":
			_approach(t, CAO, PLAYER, 0.65)
		"T5_REUNION.0":
			_approach(t, CAO, PLAYER, 0.74, 0.93)
		"T5_SNOW.0":
			# 第二席与台本中的军议发言人同步，护送中的孟德仍穿破庙衣裳。
			var strategist: String = actors[1]
			t.face(0, MO, strategist)
			t.face(0, "t5_cao", strategist)
			t.pan(0, strategist, 409)
		"T5_FEAST.1":
			t.face(0, ZHAO, PLAYER)
			if XU in actors:
				t.face(0, XU, PLAYER)
		"T5_FEAST.2":
			_bow(t, PLAYER, CAO)
			_bow(t, ZHAO, CAO, 120)
			if XU in actors:
				t.face(0, XU, CAO)
