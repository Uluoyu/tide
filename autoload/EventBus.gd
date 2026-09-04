## EventBus：全局信号总线（总纲 §33 规则 2、§33.1 核心信号）。
## 系统之间不直接强依赖，全部通过这里的信号通信。
## 新增信号必须同时在总纲 §33.1 登记。信号一律只携带纯数据（int/String/Dictionary/Array），不传节点。
extends Node

# --- 时间 ---
signal day_started(day: int)
signal time_changed(minutes: int)           # 每游戏分钟
signal hour_changed(hour: int)              # 整点（HUD/氛围便利信号）
signal day_ending(remaining_minutes: int)   # 00:00 起“该回家了”
signal season_changed(season: int)          # Enums.Season
signal weather_changed(weather: String)     # Enums.WEATHER_IDS
signal moon_changed(phase: int)             # Enums.Moon

# --- 潮汐 ---
signal tide_changed(state: int)             # Enums.Tide
signal tide_window_started(window: Dictionary)
signal tide_window_ending(remaining_minutes: int)
signal tide_window_closed()

# --- 玩家 ---
signal energy_changed(value: int)
signal money_changed(value: int)
signal inventory_changed()
signal player_passed_out(reason: String)    # Enums.PASS_OUT_IDS
signal player_slept()

# --- 矿洞 ---
signal mine_floor_entered(floor_number: int)
signal mine_floor_generated(floor_number: int, floor_seed: int)
signal rock_broken(pos: Vector2i, drops: Array)
signal ladder_found(pos: Vector2i)
signal elevator_unlocked(floor_number: int)

# --- 潮灵 ---
signal encounter_started(wild: Dictionary)
signal battle_ended(result: Dictionary)
signal creature_caught(uid: String)
signal creature_leveled(uid: String, level: int)
signal creature_evolved(uid: String)
signal party_changed()
signal dex_updated(species: String)

# --- 遗迹 ---
signal ruins_entered(floor_number: int)
signal puzzle_solved(id: String)
signal guardian_defeated(id: String)
signal story_flag_set(flag: String)

# --- NPC ---
signal dialogue_started(npc: String)
signal relationship_changed(npc: String, tier: int)
signal memory_added(npc: String, event: String)
signal quest_updated(id: String, state: String)

# --- 存档 ---
signal save_started()
signal save_finished(ok: bool)
signal load_finished()

# --- 流程 / 场景（SceneRouter、GameManager 使用）---
signal game_state_changed(state: int)       # Enums.GameState
signal scene_change_started(scene_path: String)
signal scene_change_finished(scene_path: String)
