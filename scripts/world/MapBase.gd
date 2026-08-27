## 地图基类 (TASK-008 §7)
## 提供背景、边界墙、出生点等公共构建方法, 由具体地图继承。
class_name MapBase
extends Node2D

var map_size := Vector2(1024, 640)
var _spawns: Dictionary = {}   # name -> Vector2


func _add_background(color: Color) -> void:
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([
		Vector2.ZERO,
		Vector2(map_size.x, 0),
		map_size,
		Vector2(0, map_size.y),
	])
	bg.color = color
	bg.z_index = -10
	add_child(bg)


## 沿地图四周生成静态碰撞墙, 防止玩家走出边界。
func _add_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "Walls"
	add_child(body)
	var thickness := 16.0
	var segments := [
		[Vector2(map_size.x * 0.5, -thickness * 0.5), Vector2(map_size.x, thickness)],       # 上
		[Vector2(map_size.x * 0.5, map_size.y + thickness * 0.5), Vector2(map_size.x, thickness)], # 下
		[Vector2(-thickness * 0.5, map_size.y * 0.5), Vector2(thickness, map_size.y)],        # 左
		[Vector2(map_size.x + thickness * 0.5, map_size.y * 0.5), Vector2(thickness, map_size.y)], # 右
	]
	for seg in segments:
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = seg[1]
		col.shape = rect
		col.position = seg[0]
		body.add_child(col)


func add_spawn(spawn_name: String, pos: Vector2) -> void:
	_spawns[spawn_name] = pos


func get_spawn(spawn_name: String) -> Vector2:
	if _spawns.has(spawn_name):
		return _spawns[spawn_name]
	if _spawns.has("default"):
		return _spawns["default"]
	return map_size * 0.5
