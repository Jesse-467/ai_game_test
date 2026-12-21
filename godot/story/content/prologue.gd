extends RefCounted
## 剑鸣燕赵。每行依次为人物、神态、台词及可选演出音效。
## 聊天选项只存文案，剧情控制器绑定动作。文本中的具名占位由同一场景提供。

const LETTER := {
	"id": "T0_S01", "part": "LETTER",
	"lines": [
		["su_qingyi", "递过热茶·压低声音", "师父留下的密信我又细看了一遍——上面只说洛阳中常侍封谞、徐奉暗通太平道，若腊月前未归，便叫我们带半枚青铜剑符北上涿郡，寻师伯王越门下故交。", "SFX_FIRE_CRACKLE"],
		["protagonist", "接茶·手指摩挲剑柄", "师父退隐十余年，从未沾染朝堂是非。这次若非旧友性命相托，绝不会孤身进京。"],
	],
	"choices": [
		"无论牵扯的是太平道还是洛阳权贵，只要师父尚有一线生机，我都要把人找回来。",
		"师父叮嘱只寻王越旧部，绝口不提让我们进洛阳——师姐，他是不是还留了别的交代给你？",
	],
}
const VOW := ["su_qingyi", "微笑·释然", "我就知道你会这么说。傻师弟，真跟师父年轻时一样倔……放心，师姐陪你一起去。"]
const SECRET := ["su_qingyi", "指尖微滞·岔开话头", "……你眼力越发毒了。没什么，只是怕咱们初出茅庐吃亏罢了。"]
const FOOTSTEPS := ["su_qingyi", "侧耳听风·神色微凛", "先别急着动身。这间客栈今晚不大对劲——刚才门口踩雪声又重又杂，角落那桌布商身上还有股潮湿的符纸香灰味。咱们先在店里转转摸清底细，顺手把墙角师父留下的机簧行囊箱打开备好防身武学！", "SFX_FOOTSTEP_SNOW"]
const SU_ADVICE := {
	"id": "T0_S01", "part": "SU_ADVICE", "lines": [
		["su_qingyi", "关切", "外头风雪正紧，记得按 [C] 打开【武学行囊】精进招式或点亮经脉，也可跟【燕赵货郎】买几件称手兵器再战。"],
	],
}
const DEPART := {
	"id": "T0_S06", "part": "DEPART", "lines": [
		["su_qingyi", "肃然", "史阿师兄就要连夜赶回洛阳示警。师弟，咱们也动身沿常山、广宗追查暗司的下落吗？"],
	],
	"choices": ["动身南下，步入中平元年春", "暂留涿郡，整备行装"],
}

const WINE := {
	"id": "T0_S02", "part": "WINE", "lines": [
		["t0_poison_wine", "端来两碗烧刀子，自己另斟一壶", "雪夜寒重，小哥与姑娘赏脸喝碗热酒暖暖身子？"],
	],
}
const AMBUSH := {
	"id": "T0_S04", "part": "AMBUSH", "encounter": "t0_ambush", "prelude_ms": 480, "lines": [
		["ambush_scout", "狞笑·前跨一步", "迷神曼陀罗粉发作了吧？连剑都握不稳了——结【锋矢阵】，杀！"],
		["su_qingyi", "屏息运气", "师弟，提一口真气，别让他们堵住退路。"],
	],
}
const AMBUSH_REJECTED := {
	"id": "T0_S04", "part": "AMBUSH_REJECTED", "encounter": "t0_ambush", "prelude_ms": 480, "lines": [
		["ambush_scout", "扯下布商斗篷", "敬酒不吃，倒要来吃罚酒！弟兄们，摆开【锋矢阵】！"],
	],
}
const AMBUSH_DIRECT := {
	"id": "T0_S04", "part": "AMBUSH_DIRECT", "encounter": "t0_ambush", "prelude_ms": 480, "lines": [
		["ambush_scout", "冷笑·横剑拦路", "王越一脉的小辈果然沉不住气！既然急着出门送死，弟兄们——摆开【锋矢阵】，截杀！"],
		["su_qingyi", "拔剑戒备", "外头果然早有埋伏！师弟小心，他们已结成锋矢阵！"],
	],
}
const AMBUSH_RECOVERY := {
	"id": "T0_S04", "part": "AMBUSH_RECOVERY", "lines": [
		["innkeeper", "收起铜盆·满脸担忧", "醒醒！亏得你们退回了客栈，这一盆冷水总算没白泼。"],
		["su_qingyi", "扶住桌沿·恍然", "刚才那碗烧刀子绝不对劲，幸好老赵掌柜泼水惊醒了我们！外头那伙人早有预谋，咱们先在店里好好转转、整备妥当再出门。"],
	],
}
const AMBUSH_EXPOSED := {
	"id": "T0_S04", "part": "AMBUSH_EXPOSED", "encounter": "t0_ambush", "prelude_ms": 480, "lines": [
		["ambush_scout", "狞笑", "迷神酒发作了吧？"],
		["protagonist", "冷笑·反手拔剑", "那碗毒酒，早喂了客栈炭盆！"],
	],
}
const PEASANT := {
	"id": "T0_S04", "part": "PEASANT", "lines": [
		["young_peasant", "跪在雪地·紧攥半块硬麦饼", "俺叫王二牛，广宗庄稼汉，大旱交不起三倍口赋、饿死了老爹才被塞黄符充数……俺从没杀过人，求放俺回家看瞎眼老娘一眼！"],
		["su_qingyi", "收剑·轻叹", "他虎口全是锄地老茧，不是惯匪。"],
	],
	"choices": [
		"【仁心放生】丢掉黄布，拿些干粮回广宗吧，往后莫替人卖命。",
		"【铁血守法】既已从贼持刃袭人，岂能姑息？绑交涿郡县衙发落！",
	],
}
const MERCY := ["e_scout_2", "涕泪磕头", "恩公大恩俺记一辈子！回乡一定告诉俺同乡周大哥！"]
const DETAIN := ["e_scout_2", "面如死灰", "完了……进了县衙大牢，俺娘可怎么活啊……"]
const SHI := ["shi_a", "猩红披风掠雪落地·抱剑冷睨", "剑法尚可，勉强配得上燕赵二字。顾师叔在洛阳城外遭「玄衣暗司」伏击失踪，恩师命我星夜北上接应——马元义心腹「玄符道人」已追至东侧雪林，随我去截杀他！"]
const XUANFU := {
	"id": "T0_S06", "part": "XUANFU", "encounter": "t0_boss", "prelude_ms": 440, "lines": [
		["xuanfu_boss", "阴笑", "王越老儿的徒弟也敢趟浑水？拿你们三个小辈祭我太平道【五毒蚀骨】与【五雷天咒】！"],
		["shi_a", "冷哼·拔剑", "装神弄鬼的妖道，话太多了！摆阵——破他！"],
	],
}
const BLOOD_SCROLL := {
	"id": "T0_S06", "part": "BLOOD_SCROLL", "lines": [
		["protagonist", "展开染血黄帛", "「甲子年春二月，三十六方齐举，洛阳内应齐发！」"],
		["shi_a", "脸色骤变·翻身上马", "马元义把起事日期整整提前了一个月！我必须星夜奔回洛阳向恩师示警！你们顺着冀州常山、广宗追查暗司下落，莫死在半路上——洛阳城里，我还欠你一顿酒！"],
	],
}
