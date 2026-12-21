@tool
extends "res://world/view3d/contraptions/piece.gd"
## 东营雾脊的三座旧石墩。交互点在墩南，无论战前、破坏后或战后，始终可绕到墩边。
const TOP := 0.211


func model() -> Vector2:
	cycles = true
	kit.drum(frame, Vector3.UP * 0.062, 0.923, 0.124, "stone_wall")
	kit.drum(frame, Vector3.UP * 0.165, 0.797, 0.092, "stone")
	kit.band(frame, Vector3.UP * 0.129, 0.821, 0.026, "dark_ink")
	for i in 4:
		var angle := i * PI * 0.5 + 0.42
		kit.rock(frame, Vector3(sin(angle) * 0.499, 0.034, cos(angle) * 0.499),
			Vector3(0.113, 0.099, 0.153), "stone_wall", Vector3.UP * angle)
	build_fixture()
	return Vector2.ONE


func build_fixture() -> void:
	pass


func watch_active() -> bool:
	return stage in [Stage.WAITING, Stage.PLAYING]
