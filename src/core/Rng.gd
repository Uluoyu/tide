## Rng：确定性随机数（总纲 §34 core / §37 / §38）。
## 同一 seed + 同一调用序列 = 同一结果，跨平台一致（基于 Godot 内置 PCG32）。
## 规则：
##   - 逻辑层（战斗、生成器、天气）只允许使用注入的 Rng，禁止调用全局 randi()/randf()。
##   - 子系统用 derive(salt) 派生独立的子随机源，互不干扰（例如 seed(存档, 天数, 层号)）。
##   - state 可导出 / 导入，用于存档中断点续随机。
class_name Rng
extends RefCounted

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _seed: int = 0


func _init(p_seed: int = 0) -> void:
	reseed(p_seed)


func reseed(p_seed: int) -> void:
	_seed = p_seed
	_rng.seed = p_seed


## 派生子随机源：seed 与 salt 混合，确定性且不影响自身状态。
## salt 可为 int / String / Array 等任何可 hash 的值。
func derive(salt: Variant) -> Rng:
	return Rng.new(Rng.combine(_seed, salt))


## 将 seed 与若干盐值合并为一个新的确定性 seed（用于 seed(存档, 天数, 层号)）。
static func combine(base_seed: int, salt: Variant) -> int:
	var mixed: int = hash([base_seed, salt])
	# 避免 0 seed（RandomNumberGenerator 允许，但便于测试识别未初始化）
	return mixed if mixed != 0 else 0x5EED


func get_seed() -> int:
	return _seed


## 导出当前内部状态（含 seed），可写入存档。
func get_state() -> Dictionary:
	return {"seed": _seed, "state": _rng.state}


func set_state(data: Dictionary) -> void:
	_seed = int(data.get("seed", 0))
	_rng.seed = _seed
	_rng.state = int(data.get("state", _rng.state))


## [from, to] 闭区间整数。
func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## [0.0, 1.0) 浮点。
func randf() -> float:
	return _rng.randf()


func randf_range(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


## 以概率 p（0~1）返回 true。
func chance(p: float) -> bool:
	if p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return _rng.randf() < p


## 百分比判定（宝可梦式命中 / 会心常用），percent 0~100。
func chance_percent(percent: int) -> bool:
	if percent <= 0:
		return false
	if percent >= 100:
		return true
	return _rng.randi_range(1, 100) <= percent


## 均匀抽取数组元素；空数组返回 null。
func pick(items: Array) -> Variant:
	if items.is_empty():
		return null
	return items[_rng.randi_range(0, items.size() - 1)]


## 按权重抽取下标；weights 全为 0 或为空时返回 -1。
func weighted_index(weights: Array[float]) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += maxf(w, 0.0)
	if total <= 0.0:
		return -1
	var roll: float = _rng.randf() * total
	var acc: float = 0.0
	for i: int in range(weights.size()):
		acc += maxf(weights[i], 0.0)
		if roll < acc:
			return i
	return weights.size() - 1


## 原地 Fisher–Yates 洗牌（确定性）。
func shuffle(items: Array) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
