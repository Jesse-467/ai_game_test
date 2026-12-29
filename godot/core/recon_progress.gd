extends RefCounted
## 只读本次可用的筹备路线。剧情提示、布阵与失利建议均从同一组有效旗标计数。
static func summarize(source: Dictionary, flags: Dictionary) -> Dictionary:
	var recon: Dictionary = source.get("recon", {})
	var needs: Dictionary = recon.get("requires", {})
	var eligible: Array = []
	var completed := 0
	for key in recon.get("flags", []):
		if needs.has(key) and not flags.get(needs[key], false):
			continue
		eligible.append(key)
		if flags.get(key, false):
			completed += 1
	return {"options": eligible, "count": completed, "total": eligible.size()}
