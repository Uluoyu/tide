## GameManager：游戏流程与世界状态的编排者（总纲 §33 §34）。
## 持有 src/ 的纯逻辑实例（TimeSystem / SeasonSystem / MoonSystem / TideSystem），
## 每帧驱动它们并把返回的事件翻译成 EventBus 信号；汇总/分发存档数据。
## 不做具体玩法逻辑：玩法在 src/，表现在 scenes/。
extends Node

var state: Enums.GameState = Enums.GameState.BOOT
var seed: int = 0
var save_data: Dictionary = {}

var time: TimeSystem
var season: SeasonSystem
var moon: MoonSystem
var tide: TideSystem

var _world_rng: Rng = Rng.new(0)


func _ready() -> void:
	# 数据尚未到位的 Phase 允许 config 为空 → 使用类内默认值。
	time = TimeSystem.new(DataRegistry.config("time"))
	season = SeasonSystem.new(1)
	moon = MoonSystem.new(1)
	tide = TideSystem.new(DataRegistry.config("tide"))
	set_state(Enums.GameState.TITLE)


func _process(delta: float) -> void:
	if state != Enums.GameState.PLAYING:
		return
	var events: Array[Dictionary] = time.tick(delta)
	for e: Dictionary in events:
		_dispatch_time_event(e)


func set_state(new_state: Enums.GameState) -> void:
	if new_state == state:
		return
	state = new_state
	EventBus.game_state_changed.emit(state)


## 新游戏：生成种子、构造空存档、开始第 1 天。
func new_game(player_name: String = "", p_seed: int = 0) -> void:
	seed = p_seed if p_seed != 0 else int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	save_data = SaveSchema.new_save(seed, player_name)
	_world_rng = Rng.new(seed)
	_apply_world_state(save_data["world"])
	_start_day(int(time.day))


## 读档：交给 SaveManager 读取并迁移，然后恢复各系统。
func load_game(slot: int) -> bool:
	var data: Dictionary = SaveManager.load_game(slot)
	if data.is_empty():
		return false
	save_data = data
	seed = int(save_data.get("seed", 0))
	_world_rng = Rng.new(seed)
	_apply_world_state(save_data["world"])
	# 读档回到家：时间从存档分钟继续，不重发 day_started。
	tide.restore(time.day, time.minutes)
	set_state(Enums.GameState.PLAYING)
	time.start()
	return true


## 汇总存档数据。各系统只负责自己的一块，这里拼装（§36.2）。
func build_save_data() -> Dictionary:
	var data: Dictionary = save_data.duplicate(true)
	if data.is_empty():
		data = SaveSchema.new_save(seed)
	var world: Dictionary = data["world"]
	world.merge(time.get_save_state(), true)
	world["tide"] = tide.get_save_state()
	data["world"] = world
	return data


func save_game(slot: int = SaveManager.current_slot) -> bool:
	return SaveManager.save_game(build_save_data(), slot)


## 睡觉：结算 → 存档 → 次日 06:00（Phase 1 补结算面板与体力恢复）。
func sleep() -> void:
	time.pause()
	EventBus.player_slept.emit()
	var stats: Dictionary = save_data.get("stats", {})
	stats["days_played"] = int(stats.get("days_played", 0)) + 1
	save_data["stats"] = stats
	time.begin_next_day()
	save_game()
	_start_day(time.day)


func pause_game() -> void:
	if state == Enums.GameState.PLAYING:
		time.pause()
		set_state(Enums.GameState.PAUSED)


func resume_game() -> void:
	if state == Enums.GameState.PAUSED:
		set_state(Enums.GameState.PLAYING)
		time.start()


## 世界随机源：按盐值派生，保证同一存档同一天同一层结果一致（§38）。
func rng_for(salt: Variant) -> Rng:
	return _world_rng.derive(salt)


func _apply_world_state(world: Dictionary) -> void:
	time.load_save_state(world)
	season.sync_from_day(time.day)
	moon.sync_from_day(time.day)


func _start_day(day: int) -> void:
	if season.on_day_started(day):
		EventBus.season_changed.emit(season.current_season)
	if moon.on_day_started(day):
		EventBus.moon_changed.emit(moon.current_moon)
	EventBus.day_started.emit(day)
	for e: Dictionary in tide.on_day_started(day):
		_dispatch_tide_event(e)
	set_state(Enums.GameState.PLAYING)
	time.start()


func _dispatch_time_event(e: Dictionary) -> void:
	var kind: TimeSystem.EventKind = e["kind"]
	match kind:
		TimeSystem.EventKind.MINUTE:
			var minute: int = int(e["value"])
			EventBus.time_changed.emit(minute)
			for te: Dictionary in tide.on_minute(minute):
				_dispatch_tide_event(te)
		TimeSystem.EventKind.HOUR:
			EventBus.hour_changed.emit(int(e["value"]))
		TimeSystem.EventKind.DAY_ENDING:
			EventBus.day_ending.emit(int(e["value"]))
		TimeSystem.EventKind.DAY_END:
			# 02:00 仍未入睡 → 昏倒。损失结算由 Phase 1 的 PassOutRules 实现，这里只发信号并进入次日。
			EventBus.player_passed_out.emit(Enums.PASS_OUT_IDS[Enums.PassOutReason.LATE_NIGHT])
			var stats: Dictionary = save_data.get("stats", {})
			stats["passouts"] = int(stats.get("passouts", 0)) + 1
			stats["days_played"] = int(stats.get("days_played", 0)) + 1
			save_data["stats"] = stats
			time.begin_next_day()
			save_game()
			_start_day(time.day)


func _dispatch_tide_event(e: Dictionary) -> void:
	var kind: TideSystem.EventKind = e["kind"]
	match kind:
		TideSystem.EventKind.STATE_CHANGED:
			EventBus.tide_changed.emit(int(e["state"]))
		TideSystem.EventKind.WINDOW_STARTED:
			EventBus.tide_window_started.emit(e["window"])
		TideSystem.EventKind.WINDOW_ENDING:
			EventBus.tide_window_ending.emit(int(e["remaining"]))
		TideSystem.EventKind.WINDOW_CLOSED:
			EventBus.tide_window_closed.emit()
