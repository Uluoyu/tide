## CalendarSystem：全局天数 ⇄ 年 / 季 / 季内日 / 月相 的纯换算（总纲 §6.2 §6.4）。
## 全部为 static 函数，无状态；天数从 1 开始计。
## 回收自旧原型 CalendarSystem.gd / SeasonSystem.gd（git 5bee196），去掉节点与 EventBus 依赖。
class_name CalendarSystem
extends RefCounted

const DAYS_PER_SEASON: int = 28
const SEASONS_PER_YEAR: int = 4
const DAYS_PER_YEAR: int = DAYS_PER_SEASON * SEASONS_PER_YEAR  # 112
const MOON_PHASES: int = 8


## 年份（从 1 开始）。
static func year_of(day: int) -> int:
	return int((maxi(day, 1) - 1) / float(DAYS_PER_YEAR)) + 1


## 季节枚举。
static func season_of(day: int) -> Enums.Season:
	var index_in_year: int = posmod(maxi(day, 1) - 1, DAYS_PER_YEAR)
	return int(index_in_year / float(DAYS_PER_SEASON)) as Enums.Season


## 季内日（1~28）。
static func day_in_season(day: int) -> int:
	return posmod(maxi(day, 1) - 1, DAYS_PER_SEASON) + 1


## 星期几（0=周一 … 6=周日），供 HUD "(三)" 显示与 NPC 日程使用。
static func weekday_of(day: int) -> int:
	return posmod(maxi(day, 1) - 1, 7)


## 由 年 / 季 / 季内日 反推全局天数。
static func day_from(year: int, season: Enums.Season, day_in_season_value: int) -> int:
	return (maxi(year, 1) - 1) * DAYS_PER_YEAR + int(season) * DAYS_PER_SEASON + clampi(day_in_season_value, 1, DAYS_PER_SEASON)


## 月相：8 相均匀分布在每季 28 天上（每相 3.5 天）。
## 季内第 1~4 天为新月，第 15~18 天为满月。
static func moon_of(day: int) -> Enums.Moon:
	var index_in_season: int = day_in_season(day) - 1
	var phase: int = int(index_in_season / (float(DAYS_PER_SEASON) / float(MOON_PHASES)))
	return clampi(phase, 0, MOON_PHASES - 1) as Enums.Moon


static func is_full_moon(day: int) -> bool:
	return moon_of(day) == Enums.Moon.FULL_MOON


static func is_new_moon(day: int) -> bool:
	return moon_of(day) == Enums.Moon.NEW_MOON


## 满月大潮：满月相期间（季内 15~18 日，§6.4 “满月前后 3 天”）。
static func is_full_moon_spring_tide(day: int) -> bool:
	return is_full_moon(day)


## 潮汐等级（§10）：满月大潮 > 新月普通大潮 > 普通潮。
static func tide_level_of(day: int) -> Enums.TideLevel:
	if is_full_moon_spring_tide(day):
		return Enums.TideLevel.FULL_MOON_SPRING_TIDE
	if is_new_moon(day):
		return Enums.TideLevel.SPRING_TIDE
	return Enums.TideLevel.NORMAL


## 日期字符串，例如 "第1年 春 3日"。
static func date_string(day: int) -> String:
	return "第%d年 %s %d日" % [year_of(day), Enums.season_name(season_of(day)), day_in_season(day)]
