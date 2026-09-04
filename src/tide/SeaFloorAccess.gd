## SeaFloorAccess：海床区域开放规则（总纲 §10）。纯逻辑。
## 输入潮汐状态与潮汐等级，输出哪些海床区域可进入。区域 id 与 data/config/tide.json 对齐。
class_name SeaFloorAccess
extends RefCounted

## 各潮汐等级开放的海床区域（§10：普通潮 → 普通大潮 → 满月大潮 逐级累加）。
const ZONES_BY_LEVEL: Dictionary = {
	Enums.TideLevel.NORMAL: ["shallows", "tide_pools"],
	Enums.TideLevel.SPRING_TIDE: ["shallows", "tide_pools", "deep_flats", "wreck_outer"],
	Enums.TideLevel.FULL_MOON_SPRING_TIDE: [
		"shallows", "tide_pools", "deep_flats", "wreck_outer",
		"wreck", "sea_cave", "ruins_gate",
	],
}


## 当前潮汐下可进入的区域列表；非退潮期返回空。
static func open_zones(state: Enums.Tide, level: Enums.TideLevel) -> Array[String]:
	var zones: Array[String] = []
	if state != Enums.Tide.EBBING and state != Enums.Tide.LOW_TIDE:
		return zones
	var raw: Array = ZONES_BY_LEVEL.get(level, [])
	for z: Variant in raw:
		zones.append(String(z))
	return zones


static func is_zone_open(zone_id: String, state: Enums.Tide, level: Enums.TideLevel) -> bool:
	return open_zones(state, level).has(zone_id)


## 遗迹入口只在满月大潮的退潮期开放（§6.4 §23.2）。
static func is_ruins_gate_open(state: Enums.Tide, level: Enums.TideLevel) -> bool:
	return is_zone_open("ruins_gate", state, level)
