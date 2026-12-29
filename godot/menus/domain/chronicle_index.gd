extends RefCounted
## 山河志只编入此行已经发生之事。分卷用取得时节，改命摘录沿用原条目。
const Seasons = preload("res://core/seasons.gd")
const MAJOR := "major"
const UNDATED := "undated"

var books := {}
var notes: Array[Dictionary] = []
var total := 0


func _init(db: Dictionary, state: Dictionary, atlas) -> void:
	var flags: Dictionary = state.worldFlags
	var events := {}
	var major: Array[Dictionary] = []
	for event in db.WORLD_FLAGS_META:
		if not flags.get(event.key, false) or atlas.compare_season(event.season, state.currentSeason) > 0:
			continue
		var season := _when(event, state.currentSeason, flags)
		var entry: Dictionary = event.duplicate()
		entry.date = "涿郡旧事" if season == UNDATED else atlas.era(season)
		if event.key in ["FLAG_GAOSHUN_BOND", "FLAG_CHANGAN_SAVED"]:
			entry.date = Seasons.current_era(state)
		if not events.has(season):
			events[season] = []
		events[season].append(entry)
		if event.get("major", false):
			major.append(entry)
		total += 1
	notes = _unfinished(db.get("MOMENT_HINTS", []), state.currentSeason, flags)
	for i in range(db.TIMELINE.size() - 1, -1, -1):
		var chapter: Dictionary = db.TIMELINE[i]
		var current: bool = chapter.id == state.currentSeason
		if not current and not events.has(chapter.id):
			continue
		var era: String = Seasons.current_era(state) if current else chapter.era
		_bind(chapter.id, title(chapter, flags), era, events.get(chapter.id, []))
	if events.has(UNDATED):
		_bind(UNDATED, "涿郡旧事", "时节未详", events[UNDATED])
	if not major.is_empty():
		_bind(MAJOR, "改命摘录", "诸卷合读", major)


static func title(chapter: Dictionary, flags: Dictionary) -> String:
	if chapter.has("titleFlag") and not flags.get(chapter.titleFlag, false):
		return chapter.openingTitle
	return chapter.title


func _bind(id: String, heading: String, date: String, entries: Array) -> void:
	var newest := entries.duplicate()
	newest.reverse()
	books[id] = {"heading": heading, "date": date, "entries": newest}


## 旧卷只记了办成某事，不能据此推断涿郡重访的季节。
static func _when(event: Dictionary, current: String, flags: Dictionary) -> String:
	if event.has("springFlag") and current != "T0":
		if not flags.has(event.springFlag):
			return UNDATED
		if flags[event.springFlag]:
			return "T1"
	return event.season


static func _unfinished(hints: Array, current: String, flags: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for clue in hints:
		if clue.season != current or flags.get(clue.key, false) or flags.get(clue.get("closed", ""), false):
			continue
		var seen := false
		for key in clue.get("flags", []):
			if flags.get(key, false):
				seen = true
				break
		if not seen:
			continue
		var text: String = clue.text
		for update in clue.get("updates", []):
			if flags.get(update.flag, false):
				text = update.text
		result.append({"title": clue.title, "text": text})
	return result
