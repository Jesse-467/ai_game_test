extends Node3D
## Unified HD-2D 3D world stage inside SubViewport("District").
## Owns CameraRig3D, Environment3D, Terrain3D, Architecture3D, and Actors3D.

const Procession = preload("res://world/view3d/procession/procession.gd")
const Beacons = preload("res://world/view3d/beacons/beacons.gd")
const SceneWeather = preload("res://world/scene_weather.gd")
const Contraptions = preload("res://world/view3d/contraptions/contraptions.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Sightline = preload("res://world/view3d/sightline.gd")
const PointerRay = preload("res://world/view3d/pointer_ray.gd")
const District = preload("res://world/district.gd")
const Traveler = preload("res://world/traveler.gd")
const Night = preload("res://world/night_watch.gd")
const Life = preload("res://world/life.gd")
const Library = preload("res://art/art_library.gd")
const Objects = preload("res://world/view/objects.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const CameraRig3D = preload("res://world/view3d/camera_rig3d.gd")
const Environment3D = preload("res://world/view3d/environment3d.gd")
const Terrain3D = preload("res://world/view3d/terrain3d.gd")
const Architecture3D = preload("res://world/view3d/architecture3d.gd")
const Actors3D = preload("res://world/view3d/actors3d.gd")

const WHEEL_KEY := "chest_waterwheel"

var camera: CameraRig3D
var environment: Environment3D
var terrain: Terrain3D
var architecture: Architecture3D
var actors: Actors3D
var contraptions := Contraptions.new()
var procession := Procession.new()
var beacons := Beacons.new()

var weather := ""
var _sightline := Sightline.new()
var _probe := PointerRay.new()
var _mats := Materials.new()
var _state: Dictionary = {}


func _init() -> void:
	name = "WorldStage3D"
	camera = CameraRig3D.new()
	camera.name = "CameraRig3D"
	environment = Environment3D.new()
	environment.name = "Environment3D"
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	architecture = Architecture3D.new()
	architecture.name = "Architecture3D"
	actors = Actors3D.new()
	actors.name = "Actors3D"
	contraptions.name = "Contraptions"
	beacons.name = "Beacons"
	procession.name = "CourtProcession"
	for child in [environment, terrain, architecture, contraptions, beacons, procession, actors, camera]:
		add_child(child)


func configure(district: District, hero: Traveler, art: Library,
		state: Dictionary, watch: Night) -> void:
	_state = state
	Space.bake(district)
	camera.district = district
	weather = SceneWeather.resolve(district, state.worldFlags)
	environment.configure(district, weather)
	terrain.build(district, _mats)
	architecture.build(district, _mats, art)
	contraptions.build(district, _mats)
	contraptions.sync(state.worldFlags)
	beacons.build(district, _mats)
	beacons.sync(state.worldFlags)
	procession.build(district, _mats, art)
	procession.sync(state.worldFlags)
	_sightline.prepare(architecture, terrain, contraptions, beacons)
	actors.configure(district, hero, art, _mats, state, watch)
	camera.make_current()


func cue(part: String) -> void:
	if part == "T5_BRIDGE_FALL":
		terrain.release_deck()
		return
	contraptions.cue(part)
	procession.cue(part)
	_sightline.invalidate()


func prop_caption(id: String, foot: Vector2) -> Vector2:
	var model: String = camera.district.site_models.get(id, id)
	var spot := _sightline.crown(model, Space.to_3d(foot))
	if not spot.is_finite() or camera.is_position_behind(spot):
		return Vector2.INF
	return camera.unproject_position(spot + Vector3.UP * 0.17)


func pointer(at: Vector2) -> PointerRay:
	_probe.cast(camera, at)
	actors.sample_figures(_probe)
	return _probe


func hit_prop(actor: Dictionary, ray: PointerRay) -> Variant:
	if actor.has("portal"):
		if actor.leaving:
			# 院内南门没有门板，只接收位于可通行门槛地面的点选。
			var span: Vector2 = actor.half_span
			var center := Space.to_3d(actor.pos, Space.ground_y(camera.district, actor.pos))
			var half := Vector3(span.x, 0.04, span.y)
			return ray.box(AABB(center - half, half * 2.0))
		var door: MeshInstance3D = architecture.doorframes.get(actor.portal)
		if door and door.is_visible_in_tree():
			return ray.box(door.global_transform * door.get_aabb())
		return INF
	var model: String = camera.district.site_models.get(actor.id, actor.id)
	return _sightline.prop_depth(model, ray)


func sync(points: Array[Dictionary], time: float, wind := false) -> void:
	weather = SceneWeather.resolve(camera.district, _state.worldFlags)
	environment.set_weather(weather)
	terrain.sync(wind)
	contraptions.sync(_state.worldFlags)
	beacons.sync(_state.worldFlags)
	procession.sync(_state.worldFlags)
	actors.sync(points, time)
	architecture.refresh(_state, points)
	_sightline.invalidate()


func advance(delta: float, time: float, hero: Traveler, points: Array[Dictionary],
		life: Life, watch: Night, nearby: Dictionary = {}) -> void:
	var wheel_fixed: bool = bool(_state.get("openedChests", {}).get(WHEEL_KEY, false)) \
		or bool(_state.get("worldFlags", {}).get("CLUE_CS_WEDGE", false))
	var night_alert: bool = watch != null and watch.active
	environment.update_lights(hero.position, time, night_alert)
	terrain.advance(delta, Vector2.INF if actors.direction_hidden.get("player", false) else hero.position)
	contraptions.advance(delta, time)
	var visible_area := camera.area()
	beacons.advance(delta, time, visible_area)
	procession.advance(delta, time, visible_area)
	actors.cart_lane = procession.lane()
	architecture.tick(delta, time, hero.position, wheel_fixed, actors.direction_hidden.get("@shadows", ""))
	# 只替近身、可交谈且未隐匿的人物让出视线。远处悬停、门牌及隐藏机关不得借此揭帘。
	if not camera.directed and not nearby.is_empty() and not nearby.has("portal") \
			and not nearby.get("hidden", false) and Objects.human(nearby):
		_sightline.reveal(camera, hero.position, delta, nearby.pos, Objects.height(nearby))
	else:
		_sightline.reveal(camera, hero.position, delta)
	actors.advance(visible_area, time, points, life)
