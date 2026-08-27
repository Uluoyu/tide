## HUD (§58 §59 §60 TASK-011)
## 显示: 日期/季节/月相/时间/潮汐状态/退潮倒计时/金币/背包, 以及温柔提示。
## 全部通过 EventBus 更新, 不主动查询游戏逻辑内部状态。
extends CanvasLayer

var _date_label: Label
var _clock_label: Label
var _tide_label: Label
var _countdown_label: Label
var _money_label: Label
var _inv_label: Label
var _toast_label: Label
var _toast_timer: Timer


func _ready() -> void:
	_build_ui()
	_connect_events()
	_refresh_datetime()
	_on_tide_state_changed(TideSystem.current_state, TideSystem.current_state)
	_money_label.text = "金币: %d" % Inventory.money
	_update_inventory()


func _make_label(pos: Vector2, size: int = 18) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l


func _build_ui() -> void:
	_date_label = _make_label(Vector2(16, 12), 20)
	_clock_label = _make_label(Vector2(16, 40), 24)
	_money_label = _make_label(Vector2(16, 74))
	_inv_label = _make_label(Vector2(16, 100))

	_tide_label = _make_label(Vector2(980, 12), 22)
	_countdown_label = _make_label(Vector2(980, 44), 28)

	_toast_label = _make_label(Vector2(430, 640), 20)
	_toast_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))

	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.timeout.connect(func(): _toast_label.text = "")
	add_child(_toast_timer)


func _connect_events() -> void:
	EventBus.minute_passed.connect(func(_m): _refresh_datetime())
	EventBus.day_started.connect(func(_d, _s, _y): _refresh_datetime())
	EventBus.season_changed.connect(func(_s): _refresh_datetime())
	EventBus.moon_phase_changed.connect(func(_m): _refresh_datetime())
	EventBus.tide_state_changed.connect(_on_tide_state_changed)
	EventBus.tide_ending.connect(_on_tide_ending)
	EventBus.tide_returned.connect(_on_tide_returned)
	EventBus.money_changed.connect(func(a): _money_label.text = "金币: %d" % a)
	EventBus.inventory_changed.connect(func(_i, _t): _update_inventory())
	EventBus.resource_gathered.connect(_on_resource_gathered)
	EventBus.tide_penalty_applied.connect(_on_tide_penalty)
	EventBus.seabed_opened.connect(_on_seabed_opened)


func _refresh_datetime() -> void:
	var moon := CalendarSystem.get_moon_name()
	_date_label.text = "%s  %s" % [CalendarSystem.get_date_string(), moon]
	_clock_label.text = TimeSystem.get_clock_string()


func _on_tide_state_changed(new_state: int, _prev: int) -> void:
	var label := GameEnums.TIDE_NAMES[new_state]
	if TideSystem.is_spring_tide() and new_state == GameEnums.Tide.LOW_TIDE:
		label = "🌕 满月大潮  深滩开放" if TideSystem.tide_level == GameEnums.TideLevel.FULL_MOON_SPRING_TIDE else "🌊 大潮"
	_tide_label.text = label
	if new_state != GameEnums.Tide.LOW_TIDE:
		_countdown_label.text = ""


func _on_tide_ending(remaining_minutes: int) -> void:
	# remaining 以游戏分钟计, 1 游戏分钟 ≈ 现实1秒, 直接作为倒计时秒数显示。
	_countdown_label.text = "🌊 退潮 剩余 %s" % GameEnums.format_countdown(remaining_minutes)
	# 时间越少颜色越警示 (§20 不使用强烈警报, 仅渐变提示)。
	var t := clampf(remaining_minutes / 30.0, 0.0, 1.0)
	_countdown_label.add_theme_color_override("font_color", Color(1.0, t, t * 0.6))
	if remaining_minutes <= 20:
		_show_toast("海浪渐强, 建议返回岸边…")


func _on_tide_returned() -> void:
	_countdown_label.text = ""
	_tide_label.text = GameEnums.TIDE_NAMES[GameEnums.Tide.HIGH_TIDE]


func _on_seabed_opened(_level: int) -> void:
	_show_toast("潮水退去, 海床露出来了。")


func _on_resource_gathered(item_id: String, count: int) -> void:
	_show_toast("采集到 %s ×%d" % [GatheringSystem.get_display_name(item_id), count])


func _on_tide_penalty(lost: Dictionary) -> void:
	var parts: Array[String] = []
	for item_id in lost.keys():
		parts.append("%s ×%d" % [GatheringSystem.get_display_name(item_id), int(lost[item_id])])
	_show_toast("潮水带走了部分收获: %s" % ", ".join(parts), 4.0)


func _update_inventory() -> void:
	_inv_label.text = "背包: %d 件" % Inventory.total_item_count()


func _show_toast(text: String, seconds: float = 2.5) -> void:
	_toast_label.text = text
	_toast_timer.start(seconds)
