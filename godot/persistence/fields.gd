extends RefCounted
const Limits = preload("res://core/limits.gd")
## 每次解码使用独立实例。类型出错时记录首个原因，并返回可安全读取的占位值。
## 上层只允许整份有效的结果进入游戏，绝不把错误字段回填到玩家当前进度。

var error := ""


func reject(message: String) -> void:
	if error.is_empty():
		error = message


func number(value: Variant, low: float, high: float, field: String) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		var n := float(value)
		if is_finite(n) and n >= low and n <= high:
			return n
	reject("存档中的%s数值有误。" % field)
	return low


func integer(value: Variant, low: int, high: int, field: String) -> int:
	var n := number(value, low, high, field)
	if n != floorf(n):
		reject("存档中的%s应为整数。" % field)
	return int(n)


func record(value: Variant, field: String) -> Dictionary:
	if not value is Dictionary:
		reject("存档中的%s格式有误。" % field)
		return {}
	# 点号赋值新增的字典键可能是 StringName，JSON 读回后则是 String。
	# 按实际键读取值，复制到纯字符串键的新字典，统一校验和摘要输入。
	var result := {}
	for raw_key in value:
		var key := identifier(raw_key, field)
		if key.is_empty() or result.has(key):
			reject("存档中的%s字段缺失或重复。" % field)
			return {}
		result[key] = value[raw_key]
	return result


func identifier(value: Variant, field: String) -> String:
	if value is String or value is StringName:
		return String(value)
	reject("存档中的%s名称有误。" % field)
	return ""


func array(value: Variant, maximum: int, field: String) -> Array:
	if value is Array and value.size() <= maximum:
		return value
	reject("存档中的%s条目有误。" % field)
	return []


func ids(value: Variant, catalogue: Dictionary, field: String, allow_repeats: bool = false) -> Array:
	var result: Array = []
	var limit := Limits.INVENTORY if allow_repeats else catalogue.size()
	for raw_id in array(value, limit, field):
		var id := identifier(raw_id, field)
		if not catalogue.has(id):
			reject("存档中有无法识别的%s。" % field)
			return []
		if not allow_repeats and result.has(id):
			reject("存档中的%s有重复记录。" % field)
			return []
		result.append(id)
	return result


func switches(value: Variant, prefix: String, field: String, limit: int = 256) -> Dictionary:
	var input := record(value, field)
	if input.size() > limit:
		reject("存档中的%s条目过多。" % field)
		return {}
	for key in input:
		if not input[key] is bool:
			reject("存档中的%s格式有误。" % field)
			return {}
		var wrong_prefix: bool = not prefix.is_empty() and not key.begins_with(prefix)
		if key.length() > 96 or wrong_prefix or not key.is_valid_ascii_identifier():
			reject("存档中的%s条目有误。" % field)
			return {}
	return input
