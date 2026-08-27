## 传送区 (§7 场景切换)
## 玩家进入时请求切换地图。可选择要求海床开放 (退潮/低潮) 才允许进入。
class_name WarpZone
extends Area2D

var target_map: String = "beach"
var spawn_name: String = "default"
var require_seabed_access: bool = false
var zone_size := Vector2(96, 96)
var _cooldown: bool = false


func _ready() -> void:
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = zone_size
	col.shape = rect
	add_child(col)
	monitoring = true
	body_entered.connect(_on_body_entered)

	var marker := Polygon2D.new()
	var hx := zone_size.x * 0.5
	var hy := zone_size.y * 0.5
	marker.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)
	])
	marker.color = Color(0.3, 0.6, 0.9, 0.25)
	add_child(marker)


func _on_body_entered(body: Node) -> void:
	if _cooldown or not body.is_in_group("player"):
		return
	if require_seabed_access and not TideSystem.is_seabed_accessible():
		return
	_cooldown = true
	EventBus.player_warp_requested.emit(target_map, spawn_name)
