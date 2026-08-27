## 海床开放系统 (§13 §22 §23)
## 依据潮汐状态开放/关闭海床; 玩家未及时撤离时执行温柔惩罚 (§21)。
## 低耦合: 通过 EventBus 感知潮汐与玩家位置, 不直接引用地图节点。
## Autoload 名称: SeaFloorSystem
extends Node

const PENALTY_FRACTION: float = 0.5   # 未撤离时损失一半普通资源, 稀有/剧情保留

var seabed_open: bool = false
var open_level: int = GameEnums.TideLevel.NORMAL
var player_on_seabed: bool = false


func _ready() -> void:
	EventBus.tide_window_started.connect(_on_tide_window_started)
	EventBus.tide_returned.connect(_on_tide_returned)
	EventBus.player_entered_seabed.connect(func(): player_on_seabed = true)
	EventBus.player_left_seabed.connect(func(): player_on_seabed = false)


func _on_tide_window_started(window: Dictionary) -> void:
	open_level = int(window.get("level", GameEnums.TideLevel.NORMAL))
	seabed_open = true
	EventBus.seabed_opened.emit(open_level)


func _on_tide_returned() -> void:
	if not seabed_open:
		return
	seabed_open = false
	if player_on_seabed:
		_apply_penalty()
		# 把玩家温柔地送回岸边 (§21 潮水拿走收获, 但不拿走进度)。
		EventBus.player_warp_requested.emit("beach", "from_seabed")
	EventBus.seabed_closed.emit()


func _apply_penalty() -> void:
	var common := GatheringSystem.common_ids_in_inventory()
	var lost := Inventory.lose_fraction(common, PENALTY_FRACTION)
	if not lost.is_empty():
		EventBus.tide_penalty_applied.emit(lost)


func is_open() -> bool:
	return seabed_open


## 深滩/沉船等更深区域是否开放 (§23 大潮 / 满月大潮)。
func is_deep_open() -> bool:
	return seabed_open and open_level >= GameEnums.TideLevel.SPRING_TIDE
