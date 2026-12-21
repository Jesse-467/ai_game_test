@tool
extends RefCounted
## One codec for the content catalogue and portable saves. Godot JSON decodes
## numbers as floats, but cell indices, ranks and currency must stay integral.

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		push_warning("无法读取 %s 第 %d 行，%s" % [path, parser.get_error_line(), parser.get_error_message()])
		return {}
	if not parser.data is Dictionary:
		return {}
	return _restore_numbers(parser.data)


static func _restore_numbers(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			for key in value:
				value[key] = _restore_numbers(value[key])
		TYPE_ARRAY:
			for index in range(value.size()):
				value[index] = _restore_numbers(value[index])
		TYPE_FLOAT:
			if is_finite(value) and floor(value) == value and abs(value) < 9e15:
				return int(value)
	return value
