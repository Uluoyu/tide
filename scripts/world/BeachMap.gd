## 海滩测试地图 (§7 TASK-008)
## 沙滩 + 床(睡觉) + 通往海床的传送区(需退潮开放)。
extends MapBase


func _ready() -> void:
	map_size = Vector2(1024, 640)
	_add_background(Color(0.93, 0.87, 0.68))   # 沙色
	_add_walls()
	_build_shoreline()

	# 床: 交互即睡觉。
	var bed := Bed.new()
	bed.position = Vector2(120, 120)
	add_child(bed)

	# 通往海床的传送区 (仅退潮/低潮可进入)。
	var warp := WarpZone.new()
	warp.target_map = "seabed"
	warp.spawn_name = "from_beach"
	warp.require_seabed_access = true
	warp.zone_size = Vector2(220, 70)
	warp.position = Vector2(512, 610)
	add_child(warp)

	add_spawn("default", Vector2(512, 340))
	add_spawn("from_seabed", Vector2(512, 500))
	add_spawn("from_load", Vector2(512, 340))


## 底部海水带 (仅作视觉提示)。
func _build_shoreline() -> void:
	var water := Polygon2D.new()
	water.polygon = PackedVector2Array([
		Vector2(0, 560), Vector2(map_size.x, 560),
		Vector2(map_size.x, map_size.y), Vector2(0, map_size.y),
	])
	water.color = Color(0.35, 0.6, 0.75, 0.6)
	water.z_index = -5
	add_child(water)
