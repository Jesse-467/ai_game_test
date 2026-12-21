extends RefCounted
## 车马与演员同拍。鸿都门分「车到」和玩家选择后的「勒停」，陈留挥别可独立续读。
const Ride = preload("res://direction/visuals/ride.gd")
const Timeline = preload("res://direction/timeline.gd")
const CHARIOT := "T4_CHARIOT"
const HALT := "T4_HALT"
const CROSS := "T5_CAO_CROSS"
const LANYARD := "T5_ROPE"
const BLAST := "T5_EXPLOSION"
const IGNITION := 424


static func record(t: Timeline, step: Dictionary) -> void:
	match step.scene_part:
		CHARIOT:
			if step.beat == 0:
				t.pan(0, "avenue", 348)
				t.face(75, "player", "carriage")
				t.face(104, "t4_cai_yong", "carriage")
				t.face(159, "t4_cai_girl", "t4_cai_yong")
				t.hold(570)
			else:
				t.hop(22, "t4_cai_girl", 4.0)
				t.face(38, "t4_cai_yong", "t4_cai_girl")
		HALT:
			t.pan(0, "avenue", 230)
			t.add(0, "actor_step", "player", {"target": "intercept", "durationMs": 238, "turn": true})
			t.add(35, "actor_step", "t4_cai_yong", {"target": "shelter", "durationMs": 401, "turn": true})
			t.add(62, "actor_step", "t4_cai_girl", {"target": "eaves", "durationMs": 435, "turn": true})
			t.face(242, "player", "carriage")
			t.burst(288, "intercept", "dust", 330)
			t.shake(342, "medium")
			t.face(513, "t4_cai_girl", "player")
			t.face(523, "t4_cai_yong", "player")
			t.hold(640)
		LANYARD:
			t.face(0, "mo_heng", "fuse")
			t.kneel(40, "mo_heng", true, "crouch")
			t.face(78, "player", "breach")
		BLAST:
			t.face(0, "player", "breach")
			t.pan(0, "breach", 457)
			t.add(IGNITION, "collapse")
			t.sound(IGNITION, "SFX_THUNDER")
			t.burst(IGNITION, "breach", "wood", 673)
			t.burst(IGNITION + 52, "breach", "snow", 793)
			t.kneel(IGNITION + 111, "mo_heng", false)
			t.hold(IGNITION + 1230)
		CROSS:
			t.face(0, "player", "rider")
			t.pan(0, "rider", 272)
			t.sound(395, "distant_hoof")
			t.pan(557, "far_bank", 1040)
			t.hold(Ride.NAV_START + Ride.NAV_TIME)
