extends RefCounted
## 调度层只持有本次场景的演员和落点。原地图坐标、可见条件和存档不被动作改写。

const Arrival = preload("res://direction/visuals/mounted_arrival.gd")
const Wardrobe = preload("res://art/wardrobe.gd")
const Ride = preload("res://direction/visuals/ride.gd")
const Ensemble = preload("res://direction/ensemble.gd")
const Footing = preload("res://direction/footing.gd")
const CastArt = preload("res://art/chapter_cast.gd")
const Engagements = preload("res://direction/engagements.gd")
const Blocking = preload("res://direction/stage_positions.gd")
const Actor = preload("res://direction/actor.gd")
const Layouts = preload("res://direction/layouts.gd")
const Motion = preload("res://art/animation_library.gd")
const Grid = preload("res://world/grid.gd")
const STATURE := {
	"player": Motion.ACTOR_HEIGHT, "t7_boy": 54.0, "t4_cai_girl": 56.0,
	"t5_mother": 63.0, "t5_daughter": 48.0,
	"t6_little_girl": 45.0, "t6_elder": 60.0, "t6_family": 64.0
}
const AXES := {
	"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN
}

var profile := ""
var speaker := "":
	set(value):
		speaker = value
		if profile == Ensemble.LISTEN and _world:
			_world.direction_hidden["@shadows"] = CastArt.identity({"id": value})
var origin := Vector2.ZERO
var actors := {}
var marks := {}
var props := {}
var _world
var _art
var _arrival: Arrival
var _axis := Vector2.ONE
var _aliases := {}
const ALIASES := {
	"t2_officer": "guard", "t2_brigand": "adversary", "road_scout": "adversary",
	"t5_riders": "adversary", "t4_hunter": "adversary", "t4_archer": "companion",
	"t2_iron_sword": "adversary", "t3_zhou": "companion",
	"t4_music_enemy": "adversary", "t6_spirit": "adversary", "t6_zhang": "adversary",
	"t6_guard": "adversary", "t7_gu": "companion", "t2_cao_cao": "companion",
	"t3_sun": "companion", "t4_shi_a": "adversary", "t7_pei": "adversary",
	"t5_general": "adversary", "t5_lord": "adversary", "t5_gaoshun": "adversary"
}


func _init(world, art, key: String, role: String, now: float, skin := "",
		company: Array[String] = [], styles: Dictionary = {}) -> void:
	_world = world
	_art = art
	profile = key
	speaker = role
	var player: Vector2 = world.hero.position
	if not company.is_empty():
		_company(company, styles, now)
		_cover()
		return
	if Engagements.has(key):
		_encounter(player, Engagements.scene(key), now)
		_cover()
		return
	var layout: Dictionary = Layouts.PLACES.get(key, {})
	if layout.is_empty():
		origin = player
		_nearby(role, skin)
		return
	var anchor: String = layout.anchor
	var point := _map_point(anchor, player)
	var player_mark := Vector2.ZERO
	var anchor_mark := Vector2.ZERO
	for line in layout.cast:
		if line[0] == "player":
			player_mark = Vector2(line[1], line[2])
		if line[0] == normalize(anchor):
			anchor_mark = Vector2(line[1], line[2])
	# 藏在场外的演员用登场落点定位，避免把镜头拉向尚未出现的角色。
	if layout.has("anchor_mark"):
		anchor_mark = layout.marks[layout.anchor_mark]
	if layout.get("bridge", false):
		origin = _bridge_center(point)
	else:
		_axis.x = -1.0 if player.x > point.x + 48.0 else 1.0
		origin = ((player - player_mark * _axis) + (point - anchor_mark * _axis)) * 0.5
	for tag in layout.get("marks", {}):
		marks[tag] = origin + layout.marks[tag] * _axis
	for line in layout.cast:
		var key_id: String = line[0]
		var texture_id: String = line[3] if line.size() > 3 else key_id
		var tall: float = line[4] if line.size() > 4 else 68.0
		var foot := origin + Vector2(line[1], line[2]) * _axis
		var actor := _spawn(key_id, texture_id, foot, tall)
		var face: float = line[5] if line.size() > 5 else (-1 if line[1] > 0 else 1)
		actor.facing = face * _axis.x
		actor.visible = line.size() < 7 or not line[6]
		if key_id == "player" and not layout.get("bridge", false):
			actor.pos = player
			if player.distance_to(foot) > 9:
				actor.travel(foot, {"durationMs": 235.0, "op": "actor_step"}, now)
	if layout.get("hide_anchor", true):
		_world.direction_hidden[anchor] = true
	_stage_extras(now)


func normalize(id: String) -> String:
	var key := speaker if id == "speaker" else id
	if actors.has(key):
		return key
	if _aliases.has(key):
		return _aliases[key]
	if actors.has("adversary") and ALIASES.has(key):
		return ALIASES[key]
	return Layouts.ROLES.get(key, key)


func vehicle_speaker(id: String) -> Vector2:
	if profile == Layouts.Road.CHARIOT and id == "t4_rider":
		return _world.driver_head()
	return Vector2.INF


func role(id: String) -> Actor:
	return actors.get(normalize(id))


func point(target: Variant, now: float) -> Vector2:
	if target is Vector2:
		return target
	if target is Vector2i:
		return Grid.middle(target)
	if target is Array and target.size() == 2:
		return Grid.at(int(target[0]), int(target[1]))
	var key := str(target)
	if key == "toast" and profile == Layouts.BANQUET:
		var guest := role("speaker")
		return origin.lerp(guest.pos, 0.18) if guest else origin
	if marks.has(key):
		return marks[key]
	var actor := role(key)
	if actor:
		return actor.foot(now)
	return origin


func _map_point(key: String, fallback: Vector2) -> Vector2:
	if key == "patrol":
		var closest := INF
		var point := fallback
		for guard in _world.watch.visible_guards:
			var spot: Vector2 = guard.pos
			if spot.distance_to(fallback) < closest:
				closest = spot.distance_to(fallback)
				point = spot
		return point
	var item: Dictionary = _world.actions.find(key)
	if not item.is_empty():
		return item.pos
	return fallback


## 赵云的交互点在桥东，表演站位则在桥心。直接从地图的桥面区域取中心。
func _bridge_center(near: Vector2) -> Vector2:
	var best := INF
	var center := near
	for rect: Rect2i in _world.district.bridges:
		var point := Grid.middle(rect.get_center())
		var distance := near.distance_squared_to(point)
		if distance < best:
			center = point
			best = distance
	return center


func _spawn(key: String, art_id: String, at: Vector2, height: float) -> Actor:
	var identity := CastArt.identity({"id": art_id})
	if identity in CastArt.Riders.START:
		height = Motion.ACTOR_HEIGHT * CastArt.Riders.METRES / Motion.HERO_METRES
	elif identity in CastArt.Troops.MOUNTED:
		height = 99.0
	var actor := Actor.new(key, art_id, at, height, _art)
	actor.costume(Wardrobe.outfit(profile, identity), _art.sheets)
	actor.wait_in_place(profile, _art.sheets)
	actors[key] = actor
	_world.direction_hidden[key] = true
	for alias in Layouts.ROLES:
		if Layouts.ROLES[alias] in [key, identity]:
			_world.direction_hidden[alias] = true
	return actor


func _company(company: Array[String], styles: Dictionary, now: float) -> void:
	var layout := Ensemble.new(_world, profile, company, styles)
	origin = layout.center
	marks.center = origin
	marks.merge(layout.marks)
	_aliases = layout.aliases
	for alias in _aliases:
		_world.direction_hidden[alias] = true
	for key: String in company:
		var tall: float = STATURE.get(key, 67.0)
		var actor := _spawn(key, layout.art[key], layout.at[key], tall)
		actor.face(origin)
		if profile == Ensemble.LISTEN and key in Ensemble.BEHIND_WINDOW:
			actor.visible = false
	if profile in Arrival.PROFILES and actors.has(Arrival.PROFILES[profile]):
		_arrival = Arrival.new(_world, _art, actors, profile, now)
	if profile == Layouts.Road.CROSS:
		var crossing := Ride.new(_world, now)
		props.ride = crossing
		marks.rider = crossing.start
		marks.far_bank = crossing.start.lerp(crossing.finish, 0.59)
		_world.direction_hidden["t5_zhangliao"] = true
	elif profile == Ensemble.LISTEN:
		_world.direction_hidden[Ensemble.WINDOW] = true
	elif profile == Layouts.BANQUET:
		_world.direction_hidden["t7_farewell_wine"] = true


func cue_line(beat: int, now: float) -> void:
	if _arrival:
		_arrival.line(beat, now)
	if profile == "T7_EMBRACE" and beat == 2 and _world.direction_flags.get("CLUE_T4_TOME", false):
		var elder := role("gu_chenzhou")
		if elder:
			elder.gesture(1, 970, now)


func _cover() -> void:
	var occupied := PackedVector2Array()
	for actor: Actor in actors.values():
		if actor.visible:
			occupied.append(actor.pos)
	_world.direction_hidden["@feet"] = occupied


func _encounter(player: Vector2, scene: Dictionary, now: float) -> void:
	var anchor: String = scene.anchor
	var point := _map_point(anchor, player)
	if point == player and _world.district.sites.has(anchor):
		var place := Grid.middle(_world.district.point(anchor))
		if place.distance_to(player) < Blocking.FILM_RADIUS:
			point = place
	var positions := Blocking.new(player, point, _world.navigation)
	origin = positions.center
	marks.center = origin
	_axis.x = -1 if positions.face.x < 0 else 1
	var lead := _spawn("player", "protagonist", player, Motion.ACTOR_HEIGHT)
	var opponent := _spawn("adversary", scene.enemy, positions.enemy, 86.0 if scene.enemy == "t2_tiger" else 74.0)
	lead.face(opponent.pos)
	opponent.face(lead.pos)
	_aliases[scene.enemy] = "adversary"
	if profile == "t4_shia_duel":
		_aliases.shi_a_perm = "adversary"
	var role_at_site: String = Engagements.SOURCE_ROLES.get(anchor, "adversary")
	if not role_at_site.is_empty():
		_aliases[anchor] = role_at_site
		_world.direction_hidden[anchor] = true
	_world.direction_hidden[scene.enemy] = true
	var friend := _companion(scene.friend)
	var ally := _spawn("companion", friend, positions.ally(), 68.0)
	ally.face(opponent.pos)
	_aliases[friend] = "companion"
	_world.direction_hidden[friend] = true
	if not scene.wing.is_empty():
		var guard_art: String = scene.wing
		if profile == "t3_guangzong_mercy" and _world.direction_flags.get("FLAG_T3_EXPOSED_FAKE_ORDER", false):
			guard_art = "t3_auxiliary_1"
		var wing := _spawn("guard", guard_art, positions.wing(true), 67.0)
		wing.face(player)
		_aliases[scene.wing] = "guard"
	if scene.enemy == "t2_tiger":
		var wolf := _spawn("hunter", "t2_wolf_2", positions.wing(false), 57.0)
		wolf.face(player)
	if profile in ["t6_side_han_vault", "t2_side_broken_sword", "t3_side_taishan_elder",
			"t6_side_sword_tomb", "t6_side_taiji_daoist"]:
		var spare: String = scene.wing
		_spawn("flank", spare, positions.wing(false), 67.0).face(player)
	if profile == "t5_gaoshun_clash":
		_roadside(positions)
	elif profile == "t5_boss_lubu_hold":
		var planner := "xu_shu" if _world.direction_flags.get("FLAG_XUSHU_FREE", false) else "shi_a_perm"
		_spawn("planner", planner, positions.take(player + positions.across * Grid.TILE * 1.43), 67.0).face(opponent.pos)
		_aliases[planner] = "planner"
	if profile == "t4_side_imperial_clinic":
		_spawn("doctor", "wu_pu", positions.take(player + positions.across * Grid.TILE * 1.35), 67.0).face(opponent.pos)
		_aliases.wu_pu = "doctor"
	elif profile == "t4_side_jingke_pavilion":
		_spawn("musician", "t4_blind", positions.take(origin - positions.across * Grid.TILE * 2.1), 65.0).face(player)
		_aliases.t4_blind = "musician"
	if profile == "t6_side_han_vault":
		for side in [-1, 1]:
			var edge := positions.take(opponent.pos + (positions.face * 1.4 + positions.across * side * 2.4) * Grid.TILE)
			_spawn("rear%d" % side, "iron_puppet", edge, 66.0).face(player)
	_witnesses(positions)
	if scene.enemy in CastArt.Riders.START:
		_cavalry(opponent, player, now)
	if profile == "t7_boss_zhueque_final":
		_last_defence(positions, friend)
	if profile == "t5_curfew_patrol":
		_world.direction_hidden.t5_riders = true
	if profile in ["t2_grass_patrol", "t5_curfew_patrol"]:
		_world.direction_hidden["patrol"] = true
	# 同一当事人在不同剧情点使用别名时，隐藏该角色在附近的日常立像。
	for site in _world.actions.points:
		if site.pos.distance_squared_to(origin) <= Blocking.FILM_RADIUS ** 2:
			var identity: String = CastArt.identity(site)
			if identity in [scene.enemy, friend]:
				_world.direction_hidden[site.id] = true


## 逆着实际来向找一小段无阻地面。河岸或拒马太近时收短马步，不让坐骑穿过障碍。
func _cavalry(rider: Actor, player: Vector2, now: float) -> void:
	var obstacle := PackedVector2Array()
	for actor: Actor in actors.values():
		if actor != rider:
			obstacle.append(actor.pos)
	var stop := rider.pos
	var axis := Vector2.RIGHT if stop.x >= player.x else Vector2.LEFT
	var approach := Footing.approach(_world.navigation, stop, stop + axis * Grid.TILE * 3.12,
		obstacle, 3.12, 0.0)
	var span := stop.distance_to(approach) / Grid.TILE
	if span < 0.36:
		return
	var leap := profile == "t5_boss_lubu_hold"
	rider.pos = approach
	rider.travel(stop, {"op": "actor_dash", "durationMs": 493.0 if leap else 321.0,
		"arc": minf(16.0 if leap else 5.0, span * 6.7)}, now)


## 被救者、旁证人与同行者可以在同一拍发声。按身份隐藏原图的同一人，保留证物。
func _witnesses(positions: Blocking) -> void:
	var company := Engagements.eyewitnesses(profile, _world.direction_flags)
	for i in company.size():
		var key := company[i]
		var identity := CastArt.identity({"id": key})
		var side := 1 if i % 2 == 0 else -1
		var foot := positions.player + (positions.across * side * (1.5 + float(i >> 1) * 1.4) \
			- positions.face * 1.21) * Grid.TILE
		if key in ["t2_messenger", "t2_father", "t3_envoy", "xu_shu"]:
			foot = positions.enemy - positions.across * Grid.TILE * 1.49
		for site in _world.actions.points:
			if site.get("isProp", false) or CastArt.identity(site) != identity:
				continue
			if site.pos.distance_squared_to(positions.player) <= Footing.RADIUS ** 2:
				foot = site.pos
				_aliases[site.id] = key
				_world.direction_hidden[site.id] = true
		if key == "gu_chenzhou":
			# 顾沉舟仍锁在地环边。不可把囚徒临时调到甬道或酒窖。
			foot = Grid.middle(_world.district.point("t7_master"))
			_aliases.t7_master = key
		var point := foot if key == "gu_chenzhou" else positions.take(foot)
		var actor := _spawn(key, identity, point, 67.0)
		actor.face(positions.enemy)
		if key in ["t2_father", "xu_shu", "gu_chenzhou"]:
			actor.kneeling = true
			actor.crouching = true


## 守城时并肩的是名册中的同行者。战斗上阵名单仍由布阵域独立决定。
func _last_defence(positions: Blocking, companion: String) -> void:
	var roster: PackedStringArray = _world.travelling_company()
	var front := role("adversary").pos
	var index := 0
	for id in roster:
		if id in ["protagonist", companion]:
			continue
		var row := index / 6
		var lane := 1.0 + float((index % 6) >> 1)
		var sign_x := 1.0 if index % 2 == 0 else -1.0
		var offset := Vector2(sign_x * (lane * 1.47 - row * 0.59), -0.97 - row * 1.85)
		var place := positions.take(positions.player + offset * Grid.TILE)
		var key := "reinforce" if id == "gao_shun_ally" else id
		var actor := _spawn(key, id, place, 69.0)
		actor.face(front)
		actor.drawn = true
		_aliases[id] = key
		index += 1


## 先看见三名抢掠者与母女，再听见赵云喝止。交手时只有高顺为对手。
func _roadside(positions: Blocking) -> void:
	var guard := role("guard")
	var house := positions.take(guard.pos + positions.across * Grid.TILE * 1.68)
	_spawn("mother", Ensemble.NEIGHBOURS.t5_mother, house, 63.0).face(guard.pos)
	var back := positions.take(house - positions.face * Grid.TILE * 1.28)
	_spawn("daughter", Ensemble.NEIGHBOURS.t5_daughter, back, 48.0).face(house)
	guard.face(house)
	_spawn("brigand", "s_2", positions.wing(false), 67.0).face(house)
	var rear := positions.take(guard.pos + positions.face * Grid.TILE * 1.48)
	_spawn("rearguard", "escort_guard_1", rear, 66.0).face(house)


func _companion(default_id: String) -> String:
	var flags: Dictionary = _world.direction_flags
	match profile:
		"t5_boss_lubu_hold":
			return "zhao_yun"
		"t3_boss_wancheng":
			if not flags.get("FLAG_T3_SUN_IN_RANKS", false):
				return "dian_wei"
		"t6_yangren_huaxiong":
			if not flags.get("FLAG_T6_SUN_IN_RANKS", false):
				return "mo_heng"
		"t6_side_taiji_daoist":
			return "zhao_yun" if flags.get("FLAG_ZHAOYUN_OATH", false) else "dian_wei"
		"t7_boss_zhueque_final":
			if flags.get("FLAG_T7_MASTER_AID", false):
				return "gu_chenzhou"
	return default_id


func _nearby(id: String, skin: String) -> void:
	_spawn("player", "protagonist", origin, Motion.ACTOR_HEIGHT)
	if normalize(id) == "player" or id.is_empty() or id == "narrator":
		return
	var at := _map_point(id, origin + Vector2(95, -22))
	var identity: String = CastArt.identity({"id": id, "skin": skin})
	var actor := _spawn(normalize(id), identity, at, 68)
	actor.face(origin)
	role("player").face(at)
	origin = origin.lerp(at, 0.5)


func _stage_extras(now: float) -> void:
	match profile:
		"t0_horse_thief":
			role("steed").tint = Color("b4d9ee")
			props.rein = true
		"arrival":
			role("e_scout_2").facing = -1
		"t1_guanyu_spar":
			props.annals = 0.0
		"village_gate":
			props.gate = true
		"t1_changshan_raid":
			for rank in range(3):
				for file in range(6):
					# 三列从东岸靠近桥头，脚点不落在河面上。
					var local := Vector2(3.2 + rank * 0.64, -3.2 + file * 0.71) * Grid.TILE
					var soldier := _spawn("crowd%d_%d" % [rank, file],
						["c_1", "road_scout_2", "c_2"][(rank + file) % 3], origin + local + Vector2.RIGHT * Grid.TILE * 0.67, 53)
					soldier.facing = -1
					soldier.depth_layer = -1
					soldier.tint = Color("cbb89f").darkened(0.07 * rank)
					soldier.travel(origin + local, {"durationMs": 1400 + file * 75, "op": "actor_step"}, now)
		"t1_camp_supply":
			props.rail = true
		"t1_zhoucang_spar":
			var freed: bool = _world.direction_flags.get("FLAG_T1_ZHOU_RESCUED_CIVILIANS", false)
			props.rope = not freed
			if freed:
				for civilian in ["mother", "elder", "refugee"]:
					role(civilian).visible = false
		"t1_boss_zhangliang":
			props.standard = not _world.direction_flags.get("FLAG_T1_SABOTAGE_FLAG", false)
		"t1_night_scout":
			_world.direction_hidden.patrol = true
		"general":
			role("mo_heng").visible = _world.direction_flags.get("FLAG_T1_MOHENG_JOINED", false)


func perform(cmd: Dictionary, now: float) -> void:
	var actor := role(cmd.actor)
	if not actor:
		return
	var target := point(cmd.get("target", cmd.get("targetPos", "center")), now)
	match cmd.op:
		"visibility":
			actor.visible = cmd.visible
		"actor_fade":
			actor.depart(now, cmd.durationMs)
		"actor_turn":
			actor.face(target)
		"actor_step":
			if cmd.has("toward") or cmd.has("away"):
				var other := role(cmd.get("toward", cmd.get("away", "")))
				if not other:
					return
				var start := actor.foot(now)
				var nearby := PackedVector2Array()
				for extra: Actor in actors.values():
					if extra.visible and extra != actor and extra != other:
						nearby.append(extra.pos)
				var goal := other.foot(now)
				var distance: float = cmd.get("tiles", 0.5)
				var gap: float = cmd.get("gap", 1.05)
				if cmd.has("away"):
					goal = start + goal.direction_to(start) * Grid.TILE * distance
					gap = 0.0
				target = Footing.approach(_world.navigation, start, goal, nearby, distance, gap)
				if target.is_equal_approx(start):
					return
			elif not cmd.has("target") and not cmd.has("targetPos"):
				var heading := Vector2(actor.facing, 0)
				var dir: Variant = cmd.get("dir", "forward")
				if dir is Vector2:
					heading = dir
				elif dir == "back":
					heading *= -1
				elif AXES.has(dir):
					heading = AXES[dir] * _axis
				target = actor.foot(now) + Actor.stride(heading, cmd.get("tiles", 0.5))
			actor.travel(target, cmd, now)
		"actor_dash":
			actor.travel(target, cmd, now)
		"actor_hop":
			actor.jump(cmd.get("height", 8.0), cmd.durationMs, now)
		"actor_draw_weapon":
			actor.drawn = true
			actor.kneeling = false
			actor.crouching = false
		"actor_kneel":
			if profile == "T7_EMBRACE" and actor.id == "gu_chenzhou" and not cmd.get("down", true):
				actor.costume(Wardrobe.FREED, _art.sheets)
			actor.kneeling = cmd.get("down", true)
			actor.crouching = actor.kneeling and cmd.get("stance", "") == "crouch"
		"gesture":
			actor.gesture(cmd.frame, cmd.durationMs, now)
		"actor_attack_fx":
			actor.launch(target, cmd, now)


func render(c: Control, camera, now: float) -> void:
	var order: Array = actors.values()
	order.sort_custom(func(a, b):
		if a.depth_layer != b.depth_layer:
			return a.depth_layer < b.depth_layer
		return a.foot(now).y < b.foot(now).y
	)
	for actor in order:
		if _arrival and actor == _arrival.rider and _arrival.paint(c, camera, now):
			continue
		actor.render(c, camera, now)
