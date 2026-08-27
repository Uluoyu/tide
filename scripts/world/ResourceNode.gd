## 海床资源节点 (§14 §24 TASK-014)
## 可交互采集点; 采集后进入背包并消失, 每天由地图重新生成。
class_name ResourceNode
extends Area2D

var item_id: String = "shell"
var node_size := Vector2(20, 20)


func _ready() -> void:
	add_to_group("interactable")
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = node_size
	col.shape = rect
	add_child(col)
	_build_visual()


func _build_visual() -> void:
	var visual := Polygon2D.new()
	var hx := node_size.x * 0.5
	var hy := node_size.y * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(0, -hy), Vector2(hx, 0), Vector2(0, hy), Vector2(-hx, 0)
	])
	visual.color = _color_for_rarity()
	add_child(visual)


func _color_for_rarity() -> Color:
	match str(GatheringSystem.get_definition(item_id).get("rarity", "common")):
		"uncommon": return Color(0.6, 0.8, 0.4)
		"rare": return Color(0.4, 0.7, 1.0)
		"story": return Color(1.0, 0.75, 0.3)
		_: return Color(0.85, 0.85, 0.8)


## 由 PlayerController 调用。
func interact(_player: Node) -> void:
	GatheringSystem.gather(item_id, 1)
	queue_free()
