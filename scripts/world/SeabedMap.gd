## 海床地图 (§22 TASK-012)
## 退潮时暴露的海床; 每天依据潮汐等级生成可采集资源。
## 顶部有返回岸边的传送区(始终可用)。
extends MapBase

const NODE_COUNT_BASE := 10
const NODE_COUNT_SPRING := 16

var _rng := RandomNumberGenerator.new()
var _resource_root: Node2D


func _ready() -> void:
	map_size = Vector2(1024, 640)
	_add_background(Color(0.16, 0.28, 0.32))   # 湿润海床
	_add_walls()

	# 返回岸边的传送区。
	var warp := WarpZone.new()
	warp.target_map = "beach"
	warp.spawn_name = "from_seabed"
	warp.require_seabed_access = false
	warp.zone_size = Vector2(220, 70)
	warp.position = Vector2(512, 30)
	add_child(warp)

	add_spawn("from_beach", Vector2(512, 110))
	add_spawn("default", Vector2(512, 110))
	add_spawn("from_load", Vector2(512, 320))

	_resource_root = Node2D.new()
	_resource_root.name = "Resources"
	add_child(_resource_root)

	EventBus.day_started.connect(_on_day_started)
	_spawn_resources()


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	# 每天资源刷新 (§33)。
	if is_inside_tree():
		_spawn_resources()


func _spawn_resources() -> void:
	for child in _resource_root.get_children():
		child.queue_free()
	_rng.seed = hash("%d-%d" % [TimeSystem.year, TimeSystem.day])
	var level := TideSystem.tide_level
	var count := NODE_COUNT_SPRING if level != GameEnums.TideLevel.NORMAL else NODE_COUNT_BASE
	for _i in range(count):
		var item_id := GatheringSystem.roll_resource(level, _rng)
		if item_id.is_empty():
			continue
		var node := ResourceNode.new()
		node.item_id = item_id
		node.position = Vector2(
			_rng.randf_range(80, map_size.x - 80),
			_rng.randf_range(180, map_size.y - 80)
		)
		_resource_root.add_child(node)
