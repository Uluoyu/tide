extends Node2D

const Manager = preload("res://autoload/GameManager.gd")
const BOARD: Vector2 = Vector2(254, 147)
const TIDES: Dictionary = {"high":"高潮", "low":"低潮", "ebbing":"退潮中", "flooding":"涨潮中"}
const WALK: Array[int] = [1, 0, 2, 0]
const SOLIDS: Array[Rect2] = [Rect2(90, 64, 99, 66), Rect2(232, 111, 45, 39),
	Rect2(289, 80, 64, 51), Rect2(53, 92, 34, 35), Rect2(184, 72, 34, 26)]

@onready var player: Sprite2D = $Player
var save_dir: String = "user://saves"
var world_seed: int = 42
var game: Manager
var board_open: bool = false
var elapsed: float = 0.0
var walking: float = 0.0
var face: int = 0
var message_time: float = 0.0
var clock: Label
var phase: Label
var hint: Label
var board: Label
var position_exact: Vector2

func _ready() -> void:
	game = Manager.new(world_seed, save_dir)
	game.committed.connect(_on_committed)
	position_exact = Manager.Simulation.State.SPAWN
	player.position = position_exact
	clock = _label(Rect2(9, 8, 113, 25))
	phase = _label(Rect2(305, 8, 166, 25))
	hint = _label(Rect2(72, 237, 336, 25))
	board = _label(Rect2(138, 40, 204, 78))
	board.visible = false
	_refresh()

func _label(bounds: Rect2) -> Label:
	var label: Label = Label.new()
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color("203b4eeb")
	panel.border_color = Color("f4d393")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4)
	label.add_theme_stylebox_override("normal", panel)
	label.position = bounds.position
	label.size = bounds.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	$HUD.add_child(label)
	return label

func _refresh() -> void:
	var state: Dictionary = game.state
	var today: Array[Vector2i] = game.sim.tides.schedule(state.seed, state.day)
	clock.text = "%s    %s" % [game.sim.date_text(state.day), game.sim.clock_text(state.minute)]
	var next: String = "明日 " + game.sim.clock_text(game.sim.tides.schedule(state.seed, state.day + 1)[0].x)
	for window: Vector2i in today:
		if state.minute < window.x:
			next = "低潮 " + game.sim.clock_text(window.x)
			break
		if state.minute < window.y:
			next = "剩余 %d 分" % (window.y - state.minute)
			break
	phase.text = "%s   ·   %s" % [TIDES[game.sim.tide(state)], next]
	board.text = "潮汐镇  /  今日低潮\n%s – %s     %s – %s\nE   收起潮汐表" % [game.sim.clock_text(today[0].x), game.sim.clock_text(today[0].y), game.sim.clock_text(today[1].x), game.sim.clock_text(today[1].y)]
	_update_hint()

func _update_hint() -> void:
	if message_time > 0:
		return
	var action: String = "E  查看潮汐牌" if player.position.distance_to(BOARD) < 38 else "靠近潮汐牌"
	hint.text = "WASD  移动    %s    F5  存档    F9  读档" % action

func _notify(message: String) -> void:
	hint.text = message
	message_time = 2.0

func _can_walk(point: Vector2) -> bool:
	if Rect2(213, 187, 49, 71).has_point(point):
		return true
	if ((point - Vector2(218,131)) / Vector2(184,84)).length_squared() > 1.0:
		return false
	for solid: Rect2 in SOLIDS:
		if solid.has_point(point):
			return false
	return true

func _physics_process(delta: float) -> void:
	if board_open:
		return
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var motion: Vector2 = direction * 76.0 * delta
	for axis: Vector2 in [Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if _can_walk(position_exact + axis):
			position_exact += axis
	player.position = position_exact.round()
	if direction != Vector2.ZERO:
		walking += delta
		if absf(direction.x) > absf(direction.y):
			face = 1 if direction.x < 0 else 2
		else:
			face = 3 if direction.y < 0 else 0
	else:
		walking = 0.0
	player.frame = face * 3 + (WALK[int(walking * 9) % 4] if walking > 0 else 0)
	message_time = maxf(0.0, message_time - delta)
	_update_hint()
	elapsed += delta
	if elapsed >= 1.0:
		elapsed -= 1.0
		game.dispatch({"type":"advance", "minutes":1})

func interact() -> void:
	if not board_open and player.position.distance_to(BOARD) >= 38:
		_notify("靠近木牌，按 E 查看今日低潮时间")
		return
	board_open = not board_open
	board.visible = board_open
	hint.visible = not board_open
	if board_open:
		game.dispatch({"type":"read_board"})

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (board_open and event.is_action_pressed("ui_cancel")):
		interact()
	elif not board_open and event.is_action_pressed("quick_save"):
		_save("进度已保存")
	elif not board_open and event.is_action_pressed("quick_load"):
		if game.restore():
			_notify("已从备份恢复" if game.store.recovered else "已读取进度")
		else:
			_notify("存档版本过高" if game.store.future else "没有可用存档")

func _save(message: String) -> void:
	var snapshot: Dictionary = game.state.duplicate()
	snapshot.x = player.position.x
	snapshot.y = player.position.y
	_notify(message if game.store.write(snapshot) == OK else "保存失败，原档已保留")

func _on_committed(events: Array) -> void:
	if "day_started" in events or "loaded" in events:
		elapsed = 0.0
		position_exact = Manager.Simulation.State.SPAWN if "day_started" in events else Vector2(game.state.x, game.state.y)
		if not _can_walk(position_exact):
			position_exact = Manager.Simulation.State.SPAWN
		player.position = position_exact.round()
	if "day_started" in events:
		_save("新的一天，进度已自动保存")
	_refresh()
