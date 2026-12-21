extends RefCounted
## 数据表沿用存档标识，玩家看到的年表与人物条目只显示游戏里的时节。

const CHAPTERS := {
	"T0": "序章", "T1": "黄巾初起", "T2": "颍川风云", "T3": "广宗之秋",
	"T4": "洛阳宫变", "T5": "虎狼入京", "T6": "酸枣会盟", "T7": "长安终章"
}

const PUBLIC_WORDING := {
	"★": "", "⚓": "", "Boss": "主将", "Buff": "增益", "Debuff": "减益",
	"双维：": "", "互斥：": "",
	"（后续章节）": "",
	"（远期预留）": "",
	"预留后续徐母免遭软禁的分岔接口": "日后或可救徐母脱险",
	"锁死关键前置": "结下善缘",
	"尊重历史主干不穿帮，可": "可",
	"隐藏队友": "隐世豪杰",
	"隐藏线": "暗线",
	"开局自带": "结伴同行",
	"~": "至"
}


static func text(raw: String) -> String:
	for token in CHAPTERS:
		raw = raw.replace(token, CHAPTERS[token])
	for token in PUBLIC_WORDING:
		raw = raw.replace(token, PUBLIC_WORDING[token])
	return raw
