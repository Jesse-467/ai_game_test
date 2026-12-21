extends RefCounted
## 指令只携带人物标识。每次操作重新取得当前存档中的队友，避免变更离队角色或数据模板。

static func find(state: Dictionary, id: String) -> Dictionary:
	for member in state.party:
		if member.id == id:
			return member
	return {}
