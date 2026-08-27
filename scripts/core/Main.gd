## 主场景根 (§67 §122 TASK-009 TASK-018)
## 装配玩家/相机/HUD/地图, 处理地图切换与初始新游戏/读档。
## 玩家持久存在, 仅切换地图, 相机跟随玩家。
extends Node2D

const MAPS := {
	"beach": preload("res://scripts/world/BeachMap.gd"),
	"seabed": preload("res://scripts/world/SeabedMap.gd"),
}

var _map_holder: Node2D
var _current_map: MapBase
var _player: PlayerController


func _ready() -> void:
	_map_holder = Node2D.new()
	_map_holder.name = "MapHolder"
	add_child(_map_holder)

	_player = PlayerController.new()
	_player.name = "Player"
	add_child(_player)
	_build_camera()

	var hud_script: GDScript = load("res://scripts/ui/HUD.gd")
	add_child(hud_script.new())

	EventBus.player_warp_requested.connect(_on_warp_requested)

	# 初始: 有存档则读取, 否则开新游戏 (§100)。
	if SaveSystem.has_slot(GameManager.AUTOSAVE_SLOT):
		GameManager.load_game(GameManager.AUTOSAVE_SLOT)
	else:
		GameManager.start_new_game()
		_load_map("beach", "default")


func _build_camera() -> void:
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 1024
	cam.limit_bottom = 640
	_player.add_child(cam)
	cam.make_current()


func _on_warp_requested(target: String, spawn: String) -> void:
	_load_map(target, spawn)


func _load_map(map_id: String, spawn: String) -> void:
	if not MAPS.has(map_id):
		push_error("Main: 未知地图 %s" % map_id)
		return
	var was_seabed := _current_map != null and GameManager.current_map == "seabed"

	if _current_map != null:
		_current_map.queue_free()
		_current_map = null

	var map: MapBase = (MAPS[map_id] as GDScript).new()
	_map_holder.add_child(map)   # 触发地图 _ready, 出生点即刻可用
	_current_map = map
	_player.global_position = map.get_spawn(spawn)
	GameManager.set_current_map(map_id)

	# 维护海床在场状态 (供 SeaFloorSystem 温柔惩罚判定)。
	if map_id == "seabed":
		EventBus.player_entered_seabed.emit()
	elif was_seabed:
		EventBus.player_left_seabed.emit()
