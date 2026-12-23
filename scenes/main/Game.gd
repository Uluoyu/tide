extends Node2D

const Manager = preload("res://autoload/GameManager.gd")
const World = preload("res://scenes/world/DayWorld.gd")
const Battle = preload("res://scenes/battle/DayBattle.gd")
const HUD = preload("res://scenes/ui/DayHUD.gd")
const P = Manager.Simulation.State.Places
const ERRORS = {"recipe_locked":"先找家门口的芸姨学习制贝。","materials":"需要 3 枚贝壳和 1 枚潮汐结晶。",
	"rest_first":"伙伴昏迷了，先回家睡一觉。","final_form":"已是最终形态。","need_crystal":"结晶不足，矿洞入口每天能采一枚。",
	"full":"背包或潮灵贝页已满，物品未扣除。","party_full":"队伍已满，未消耗潮灵贝。",
	"need_partner":"先找芸姨领伙伴。你仍可以采矿。","need_aid":"请回家睡觉或找芸姨急救。",
	"no_capsule":"没有潮灵贝，可逃走补给。","no_seed":"豆种用完了，去找芸姨帮忙吧。","protected":"无法捕捉该潮灵。"}
const NOTICES = {"hoe":"土地已翻松，再按 E 播种","sow":"种下潮汐豆，再按 E 浇水","water":"已浇水，明早再来看看吧。",
	"harvest":"收获潮汐豆 ×1，留种 ×1","gather":"贝壳 +1","craft":"制成潮灵贝 ×2","wet":"今天已经浇过水了。"}
var save_dir: String = "user://day"
var world_seed: int = -1
var game: Manager
var mode: String = "title"
var world: World
var battle: Battle
var hud: HUD
var elapsed: float = 0
var has_save: bool = false
var notice: String = ""
var timeout: float = 0
var conversation: String = ""
var summary: Dictionary = {}
var saved: bool = false
var pending_day: bool = false
var partner: int = 0

func _ready() -> void:
	game = Manager.new(randi() if world_seed < 0 else world_seed,save_dir)
	hud = HUD.new()
	hud.z_index = 5
	hud.host = self
	add_child(hud)
	_title()

func _title() -> void:
	mode = "title"
	if world:
		world.hide()
	has_save = not game.store.read().is_empty()
	timeout = 0
	if game.store.future:
		_notify("存档版本较新，请使用对应版本打开。")
	elif game.store.recovered:
		_notify("主档损坏，将从备份继续。")
	elif not has_save and FileAccess.file_exists(game.store.path):
		_notify("没有可读备份，原档将在保存时保留副本。")

func _notify(value: String) -> void:
	notice = value
	timeout = 3.0

func _show_world() -> void:
	var number: int = World.MAPS[game.state.map]
	if not world or world.index != number:
		if world:
			world.hide()
			world.queue_free()
		world = World.new(number)
		world.sim = game.sim
		add_child(world)
	world.show()
	world.sync(game.state)

func _start(load_save: bool) -> void:
	if game.store.future:
		_notify("存档版本过高，已保护。")
		return
	if load_save:
		if not game.restore():
			_notify("未找到可用存档。")
			return
		_notify("已从备份恢复。" if game.store.recovered else "已读取进度。")
	else:
		game.state = game.sim.initial(randi() if world_seed < 0 else world_seed)
		_notify("向右走找芸姨，或先去豆田翻土。")
	mode = "play"
	partner = game.state.preferred
	elapsed = 0
	pending_day = false
	_show_world()

func _save() -> void:
	if game.state.map == "mine_01" or battle:
		_notify("请先离开矿洞再保存。")
		return
	var snapshot: Dictionary = game.state.duplicate(true)
	snapshot.x = world.feet.x
	snapshot.y = world.feet.y
	_notify("已保存进度。" if game.store.write(snapshot) == OK else "保存失败，请检查磁盘空间。")

func _physics_process(delta: float) -> void:
	hud.seconds += delta
	hud.queue_redraw()
	timeout = maxf(0,timeout-delta)
	if world and world.visible:
		world.update_world(delta,mode == "play")
	if mode == "play":
		elapsed += delta
		if elapsed >= 1.0:
			elapsed -= 1.0
			commit("advance",1)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		handle(event.keycode)
		get_viewport().set_input_as_handled()

func handle(key: Key) -> void:
	hud.queue_redraw()
	var confirm: bool = key in [KEY_ENTER,KEY_E,KEY_KP_ENTER]
	match mode:
		"title":
			if key == KEY_N and has_save and not game.store.future:
				mode = "new"
			elif confirm or key == KEY_N:
				_start(has_save)
		"new":
			if key == KEY_ESCAPE:
				_title()
			elif confirm:
				_start(false)
		"play":
			if confirm:
				_interact()
			elif key == KEY_ESCAPE:
				mode = "pause"
			elif key in [KEY_B,KEY_TAB]:
				timeout = 0
				mode = "bag" if key == KEY_B else "team"
			elif key == KEY_F5:
				_save()
			elif key == KEY_T and game.state.map == "beach":
				_wait_tide()
		"battle": _fight(key,confirm)
		"pause":
			if key == KEY_F5:
				_save()
			elif key == KEY_Q:
				mode = "leave"
			elif key == KEY_ESCAPE or confirm:
				mode = "play"
		"leave":
			if confirm:
				_title()
			elif key == KEY_ESCAPE:
				mode = "pause"
		"bag","team":
			if key == KEY_TAB:
				timeout = 0
				mode = "team" if mode == "bag" else "bag"
			elif key in [KEY_B,KEY_ESCAPE] or (mode == "bag" and confirm):
				mode = "play"
				timeout = 0
			elif mode == "team" and not game.state.party.is_empty():
				_team_input(key,confirm)
		"evolve":
			if key == KEY_ESCAPE:
				mode = "team"
			elif confirm:
				_partner_action("evolve")
		"evolved":
			if confirm or key == KEY_ESCAPE:
				mode = "team"
		"summary":
			if confirm or key == KEY_ESCAPE:
				mode = "play"
		"talk","craft","sleep":
			if key == KEY_ESCAPE:
				mode = "play"
			elif confirm:
				var action: String = conversation if mode == "talk" else mode
				mode = "play"
				commit(action)

func _team_input(key: Key, confirm: bool) -> void:
	timeout = 0
	var s: Dictionary = game.state
	if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		partner = posmod(partner + (-1 if key in [KEY_UP,KEY_W] else 1),s.party.size())
	elif key == KEY_F:
		_partner_action("set_lead")
	elif confirm:
		var error: String = game.sim.day.partner_error(s,"evolve",partner)
		if error.is_empty():
			mode = "evolve"
		else:
			_notify(ERRORS.get(error,"暂时无法操作。"))

func _partner_action(action: String) -> void:
	var result: Dictionary = game.dispatch({"type":action,"index":partner,"position":world.feet})
	mode = "team"
	if not result.error.is_empty():
		_notify(ERRORS.get(result.error,"暂时无法操作。"))
		return
	world.sync(game.state)
	if action == "evolve":
		mode = "evolved"
	else:
		_notify("已设为首发伙伴。")

func _wait_tide() -> void:
	var s: Dictionary = game.state
	if world.feet.y > 98:
		_notify("先回到岸上再等潮。")
		return
	for w: Vector2i in game.sim.tides.schedule(s.seed,s.day):
		if w.x > s.minute:
			commit("advance",w.x-s.minute)
			_notify("低潮到了，沿着白浪拾贝吧！")
			return
	_notify("今天没有下一次低潮了，回家休息吧。")

func _interact() -> void:
	var action: String = world.target()
	timeout = 0
	match action:
		"teach","remember","remember_evolution","aid","hint","chat","seed_help":
			conversation = action
			mode = "talk"
		"craft","sleep": mode = action
		"wet": _notify(NOTICES.wet)
		"": _notify("走近标记，按 E 互动。")
		_: commit(action)

func commit(action: String, minutes: int = 0) -> void:
	var before: Dictionary = game.state
	var result: Dictionary = game.dispatch({"type":action,"position":world.feet,"minutes":minutes})
	if not result.error.is_empty():
		var error: String = ERRORS.get(result.error,"现在无法进行这个操作。")
		if battle:
			battle.message = error
		else:
			_notify(error)
		return
	var s: Dictionary = game.state
	var events: Array = result.events
	if "day_started" in events:
		saved = game.store.write(s) == OK
		summary = {"day":before.day,"today":before.today,"cost":before.money-s.money,"lost":[],"caught":"caught" in events}
		if s.reason == "wiped":
			for item: String in before.bag:
				if item != "shell_capsule" and before.bag[item] > s.bag[item]:
					summary.lost.append(game.sim.day.rules.items[item]+" ×%d" % (before.bag[item]-s.bag[item]))
		pending_day = true
		elapsed = 0
	if battle:
		battle.clock = game.sim.clock_text(before.minute + int(game.sim.day.rules.battle.minutes))
		battle.present(before,s,action,events)
		return
	if action == "encounter":
		mode = "battle"
		world.hide()
		battle = Battle.new()
		battle.combat = game.sim.day.combat
		battle.clock = game.sim.clock_text(s.minute)
		battle.sync(s)
		battle.message = "削弱后投贝更容易。"
		add_child(battle)
		return
	_resume()
	if mode == "summary":
		return
	if action == "teach":
		_notify("朱点鲤归队！按 Tab 查看伙伴和进化条件。")
	elif "rescued" in events:
		_notify("涨潮了，已回岸。" + ("贝壳 −1" if before.bag.shell > s.bag.shell else "物品没有损失。"))
	elif action in NOTICES or action == "pick":
		var msg: String = NOTICES.get(action,"潮汐结晶 +1" if s.bag.tide_crystal > before.bag.tide_crystal else "铜矿 +1")
		_notify(msg)
		world._notify(msg,world.feet)

func _resume() -> void:
	_show_world()
	if pending_day:
		timeout = 0
		mode = "summary"
		pending_day = false
	else:
		mode = "play"

func _fight(key: Key, confirm: bool) -> void:
	if key == KEY_SPACE:
		battle.finish_animation()
	elif key == KEY_F:
		battle.speed = 3 if battle.speed == 1 else 1
	elif battle.busy():
		return
	elif battle.ended:
		if confirm:
			battle.hide()
			battle.queue_free()
			battle = null
			_resume()
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		battle.slot = 1-battle.slot
	elif confirm:
		commit("attack" if battle.slot == 0 else "strong")
	elif key == KEY_Q:
		commit("throw")
	elif key == KEY_ESCAPE:
		commit("escape")
