extends RefCounted
## 对应分镜规范第 4 节。单位为逻辑格，区域相对各地图实体的格坐标定义。
## 负 x 是西、负 y 是北。半开矩形的宽高包含落点，投影与镜头不参与判定。

const PROXIMITY_RADIUS := {
	"t0_horse_thief": 4.0,
	"xuanfu_boss": 4.5,
	"t1_seed_thief": 3.5,
	"t1_courier": 4.0,
}
const TRIGGER_ZONE := {
	"t1_child": Rect2i(-5, -2, 8, 5),
	"t1_tiezhu": Rect2i(-3, -2, 7, 5),
	# 赵云在桥东，桥西入口位于其西侧四格。再往西五格即接管。
	"t1_zhaoyun": Rect2i(-9, 0, 11, 3),
	"yellow_gate_clerk": Rect2i(-5, -3, 7, 5),
	"t1_dongming": Rect2i(-5, -3, 8, 5),
	"t1_quack": Rect2i(-2, -1, 4, 3),
	"t1_zhoucang": Rect2i(-3, -3, 7, 7),
	"t1_zhangliang": Rect2i(-5, -5, 11, 11),
}
const AUTO_ON_ENTER := {
	"ambush_scout": Rect2i(-1, 0, 5, 3),
}
const VISION_CONE := ["t1_night_scout", "night_watch_1", "night_watch_2"]

# 对应一次战斗的最近场景。仅在玩家离开触发区后允许下一次进入。
const RETRY_AT := {
	"t0_horse_thief": "t0_horse_thief",
	"t0_ambush": "ambush_scout",
	"t0_boss": "xuanfu_boss",
	"t1_road_scouts": "t1_child",
	"t1_changshan_raid": "t1_zhaoyun",
	"t1_changshan_bandits": "t1_seed_thief",
	"t1_camp_supply": "t1_dongming",
	"t1_zuofeng_escort": "t1_courier",
	"t1_zhoucang_spar": "t1_zhoucang",
	"t1_boss_zhangliang": "t1_zhangliang",
}

# 走近仅提示，取证由按键或点击完成。提示不揭示尚未查验的内容。
const CLUE_HINTS := {
	"t0_bridle": "林昭　马槽旁落着一截缰绳，过去看看。",
	"t0_hoof": "林昭　西墙外留着几行新鲜蹄印。",
	"t0_ash": "苏清漪　师弟，雪地里有些细碎的黄纸。",
	"t0_black_arrow": "史阿　树干上钉着什么？",
	"t1_footprint": "林昭　溪岸的泥地像是被人踩过。",
	"t1_thread": "赵云　竹篱上挂着一抹红色。",
	"t1_wheat": "苏清漪　泥路上有东西洒落。",
	"t1_rag": "赵云　芦苇断了，底下还挂着布条。",
	"t1_smoke": "林昭　前头的灌木后面像是有烟。",
}
