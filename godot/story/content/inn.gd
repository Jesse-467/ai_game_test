extends RefCounted
## 涿郡的客栈、学舍与两场切磋。学舍日常只供闲谈，不参与主线进度。

const Bulletin = preload("res://core/county_bulletin.gd")
const TUTOR := {
	"id": "ZHUOJUN_ACADEMY", "part": "TUTOR", "lines": [
		["academy_tutor", "放下竹简·抬手请坐", "少侠请坐。是想听听孩子们的功课，还是想翻翻案上这卷《山河志》？"],
	],
	"choices": ["请教先生，学舍里平日怎样读书？", "翻阅《山河志》", "向先生告辞"],
}
const WINTER_LESSON := {
	"id": "ZHUOJUN_ACADEMY", "part": "WINTER", "lines": [
		["academy_tutor", "指着炉边的席子", "天冷，孩子们一进门，手指僵得握不住笔。我便叫他们围炉背书。等背完昨日那几行，手也暖了，正好提笔。"],
	],
}
const SPRING_LESSON := {
	"id": "ZHUOJUN_ACADEMY", "part": "SPRING", "lines": [
		["academy_tutor", "理齐案上的简牍", "开春了，有的孩子清早得帮家里下田。先到的替他们磨好墨，晚来的念一遍昨日的书，大伙儿听听漏了哪个字。"],
	],
}

const WINTER_OFFICE := {
	"id": "ZHUOJUN_OFFICE", "part": "WINTER", "lines": [
		["zhuo_clerk", "把一束木简挪到炉边", "从北乡送来的簿子，雪水把字都洇开了。好在送簿的里正还没走，坐下暖暖手，咱们逐户再念一遍。"],
	],
}
const SPRING_OFFICE := {
	"id": "ZHUOJUN_OFFICE", "part": "SPRING", "lines": [
		["zhuo_clerk", "搁笔听了听院里的动静", "这几日来寻亲的多。有人一时说不清家人去处，听见隔壁一声乡音，倒在廊下认出了故人。"],
	],
}
const WINTER_NOTICE := {
	"id": "ZHUOJUN_OFFICE", "part": "WINTER_NOTICE", "lines": [
		["narrator", Bulletin.TITLE, Bulletin.WINTER],
	],
}
const SPRING_NOTICE := {
	"id": "ZHUOJUN_OFFICE", "part": "SPRING_NOTICE", "lines": [
		["narrator", Bulletin.TITLE, Bulletin.SPRING],
	],
}

const WINTER := {
	"id": "T0_S02", "part": "WINTER", "lines": [
		["innkeeper", "擦拭酒坛·压低嗓门", "今年这光和六年冬冷得邪乎，冀州巨鹿那边整天传什么‘苍天已死，黄天当立’，我看明年开春天下就要大乱喽！"],
		["innkeeper", "赞叹", "不过咱涿郡也不缺真好汉！前两日集市上刘家后生跟河东长髯客关云长、杀猪的张屠户喝得烂醉结义，乱世里准能闯出名堂！"],
		["innkeeper", "忽想起一事·焦急", "刚买的一匹青骢马在后院马厩不知被哪个天杀的牵走了，求少侠帮忙瞧瞧！"],
	],
	"choices": ["交给我，先去马厩察看", "还有要事，稍后再来"],
}
const HORSE := {
	"id": "T0_S02", "part": "HORSE", "encounter": "t0_horse_thief", "prelude_ms": 340, "lines": [
		["t0_horse_thief", "松开缰绳·猛然转身", "哪来的多事小子，找死！"],
		["protagonist", "横剑挡路", "把马留下。"],
	],
}
const RETURN_HORSE := {
	"id": "T0_S02", "part": "RETURN_HORSE", "lines": [
		["innkeeper", "喜出望外", "这马左耳朵有道缺口，果然是老汉那匹！拿些盘缠和止血散吧，走夜路备得着。"],
		["innkeeper", "压低嗓门", "听官驿的人说，近来涿县东门守兵轮换，总有生面孔赶在交班时出城。东头雪林可得小心些。"],
	],
}
const SPRING := {
	"id": "T1_S07", "part": "SPRING", "lines": [
		["innkeeper", "唏嘘", "唉，果不其然真打起来了！刘玄德正招集乡勇去援救幽冀，方才关、张二位大汉还在店外官道歇脚呢！"],
	],
}

const LOCK_STEPS := [
	{
		"id": "T0_S02", "part": "LOCK_1", "lines": [
			["protagonist", "细察燕尾机簧", "师父手记里有句口诀——「西移三寸，中缝闻声，孤鸿回首」。箱盖上的暗扣该怎么拨？"],
		],
		"choices": ["右推暗扣三寸", "左拨暗扣三寸", "按住不动"],
	},
	{
		"id": "T0_S02", "part": "LOCK_2", "lines": [
			["protagonist", "屏息听声", "第一道簧松了。接着是「中缝闻声」……"],
		],
		"choices": ["轻叩箱底中缝", "重击箱盖", "拉开两侧提环"],
	},
	{
		"id": "T0_S02", "part": "LOCK_3", "lines": [
			["su_qingyi", "指向箱底", "最后一句「孤鸿回首」，那道凹槽的形状你可认得？"],
		],
		"choices": ["把剑穗穿入孔中", "以剑尖拨开暗槽", "嵌入半枚青铜孤鸿符旋转"],
	},
]
const LOCK_ANSWERS := [1, 0, 2]
const LOCK_HINTS := ["燕赵有日落西山之说，西在左。", "应当轻叩箱底那道中缝。", "孤鸿正是师父的名号，试试他的剑符！"]
const CHEST := {
	"id": "T0_S02", "part": "CHEST", "lines": [
		["su_qingyi", "惊喜", "太好了，我的《寒霜点穴指》手札果然在这里！这门指法能隔空直点后排要穴。", "arrayActivate"],
		["protagonist", "俯身去捡夹层里飘落的半张残纸", "「羽林旧事已久，切莫令昭儿入洛……」"],
		["su_qingyi", "神色骤变·抢先折起残纸", "不过是师父早年练字的废纸罢了！"],
	],
}
const DAOIST := {
	"id": "T0_S03", "part": "DAOIST", "encounter": "t0_daoist_duel", "lines": [
		["daoist_wanderer", "抿酒·打量林昭", "行步落脚沉稳无声，双肩微垂却暗藏锋芒——这不是燕赵王越一脉的剑步么？"],
		["protagonist", "抱拳行礼", "前辈好眼力。晚辈林昭，敢问前辈道号？"],
		["daoist_wanderer", "抚须轻笑·推盏", "山野散人，法号早就忘在云游路上了，叫我一声青衣道人便是。难得在这{weather}撞见王越门下的后生，方才瞧你眉宇间隐有煞气，怕是很快就要遇上硬茬子。"],
		["daoist_wanderer", "抬手一引·笑意渐深", "江湖厮杀可不是直来直去蛮砍，重在阵法进退与见微知著。贫道闲着也是闲着，不妨摆个【三才守阵】替你喂几招——若能破了此阵，压箱底的破阵掌法与阵图便一并相赠，如何？"],
	],
	"choices": ["【接受切磋】请道长赐教！", "容我先整备一番，稍后再来讨教"],
}
const DAOIST_AFTER := {
	"id": "T0_S03", "part": "DAOIST_AFTER", "lines": [
		["daoist_wanderer", "抚掌·欣慰", "痛快！《惊鸿震退掌》、《三才守阵图》与贫道这卷《太平吐纳残篇》便归你了。震退掌极耗真气，日后遇上带【岿然不动】的铁甲悍将可推不动，行走江湖眼力与内息皆不可偏废！"],
	],
}

const GUAN := {
	"id": "T1_S07", "part": "GUAN", "encounter": "t1_guanyu_spar", "lines": [
		["innkeeper", "探头指着草棚低笑", "少侠快瞧！那蹲着给新兵系草鞋的是刘玄德，翻《春秋》的红脸大汉是关云长，端海碗豪饮的是张翼德——三人刚拉起五百幽州义勇要去讨贼呢！"],
		["t1_liubei", "拍尘起身温厚拱手，目光在白袍赵云身上停顿片刻", "备不过涿郡织席贩履之辈，听闻诸位在常山孤身守桥救护一村老小，实乃燕赵真豪杰！"],
		["t1_zhaoyun", "见刘备亲手替乡勇分饼系鞋，神色动容还礼", "一路见惯郡县官吏闻贼先逃，今日得见刘公爱民气象，大慰平生！"],
		["t1_liubei", "含笑轻握赵云手腕", "子龙将军胸怀仁义！备今日兵微将寡，只盼他日天下未定，你我尚有并肩之期！"],
		["zf_1", "大步跨出搓手大笑", "大哥客套够啦！林少侠、赵小哥，俺跟二哥憋在营里骨头都要生锈了——敢不敢在官道空地摆开九宫阵跟俺俩比划比划？点到为止！"],
	],
	"choices": ["立刻应战，领教刀枪绝艺", "先整备经脉，稍后再战"],
}
const GUAN_AFTER := {
	"id": "T1_S07", "part": "GUAN_AFTER", "lines": [
		["gy_1", "收刀抱拳·神色郑重", "好阵法，好剑意！关某这式《春秋青龙斩》刀意相赠——乱世方兴，来日疆场之上，盼与诸位并肩讨贼！"],
	],
}
