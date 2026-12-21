extends RefCounted
## 阵图与战阵共用造诣换算。输入原始阵图和最高阵法造诣，返回独立副本。
const Benefits = preload("res://core/benefits.gd")
const FIXED_BONUSES := ["startQi", "qiRegen", "speedFlat", "startShield"]
const LABELS := {
	"atkPct": "外功", "armorPen": "破甲", "dmgReduce": "减伤", "regenPct": "每轮回血",
	"speedFlat": "轻功", "critRate": "会心", "startQi": "开局真气", "qiRegen": "每轮回气",
	"startShield": "开局护盾"
}


static func amplify(form: Dictionary, art: int, config: Dictionary) -> Dictionary:
	if form.is_empty():
		return {}
	var scale: float = 1.0 + (art / float(config.artStep)) * config.bonusPerStep
	var active := form.duplicate(true)
	active.resonanceArt = art
	active.resonancePct = roundi(scale * 100)
	for key in form.bonuses:
		if key not in FIXED_BONUSES:
			active.bonuses[key] = _round_bonus(form.bonuses[key] * scale)
	return active


## 原始阵图可查基础阵效，传入共鸣后的阵图则显示实际生效值。
static func describe(form: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in form.get("bonuses", {}):
		if not LABELS.has(key):
			continue
		var value := str(int(form.bonuses[key])) if key in FIXED_BONUSES else Benefits.percent(form.bonuses[key])
		parts.append("%s +%s" % [LABELS[key], value])
	return "    ".join(parts)


## 与原阵法表 Number(value.toFixed(3)) 保持一致。直接乘以 1000 可能把
## 略小于半数的浮点数舍为恰好一半。这种情况下用 1024 − 16 − 8 计算残差，
## 让乘法只移动二进制小数点，避免先舍入一次后再决定千分位。
static func _round_bonus(value: float) -> float:
	var scaled := value * 1000.0
	if scaled - floorf(scaled) == 0.5 and value * 1024.0 - scaled - value * 16.0 < value * 8.0:
		return floorf(scaled) / 1000.0
	return roundf(scaled) / 1000.0
