## 游戏总管 (§67 §122 §128)
## 编排: 新游戏 / 读档 / 一天的结算(DayEnd) / 自动存档。
## 通过 EventBus 与各系统协作, 只持有当前玩家引用用于快照位置。
## Autoload 名称: GameManager
extends Node

const AUTOSAVE_SLOT := 1

var player: Node2D = null
var current_map: String = "beach"     # "beach" | "seabed"
var _busy: bool = false                # 结算中, 防止重入


func _ready() -> void:
	EventBus.request_sleep.connect(_on_request_sleep)


func register_player(p: Node2D) -> void:
	player = p


func set_current_map(map_id: String) -> void:
	current_map = map_id


# --- 新游戏 (§99 §100) ---
func start_new_game() -> void:
	TimeSystem.year = 1
	TimeSystem.day = 1
	TimeSystem.minute_of_day = GameEnums.DAY_START_MINUTE
	Inventory.clear()
	Inventory.money = 500
	SeasonSystem.sync_from_day(1)
	CalendarSystem.sync_from_day(1)
	current_map = "beach"
	EventBus.new_game_started.emit()
	EventBus.day_started.emit(TimeSystem.day, SeasonSystem.current_season, TimeSystem.year)
	TimeSystem.start()


# --- 读档 ---
func load_game(slot: int = AUTOSAVE_SLOT) -> bool:
	var data := SaveSystem.read_slot(slot)
	if data.is_empty():
		return false
	TimeSystem.load_save_state(data.get("time", {}))
	Inventory.load_save_state(data.get("inventory", {}))
	SeasonSystem.sync_from_day(TimeSystem.day)
	CalendarSystem.sync_from_day(TimeSystem.day)
	TideSystem.refresh_for_current_day()
	var p: Dictionary = data.get("player", {})
	current_map = str(p.get("map", "beach"))
	# 通知世界层根据 current_map 加载地图并放置玩家。
	EventBus.day_started.emit(TimeSystem.day, SeasonSystem.current_season, TimeSystem.year)
	EventBus.player_warp_requested.emit(current_map, "from_load")
	if player != null:
		player.global_position = Vector2(
			float(p.get("x", player.global_position.x)),
			float(p.get("y", player.global_position.y))
		)
	TimeSystem.start()
	return true


# --- 睡觉 / 一天结算 (§16 §83) ---
func _on_request_sleep() -> void:
	if _busy:
		return
	_busy = true
	TimeSystem.pause()
	EventBus.day_ended.emit(TimeSystem.day)
	autosave()
	TimeSystem.advance_to_next_day()
	SeasonSystem.sync_from_day(TimeSystem.day)
	CalendarSystem.sync_from_day(TimeSystem.day)
	# 广播新的一天: Season/Calendar/Tide 及世界层各自响应 (资源刷新等)。
	EventBus.day_started.emit(TimeSystem.day, SeasonSystem.current_season, TimeSystem.year)
	TimeSystem.start()
	_busy = false


func autosave() -> void:
	SaveSystem.write_slot(AUTOSAVE_SLOT, build_save_payload())


func build_save_payload() -> Dictionary:
	var player_state := {"map": current_map, "x": 0.0, "y": 0.0}
	if player != null:
		player_state["x"] = player.global_position.x
		player_state["y"] = player.global_position.y
	return {
		"time": TimeSystem.get_save_state(),
		"tide": TideSystem.get_save_state(),
		"inventory": Inventory.get_save_state(),
		"player": player_state,
	}
