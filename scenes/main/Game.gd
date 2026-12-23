extends Node2D

const Manager = preload("res://autoload/GameManager.gd")
const World = preload("res://scenes/world/DayWorld.gd")
const Battle = preload("res://scenes/battle/DayBattle.gd")
const HUD = preload("res://scenes/ui/DayHUD.gd")
const State = Manager.Simulation.State
const P = State.Places
const Town = Manager.Simulation.Day.Town
const Mine = Manager.Simulation.Day.Mine
const ERRORS = {"recipe_locked":"先找家门口的芸姨学习制贝。","materials":"需要 3 枚贝壳和 1 枚潮汐结晶。",
	"rest_first":"伙伴昏迷了，先回家睡一觉。","final_form":"已是最终形态。","need_crystal":"结晶不足，矿洞入口每天能采一枚。",
	"full":"背包或潮灵贝页已满，物品未扣除。","party_full":"队伍与箱子已满。",
	"box_full":"潮灵箱已满。","keep_one":"队伍至少保留一只伙伴。","team_full":"请先寄存一只，或按 R 交换。",
	"poor":"金币不足。","max_pack":"背包已扩到 48 格。","no_item":"没有可交付的物品。","gifted":"今天已经送过礼了。",
	"need_ore":"铜矿不足，矿脉敲三次可取三块。","invalid_partner":"请选择其他清醒伙伴。","closed":"治疗时间为 06:00 到 20:00。",
	"lift_locked":"需到达第五层并找林叔修好电梯，按 J 查看。",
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
var page: int = 0
var cursor: int = 0
var swap_from: int = -1
var npc: String = ""
var look: int = 0
var starter: int = 0
var name_edit: LineEdit
var storage: int = 0
var in_box: bool = false
const PURCHASE = ["buy_seed","buy_shell","upgrade","sell_copper"]

func _ready() -> void:
	game = Manager.new(randi() if world_seed < 0 else world_seed,save_dir)
	hud = HUD.new()
	hud.z_index = 5
	hud.host = self
	add_child(hud)
	name_edit = LineEdit.new()
	name_edit.theme = HUD.THEME
	name_edit.position = Vector2(81,53)
	name_edit.size = Vector2(142,25)
	name_edit.max_length = 8
	name_edit.context_menu_enabled = false
	name_edit.text_submitted.connect(func(_value: String) -> void: name_edit.release_focus())
	name_edit.hide()
	hud.add_child(name_edit)
	_title()

func _title() -> void:
	mode = "title"
	name_edit.hide()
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
		if mode != "create":
			mode = "create"
			look = 0
			starter = 0
			name_edit.text = "小满"
			name_edit.show()
			return
		var player: String = name_edit.text.strip_edges()
		if player.is_empty():
			_notify("先取一个名字吧。")
			return
		name_edit.hide()
		game.state = game.sim.initial(randi() if world_seed < 0 else world_seed,player,look,game.sim.day.rules.starters[starter])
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
		var previous: Vector2 = world.feet
		world.update_world(delta,mode == "play")
		if mode == "play" and world.feet != previous:
			var path: String = P.passage(game.state.map,world.feet,world.feet-previous)
			if path != "":
				timeout = 0
				var facing: int = world.facing
				commit(path)
				world.facing = facing
	if mode == "play":
		elapsed += delta
		if elapsed >= 1.0:
			elapsed -= 1.0
			commit("advance",1)

func _input(event: InputEvent) -> void:
	if mode == "create" and name_edit.has_focus():
		if event.is_action_pressed("ui_cancel"):
			name_edit.release_focus()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		handle(event.keycode)
		get_viewport().set_input_as_handled()

func handle(key: Key) -> void:
	hud.queue_redraw()
	var confirm: bool = key in [KEY_ENTER,KEY_E,KEY_KP_ENTER]
	match mode:
		"create","calendar","log","dex","shop","lab","box","resident","ship": _menu_key(key,confirm)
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
			elif key in [KEY_C,KEY_J,KEY_X]:
				_open({KEY_C:"calendar",KEY_J:"log",KEY_X:"dex"}[key])
			elif key in [KEY_B,KEY_TAB]:
				page = 0
				swap_from = -1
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
			if mode == "bag" and key in [KEY_LEFT,KEY_RIGHT]:
				page = posmod(page+(1 if key == KEY_RIGHT else -1),4)
			elif key == KEY_TAB:
				swap_from = -1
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
			if mode == "talk" and key == KEY_G:
				_service("gift")
			elif key == KEY_ESCAPE:
				mode = "play"
			elif confirm:
				var action: String = conversation if mode == "talk" else mode
				mode = "play"
				commit(action)

func _open(next: String) -> void:
	mode = next
	timeout = 0
	cursor = 0
	page = 0
	storage = 0
	in_box = false

func _service(action: String, i: int = -1, j: int = -1) -> void:
	var result: Dictionary = game.dispatch({"type":action,"position":world.feet,"index":i,"other":j,"npc":npc})
	if not result.error.is_empty():
		_notify(ERRORS.get(result.error,"现在无法操作。"))
		return
	var s: Dictionary = game.state
	world.sync(s)
	partner = clampi(partner,0,maxi(0,s.party.size()-1))
	storage = clampi(storage,0,maxi(0,s.box.size()-1))
	if s.box.is_empty():
		in_box = false
	var msg: String = {"gift":"礼物已送出。","chat_npc":"今天聊得很开心。","heal":"全队恢复了精神。",
		"buy_seed":"豆种 +1","buy_shell":"潮灵贝 +1","upgrade":"背包已扩容。","sell_copper":"已卖出一块铜矿。",
		"ship":"已放入收购箱，今晚结算。","quest":"已接下委托。" if s.repair == 1 else "电梯修好了，报酬已入账。",
		"deposit":"伙伴已寄存。","withdraw":"伙伴已归队。","exchange":"交换成功。","swap":"已调整队伍顺序。"}.get(action,"")
	if action in ["gift","chat_npc","quest"]:
		msg += "  "+Town.NAMES[npc]+" · "+Town.bond(s,npc)
	if action in ["gift","chat_npc","quest","ship","heal"]:
		mode = "play"
	_notify(msg)

func _menu_key(key: Key, confirm: bool) -> void:
	var s: Dictionary = game.state
	var dx: int = int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	var dy: int = int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	if key == KEY_ESCAPE:
		if mode == "create":
			_title()
		else:
			_open("play")
		return
	match mode:
		"create":
			look = posmod(look+dy,4)
			starter = posmod(starter+dx,3)
			if key == KEY_N:
				name_edit.grab_focus()
				name_edit.select_all()
			elif confirm:
				_start(false)
		"calendar","log":
			if confirm or key in [KEY_J,KEY_C]:
				_open("play")
		"dex":
			cursor = posmod(cursor+dx+dy,s.dex.size())
			if key == KEY_X or confirm:
				_open("play")
		"resident":
			if key == KEY_G:
				_service("gift")
			elif confirm:
				_service("quest" if npc == "lin" and s.repair < 2 else "chat_npc")
		"shop":
			cursor = posmod(cursor+dy,4)
			if confirm:
				_service(PURCHASE[cursor])
		"ship":
			if confirm:
				_service("ship")
		"lab":
			if key == KEY_B:
				_open("box")
			elif confirm:
				_service("heal")
		"box":
			if s.party.is_empty():
				return
			if key == KEY_TAB and not s.box.is_empty():
				in_box = not in_box
			elif key == KEY_R and not s.box.is_empty():
				_service("exchange",partner,storage)
			elif confirm:
				_service("withdraw" if in_box else "deposit",storage if in_box else partner)
			elif in_box:
				if key in [KEY_PAGEUP,KEY_PAGEDOWN]:
					storage = 30*posmod(floori(storage/30.0)+(1 if key == KEY_PAGEDOWN else -1),ceili(s.box.size()/30.0))
				else:
					storage = posmod(storage+dx+dy*6,s.box.size())
			else:
				partner = posmod(partner+dy,s.party.size())

func _team_input(key: Key, confirm: bool) -> void:
	timeout = 0
	var s: Dictionary = game.state
	if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		partner = posmod(partner + (-1 if key in [KEY_UP,KEY_W] else 1),s.party.size())
	elif key == KEY_R:
		if swap_from < 0:
			swap_from = partner
		else:
			if partner != swap_from:
				_service("swap",swap_from,partner)
			swap_from = -1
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
	if world.feet.y > P.WAIT_Y:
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
			npc = "yun"
			conversation = action
			mode = "talk"
		"man","lin":
			npc = action
			_open("resident")
		"shop","lab","box","ship": _open(action)
		"craft","sleep": mode = action
		"wet": _notify(NOTICES.wet)
		"": _notify("沿箭头走过通道即可通行。" if P.nearby_path(game.state.map,world.feet) != "" else "走近标记，按 E 互动。")
		_: commit(action)

func commit(action: String, minutes: int = 0, index: int = -1) -> void:
	var before: Dictionary = game.state
	var result: Dictionary = game.dispatch({"type":action,"position":world.feet,"minutes":minutes,"index":index})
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
		summary = {"day":before.day,"today":before.today,"cost":before.money+before.today.shipped*int(game.sim.day.rules.market.bean)-s.money,"lost":[],"caught":"caught" in events}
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
		_notify(game.sim.day.rules.species[s.starter].name+"归队！Tab 查看伙伴，J 查看委托。")
	elif action in ["descend","lift"]:
		_notify("抵达第五层！"+("电梯已通车。" if s.repair == 2 else "去灯塔街找林叔维修。") if s.depth == 5 else "矿洞第 %d 层" % s.depth)
	elif action == "vein":
		_notify("铜矿 +3" if Mine.hits(s) == 3 else "铜矿脉  %d / 3" % Mine.hits(s))
	elif "rescued" in events:
		_notify("涨潮了，已回岸。" + ("贝壳 −1" if before.bag.shell > s.bag.shell else "物品没有损失。"))
	elif action in NOTICES or action == "pick":
		var msg: String = NOTICES.get(action,"潮汐结晶 +1" if s.bag.tide_crystal > before.bag.tide_crystal else "铜矿 +1")
		if action == "pick" and s.depth < 5 and P.near(world.feet,world.room.rocks[world.room.ladder]):
			msg += "  ·  发现梯子！按 E 下层"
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
	elif battle.switching:
		if key in [KEY_ESCAPE,KEY_TAB]:
			battle.switching = false
		elif key in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
			battle.choice = posmod(battle.choice+(1 if key in [KEY_DOWN,KEY_S] else -1),game.state.party.size())
		elif confirm:
			battle.switching = false
			commit("switch",0,battle.choice)
	elif key == KEY_TAB:
		battle.switching = true
		battle.choice = (game.state.battle.active+1)%game.state.party.size()
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		battle.slot = posmod(battle.slot+(1 if key in [KEY_RIGHT,KEY_D] else -1),4)
	elif confirm:
		commit(Battle.Combat.ATTACKS[battle.slot])
	elif key == KEY_Q:
		commit("throw")
	elif key == KEY_ESCAPE:
		commit("escape")
