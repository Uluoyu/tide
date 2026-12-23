extends SceneTree

# Opt-in local playtest only. One new slot per run, no release telemetry.
const GAME = preload("res://scenes/main/Game.tscn")
const Canvas = preload("res://scenes/ui/SampleCanvas.gd")
const INTENT = {KEY_1:"种田",KEY_2:"赶海",KEY_3:"下矿",KEY_4:"找芸姨",KEY_5:"还没想好"}
class Survey extends Canvas:
	signal choice(key: Key)

	func _input(event: InputEvent) -> void:
		if visible and event is InputEventKey and event.pressed and not event.echo:
			choice.emit(event.keycode)

var room: Node
var prompt: Survey
var started: int = -1
var record: Dictionary = {}
var last_mode: String = "title"
var local_path: String

func _initialize() -> void:
	_begin.call_deferred()

func _begin() -> void:
	local_path = ProjectSettings.globalize_path("res://output/playtests")
	if DirAccess.make_dir_recursive_absolute(local_path) != OK:
		quit(1)
		return
	room = GAME.instantiate()
	room.world_seed = 42
	room.save_dir = "user://p2_playtest/"+str(Time.get_unix_time_from_system())
	root.add_child(room)
	prompt = Survey.new()
	prompt.choice.connect(_select)
	prompt.z_index = 10
	prompt.draw.connect(_draw_prompt)
	prompt.hide()
	root.add_child(prompt)
	if "--self-test" in OS.get_cmdline_user_args():
		room.handle(KEY_ENTER)
		room.handle(KEY_ENTER)
		_track(1000)
		room.handle(KEY_E)
		room.world.feet = Vector2(176,120)
		room.handle(KEY_E)
		room.handle(KEY_E)
		_track(2500)
		if record.get("elapsed_ms") != 1500 or record.get("reason") != "sleep" or not prompt.visible:
			quit(1)
			return
		var cancel: InputEventKey = InputEventKey.new()
		cancel.keycode = KEY_ESCAPE
		cancel.pressed = true
		root.push_input(cancel)
		if prompt.visible or not room.is_processing_input() or room.mode != "summary":
			quit(1)
			return
		print("Playtest timer OK")
		quit()

func _process(_delta: float) -> bool:
	if room:
		_track(Time.get_ticks_msec())
	return false

func _track(now: int) -> void:
	if last_mode == room.mode:
		return
	last_mode = room.mode
	if room.mode == "play" and started < 0:
		started = now
	elif room.mode == "title":
		started = -1
	elif room.mode == "summary" and started >= 0:
		record = {"seed":room.game.state.seed,"day":room.summary.day,"reason":room.game.state.reason,
			"elapsed_ms":now-started,"version":ProjectSettings.get_setting("application/config/version"),
			"captured":room.summary.today.caught or room.summary.caught,"crafted":room.summary.today.crafted}
		started = -1
		prompt.show()
		room.set_process_input(false)

func _draw_prompt() -> void:
	prompt.panel(Rect2(14,200,452,63))
	prompt.centered(240,217,"明天想做什么？选项和本日用时仅保存在本机。",prompt.GOLD,11)
	prompt.centered(240,237,"1 种田    2 赶海    3 下矿    4 找芸姨    5 还没想好",prompt.CREAM)
	prompt.centered(240,254,"Esc 跳过记录",prompt.MUTED,11)

func _select(key: Key) -> void:
	if key in INTENT:
		record.intent = INTENT[key]
		var target: String = local_path.path_join("day_%d.json" % int(Time.get_unix_time_from_system()*1000))
		var file: FileAccess = FileAccess.open(target,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(record,"  "))
			file.close()
			print("Playtest saved ",target)
		else:
			printerr("Cannot write ",target)
	elif key != KEY_ESCAPE:
		return
	root.set_input_as_handled()
	prompt.hide()
	room.set_process_input(true)
