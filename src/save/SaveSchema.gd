## SaveSchema：存档结构的版本号与默认骨架（总纲 §36.2）。纯逻辑。
## 新建存档 = new_save()；读档后先 Migrations.migrate() 再交给 GameManager。
class_name SaveSchema
extends RefCounted

## 当前存档格式版本。每次结构变更 +1，并在 Migrations 中新增一步。
const CURRENT_VERSION: int = 1
const GAME_VERSION: String = "0.0.1"

## 顶层必填键（validate 用）。
const REQUIRED_KEYS: Array[String] = [
	"save_version", "game_version", "seed", "world", "player", "creatures",
	"mine", "ruins", "farm", "npcs", "quests", "story_flags", "collections", "stats",
]


## 生成一份全新存档（对应 §36.2 结构，数值为开局默认）。
static func new_save(world_seed: int, player_name: String = "") -> Dictionary:
	return {
		"save_version": CURRENT_VERSION,
		"game_version": GAME_VERSION,
		"seed": world_seed,
		"world": {
			"day": 1,
			"minutes": 0,
			"weather": "sunny",
			"tide": {},
		},
		"player": {
			"name": player_name,
			"appearance_preset": 0,
			"money": 500,
			"energy": 100,
			"energy_max": 100,
			"map": "farm",
			"pos": [0, 0],
			"inventory": [],
			"tools": {},
			"skills": {},
		},
		"creatures": {
			"party": [],
			"box": [],
			"all": {},
			"dex": {"seen": [], "caught": [], "shiny": []},
		},
		"mine": {"elevator_max": 0, "sections_cleared": []},
		"ruins": {"floors_unlocked": 0, "puzzles_solved": [], "guardians_defeated": []},
		"farm": {"tiles": []},
		"npcs": {"relationships": {}, "memories": []},
		"quests": {},
		"story_flags": {},
		"collections": {},
		"stats": {"days_played": 0, "passouts": 0},
	}


## 结构校验：顶层必填键齐全、版本号为整数且不高于当前版本。
static func validate(data: Dictionary) -> Result:
	for key: String in REQUIRED_KEYS:
		if not data.has(key):
			return Result.failure("存档缺少字段: %s" % key, "missing_key")
	var version: Variant = data["save_version"]
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT:
		return Result.failure("save_version 必须是整数", "bad_version")
	if int(version) > CURRENT_VERSION:
		return Result.failure(
			"存档版本 %d 高于当前支持的 %d（请升级游戏）" % [int(version), CURRENT_VERSION], "newer_version"
		)
	if int(version) < 1:
		return Result.failure("save_version 必须 ≥ 1", "bad_version")
	return Result.success(data)
