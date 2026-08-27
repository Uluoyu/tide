## 背包与物品系统 (§32 §15)
## 简单的 物品id -> 数量 映射; 金币单列。发布 inventory_changed。
## Autoload 名称: Inventory
extends Node

var items: Dictionary = {}      # item_id: String -> count: int
var money: int = 500            # 初始少量启动资金 (§6.2 没有巨大财富)


func add_item(item_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	items[item_id] = int(items.get(item_id, 0)) + count
	EventBus.inventory_changed.emit(item_id, items[item_id])


func remove_item(item_id: String, count: int = 1) -> int:
	var have := int(items.get(item_id, 0))
	var removed := mini(have, count)
	var left := have - removed
	if left > 0:
		items[item_id] = left
	else:
		items.erase(item_id)
	if removed > 0:
		EventBus.inventory_changed.emit(item_id, left)
	return removed


func get_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func total_item_count() -> int:
	var total := 0
	for v in items.values():
		total += int(v)
	return total


func add_money(amount: int) -> void:
	money = maxi(money + amount, 0)
	EventBus.money_changed.emit(money)


## 温柔惩罚 (§21): 按比例损失指定类别的普通资源, 稀有/剧情物品由调用方排除。
## 返回被拿走的物品字典 {item_id: lost_count}。
func lose_fraction(common_ids: Array, fraction: float) -> Dictionary:
	var lost: Dictionary = {}
	for item_id in common_ids:
		var have := int(items.get(item_id, 0))
		if have <= 0:
			continue
		var lose := int(ceil(have * fraction))
		lose = clampi(lose, 0, have)
		if lose > 0:
			remove_item(item_id, lose)
			lost[item_id] = lose
	return lost


func clear() -> void:
	items.clear()


func get_save_state() -> Dictionary:
	return {"items": items.duplicate(true), "money": money}


func load_save_state(data: Dictionary) -> void:
	items = (data.get("items", {}) as Dictionary).duplicate(true)
	money = int(data.get("money", 500))
	EventBus.money_changed.emit(money)
	EventBus.inventory_changed.emit("", total_item_count())
