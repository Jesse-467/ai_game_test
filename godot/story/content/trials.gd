extends RefCounted
## 两场举证各有三次交锋。claim 为敌方狡辩，reply 为成功反驳，hint 为失误后的重试提示。

const GRANARY := {
	"id": "T1_S11", "prefix": "granary_trial_", "mistake": "FLAG_T1_GRANARY_MISS",
	"rebuttal": ["t1_dongming", "冷笑反驳", "你们总不能血口喷人吧！"],
	"cards": ["ev_cs_poison_arrow", "ev_gz_cook_testimony", "ev_gz_backgate_note", "ev_gz_wax_pot"],
	"rounds": [
		{
			"claim": ["t1_dongming", "冷笑抱臂", "全广宗大营除了墨衡这个墨家野人，还有谁做得出来带发条齿轮的定时猛火罐？铁证如山，你们还替他辩护什么！"],
			"accept": ["ev_gz_wax_pot"],
			"reply": ["protagonist", "高举拆开的铜底齿轮", "睁大眼看清！墨衡所属北宗只用顺时针三齿铜簧配松脂，而这罐子是逆时针双棘轮封中原蜜蜡——专供京城权贵的南宗叛徒手法！你连凶器底细都没搞清就急着栽赃！"],
			"hint": ["t1_moheng", "急得跺脚", "咱要驳的是谁做的机括！那东西底盖里有两枚逆向棘齿，拿出来给他看！"],
		},
		{
			"claim": ["t1_dongming", "额头见汗", "哼！就算这罐子不是墨衡亲手做的，也可能是他花钱买的！反正失火前我一直在中军核查军籍，从未靠近过三号粮仓半步，你们总不能血口喷人吧！"],
			"accept": ["ev_gz_cook_testimony"],
			"reply": ["protagonist", "直指董明战靴", "从未靠近？伙夫老孙亲眼见你傍晚提酒独自进了三号粮仓——{boots}"],
			"hint": ["su_qingyi", "低声提点", "要证明他就在三号仓，谁亲眼见他提了两坛酒进去？"],
		},
		{
			"claim": ["t1_dongming", "手按刀柄退后半步", "那、那是我去慰问守仓弟兄不小心蹭上的！这火分明是黄巾细作从外面翻墙扔进来的，跟我何干？！"],
			"accept": ["ev_gz_backgate_note"],
			"reply": ["protagonist", "亮出半截密条", "翻墙？后墙木栅插销是从里面被人提前抽掉的！密条上清清楚楚写着‘戌时三刻举青烟为号，接应纵火营’——你故意挑起抓捕墨衡的闹剧调走前门守兵，就是为了放黄巾纵火营从后门杀进来烧光北军十日军粮！"],
			"hint": ["t1_zhaoyun", "轻声提醒", "外人翻墙、内贼开门，后墙栅栏边的物证可以分出高下。"],
		},
	],
}
const BOOTS := "更巧的是，你左脚靴沿上到现在还沾着和猛火罐一模一样的黄色蜜蜡渣！要不要当众刮下来闻闻？"
const NO_BOOTS := "出来时靴底沾着黄蜡，还塞了十文钱给老孙。要请他出来亲口指认吗？"

const PRIEST := {
	"id": "T1_S21", "prefix": "priest_trial_", "mistake": "FLAG_T1_PRIEST_MISS",
	"rebuttal": ["t1_priest", "阴笑", "贫道侍奉大贤良师十年，岂怕尔等严刑逼供？"],
	"cards": ["ev_gz_wax_pot", "ev_gz_zuofeng_letter", "ev_cs_poison_arrow", "ev_gz_zhoucang_intel"],
	"rounds": [
		{
			"claim": ["t1_priest", "嘴角溢血仍阴笑死咬", "我们冀州义军用的是自家打的土箭，哪曾用过官府的军械？"],
			"accept": ["ev_cs_poison_arrow"],
			"reply": ["protagonist", "冷喝", "豫州颍川青柘木配刮花官印，再淬上与涿郡玄符道人同源的冰蟾五毒——冀州庄稼汉从哪弄来的官造毒箭？！"],
			"hint": ["t1_zhaoyun", "低声", "军械来源要看木纹，周老村长的伤可不是土箭造成的。"],
		},
		{
			"claim": ["t1_priest", "强辩", "广宗粮仓失火不过是天干物燥，何来纵火一说？"],
			"accept": ["ev_gz_wax_pot"],
			"reply": ["t1_moheng", "冷笑", "逆时针双棘轮封中原蜜蜡！那是专供朝堂权贵的墨家南宗叛徒手法！"],
			"hint": ["t1_moheng", "咬牙", "天干能烧出铜簧和蜜蜡？把咱从火场拾回来的家伙亮出来！"],
		},
		{
			"claim": ["t1_priest", "脸色剧变", "贫道自幼便在冀州，跟京里的监军、颍川的权贵有何干系？"],
			"accept": ["ev_gz_zuofeng_letter", "ev_gz_zhoucang_intel"],
			"reply": ["protagonist", "剑尖前压半寸", "{link}你怀里露出半角的云纹铁牌早出卖你了，你是「玄衣暗司」的人！"],
			"hint": ["su_qingyi", "神色一肃", "他的来历不能靠器物说清。拿出牵连颍川的军情或书信。"],
		},
	],
}
