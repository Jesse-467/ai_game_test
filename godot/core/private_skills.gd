extends RefCounted
## 私传招式的资格只从人物本身与已保存的修习记录读取，供武学册和存档校验共用。
const SHI_EARLY_ART := "sweep_wind"
## 只列台本和数值分册明定专属者。个人初悟、参与助战或传下秘籍都不自动等同于独占。
const EXCLUSIVE := {"qingnang_salvation": "su_qingyi"}


static func can_carry(skill_id: String, actor_id: String) -> bool:
	return not EXCLUSIVE.has(skill_id) or EXCLUSIVE[skill_id] == actor_id


static func available(state: Dictionary, template: Dictionary) -> Array:
	var owned: Array = []
	for id in template.get("equippedSkills", []):
		if can_carry(id, template.get("id", "")):
			owned.append(id)
	if template.get("id") == "shi_a_perm" and shi_early_rank(state) > 1 and SHI_EARLY_ART not in owned:
		owned.append(SHI_EARLY_ART)
	return owned


## 涿郡时期唯有史阿能精进这门随身武学。尚未练过的旧招不随洛阳的新剑法自动授予。
static func shi_early_rank(state: Dictionary) -> int:
	return int(state.get("skillLevels", {}).get(SHI_EARLY_ART, 1))
