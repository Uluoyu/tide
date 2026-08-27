## 日历系统 (§60 / §67)
## 聚合年/季/日信息, 并推导月相 (§16)。月相在每季28天内循环8相。
## Autoload 名称: CalendarSystem
extends Node

var moon_phase: int = GameEnums.Moon.NEW_MOON


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)


func _on_day_started(day: int, _season: int, _year: int) -> void:
	var new_moon := moon_for_day(day)
	if new_moon != moon_phase:
		moon_phase = new_moon
		EventBus.moon_phase_changed.emit(moon_phase)


## 8 个月相均匀分布在 28 天的季节周期上。
static func moon_for_day(day: int) -> int:
	var index_in_season := (day - 1) % GameEnums.DAYS_PER_SEASON
	var phase := int(index_in_season / (float(GameEnums.DAYS_PER_SEASON) / 8.0))
	return clampi(phase, 0, 7)


func get_moon_phase() -> int:
	return moon_phase


func get_moon_id() -> String:
	return GameEnums.MOON_IDS[moon_phase]


func get_moon_name() -> String:
	return GameEnums.MOON_NAMES[moon_phase]


func is_full_moon() -> bool:
	return moon_phase == GameEnums.Moon.FULL_MOON


func is_new_moon() -> bool:
	return moon_phase == GameEnums.Moon.NEW_MOON


## 用于日历 UI / HUD 的日期字符串, 例如 "第1年 春 3日"。
func get_date_string() -> String:
	var season_name := GameEnums.SEASON_NAMES[SeasonSystem.get_current_season()]
	return "第%d年 %s %d日" % [
		TimeSystem.year, season_name, SeasonSystem.day_in_season(TimeSystem.day)
	]


func sync_from_day(day: int) -> void:
	moon_phase = moon_for_day(day)
