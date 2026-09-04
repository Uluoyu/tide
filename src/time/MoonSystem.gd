## MoonSystem：跟踪月相切换（总纲 §6.4）。纯逻辑，与 SeasonSystem 同构。
class_name MoonSystem
extends RefCounted

var current_moon: Enums.Moon = Enums.Moon.NEW_MOON


func _init(day: int = 1) -> void:
	sync_from_day(day)


func sync_from_day(day: int) -> void:
	current_moon = CalendarSystem.moon_of(day)


## 新一天开始时调用；月相变化返回 true。
func on_day_started(day: int) -> bool:
	var new_moon: Enums.Moon = CalendarSystem.moon_of(day)
	if new_moon == current_moon:
		return false
	current_moon = new_moon
	return true


func moon_id() -> String:
	return Enums.moon_id(current_moon)


func moon_name() -> String:
	return Enums.moon_name(current_moon)


func is_full_moon() -> bool:
	return current_moon == Enums.Moon.FULL_MOON
