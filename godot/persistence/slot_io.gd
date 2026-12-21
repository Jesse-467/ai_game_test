extends RefCounted
## 读入只用 JSON，不加载对象。写出仅允许存档目录内的主卷、备份和四个固定传承槽。
## 先写同目录临时文件，刷新并回读比对字节，全部完成后才替换目标。

const HEIRLOOMS := {
	"guhong": "user://legacy.guhong.json", "qingnang": "user://legacy.qingnang.json",
	"qunxiong": "user://legacy.qunxiong.json", "canyang": "user://legacy.canyang.json"
}
const MAIN := "user://campaign.json"
const BACKUP := "user://campaign.backup.json"
const MAX_BYTES := 1048576

var error := ""
var protected_file := false


func read(path: String) -> Dictionary:
	error = ""
	protected_file = false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		error = "存档文件暂时无法打开，请确认文件存在且可读。"
		protected_file = true
		return {}
	var size := file.get_length()
	if size <= 0 or size > MAX_BYTES:
		file.close()
		error = "存档文件为空。" if size <= 0 else "存档文件超过 1 MB，无法读取。"
		protected_file = size > MAX_BYTES
		return {}
	var bytes := file.get_buffer(size)
	file.close()
	if bytes.size() != size:
		error = "未能读取完整存档，请稍后重试。"
		protected_file = true
		return {}
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK:
		error = "存档文件第 %d 行格式有误。" % parser.get_error_line()
		return {}
	if not parser.data is Dictionary or parser.data.is_empty():
		error = "未找到可用的《汉末游侠传》存档。"
		return {}
	return parser.data


func replace(path: String, record: Dictionary) -> bool:
	error = ""
	var folder := DirAccess.open("user://")
	var target := path.get_file()
	if (path not in [MAIN, BACKUP] and path not in HEIRLOOMS.values()) or folder == null or folder.is_link(target):
		error = "本地存档目录无法写入。"
		return false
	var temp := "%s.%d.%d.tmp" % [target, OS.get_process_id(), Time.get_ticks_usec()]
	if folder.file_exists(temp) or folder.is_link(temp):
		error = "存档暂存文件已占用，请稍后重试。"
		return false
	var data := JSON.stringify(record, "", true, true).to_utf8_buffer()
	if not _write_exact("user://" + temp, data):
		if folder.file_exists(temp):
			folder.remove(temp)
		error = "存档写入未完成，请检查磁盘空间和目录权限。"
		return false
	var renamed := folder.rename(temp, target)
	if renamed != OK:
		folder.remove(temp)
		error = "无法替换 %s（%s）。" % [target, error_string(renamed)]
		return false
	return true


static func _write_exact(path: String, data: PackedByteArray) -> bool:
	if data.is_empty() or data.size() > MAX_BYTES:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_buffer(data)
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	if not ok:
		return false
	var check_file := FileAccess.open(path, FileAccess.READ)
	if check_file == null:
		return false
	var same := check_file.get_length() == data.size() and check_file.get_buffer(data.size()) == data
	check_file.close()
	return same


## 留存无法解析的主档。只有明确的保存操作才会触发写入。
func retain_damaged_main() -> bool:
	var folder := DirAccess.open("user://")
	var name := MAIN.get_file()
	var copy_name := "campaign.damaged.%d.%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	if folder == null or folder.is_link(name) or folder.file_exists(copy_name) or folder.is_link(copy_name):
		error = "无法保留原存档，已取消本次写入。"
		return false
	# copy 的底层会直接打开源文件与目标文件，明确指定两端的存档目录。
	if DirAccess.copy_absolute(MAIN, "user://" + copy_name) != OK:
		error = "无法保留原存档，已取消本次写入。"
		return false
	return true
