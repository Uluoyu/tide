## 采集系统 (§14 §33 §74 §75)
## 数据驱动: 从 data/items/seabed_resources.json 加载海床资源定义。
## 负责: 采集入账 / 依据潮汐等级生成可采集资源 / 判定普通资源(用于温柔惩罚)。
## Autoload 名称: GatheringSystem
extends Node

const DATA_PATH := "res://data/items/seabed_resources.json"

# rarity -> 是否属于会被潮水拿走的"普通资源" (§21 §24)。
const COMMON_RARITIES := ["common", "uncommon"]

var definitions: Dictionary = {}   # item_id -> def dict


func _ready() -> void:
	_load_definitions()


func _load_definitions() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("GatheringSystem: 缺少资源数据 %s" % DATA_PATH)
		return
	var text := FileAccess.get_file_as_string(DATA_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GatheringSystem: 资源数据解析失败")
		return
	definitions = parsed


func get_definition(item_id: String) -> Dictionary:
	return definitions.get(item_id, {})


func get_display_name(item_id: String) -> String:
	var d := get_definition(item_id)
	return str(d.get("name", item_id))


func get_value(item_id: String) -> int:
	return int(get_definition(item_id).get("value", 0))


func is_common(item_id: String) -> bool:
	return COMMON_RARITIES.has(str(get_definition(item_id).get("rarity", "common")))


## 玩家当前持有的普通资源 id 列表 (供温柔惩罚使用)。
func common_ids_in_inventory() -> Array:
	var result: Array = []
	for item_id in Inventory.items.keys():
		if is_common(item_id):
			result.append(item_id)
	return result


func _tide_rank(id: String) -> int:
	match id:
		"spring_tide": return 1
		"full_moon_spring_tide": return 2
		_: return 0


## 依据当前潮汐等级, 返回可出现的资源 id -> 权重 (§23 海床开放等级)。
func spawnable_for_tide_level(tide_level: int) -> Dictionary:
	var table: Dictionary = {}
	for item_id in definitions.keys():
		var d: Dictionary = definitions[item_id]
		var required := _tide_rank(str(d.get("min_tide", "normal")))
		if required <= tide_level:
			table[item_id] = int(d.get("weight", 10))
	return table


## 按权重随机抽取一个资源 id。
func roll_resource(tide_level: int, rng: RandomNumberGenerator) -> String:
	var table := spawnable_for_tide_level(tide_level)
	var total := 0
	for w in table.values():
		total += int(w)
	if total <= 0:
		return ""
	var pick := rng.randi_range(1, total)
	var acc := 0
	for item_id in table.keys():
		acc += int(table[item_id])
		if pick <= acc:
			return item_id
	return ""


## 采集入账 (§14): 加入背包并广播。
func gather(item_id: String, count: int = 1) -> void:
	Inventory.add_item(item_id, count)
	EventBus.resource_gathered.emit(item_id, count)
