## 床 (§16 §83 TASK-016)
## 可交互对象; 交互即睡觉, 触发一天结算与自动存档。
class_name Bed
extends Area2D

var node_size := Vector2(40, 56)


func _ready() -> void:
	add_to_group("interactable")
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = node_size
	col.shape = rect
	add_child(col)
	var visual := Polygon2D.new()
	var hx := node_size.x * 0.5
	var hy := node_size.y * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)
	])
	visual.color = Color(0.55, 0.4, 0.6)
	add_child(visual)


func interact(_player: Node) -> void:
	EventBus.request_sleep.emit()
