## 事件总线 (§45 / §86)
## 系统之间不直接强依赖，全部通过信号通信。
## Autoload 名称: EventBus
extends Node

# --- 时间 / 日历 ---
signal minute_passed(minute_of_day: int)          # 每游戏分钟
signal hour_passed(hour: int)                     # 整点
signal day_started(day: int, season: int, year: int)
signal day_ended(day: int)
signal season_changed(season: int)
signal moon_phase_changed(moon: int)

# --- 潮汐 (§123) ---
signal tide_state_changed(new_state: int, previous_state: int)
signal tide_window_started(window: Dictionary)    # 进入退潮窗口
signal tide_ending(remaining_seconds: int)         # 涨潮临近的温柔提醒
signal tide_returned()                             # 海水重新覆盖海床

# --- 海床 (§22) ---
signal seabed_opened(level: int)
signal seabed_closed()

# --- 采集 / 背包 (§14 / §32) ---
signal resource_gathered(item_id: String, count: int)
signal inventory_changed(item_id: String, total: int)
signal tide_penalty_applied(lost: Dictionary)      # 温柔惩罚: 丢失的普通资源
signal money_changed(amount: int)

# --- 玩家 / 场景 ---
signal player_warp_requested(target: String, spawn: String)
signal player_entered_seabed()
signal player_left_seabed()
signal request_sleep()

# --- 存档 (§43) ---
signal game_saved(slot: int)
signal game_loaded(slot: int)
signal new_game_started()
