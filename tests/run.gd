extends SceneTree

const Registry = preload("res://autoload/DataRegistry.gd")
var failed: int = 0
var checks: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL  ", description)

func run() -> void:
	for path: String in ["src/simulation/Simulation.gd", "autoload/SaveStore.gd", "scenes/main/Main.tscn"]:
		check(ResourceLoader.exists("res://" + path), path + " is available")
	if failed == 0:
		test_rules(load("res://src/simulation/Simulation.gd").new(Registry.time_config()))
		test_saves(load("res://autoload/SaveStore.gd").new("user://p0_tests/" + str(Time.get_ticks_usec())))
		await test_scene()
		await test_samples()
		load("res://tests/day.gd").new().exercise(check)
		await test_game()
		load("res://tests/week.gd").new().exercise(root,check)
	print("Smoke: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 or checks < 20 else 0)

func test_rules(sim: RefCounted) -> void:
	var initial: Dictionary = sim.initial(42)
	var state: Dictionary = initial
	for pair: Array in [[199, "ebbing"], [200, "low"], [299, "low"], [300, "flooding"], [340, "high"], [640, "low"], [740, "flooding"]]:
		state = sim.step(initial, {"type":"advance", "minutes":pair[0]}).state
		check(sim.tide(state) == pair[1], "tide at minute %d" % pair[0])
	check(initial.minute == 0, "commands leave source snapshot intact")
	var next: Dictionary = sim.step(initial, {"type":"advance", "minutes":1200})
	check(next.state.day == 2 and next.state.minute == 0, "02:00 advances once")
	check(next.events.count("day_started") == 1 and next.events.count("low") == 2, "jump visits both tides and one rollover")
	check(sim.date_text(29) == "夏 01" and sim.date_text(113) == "春 01", "season/year boundary")
	var invalid: Dictionary = sim.step(initial, {"type":"advance", "minutes":-1})
	check(invalid.state == initial and invalid.events.is_empty() and not invalid.error.is_empty(), "invalid command has no side effects")
	var route: Array = [{"type":"advance", "minutes":200}, {"type":"advance", "minutes":1000}]
	check(sim.replay(initial, route) == sim.replay(sim.initial(42), route), "seeded replay")
	check(sim.replay(initial, route).back().state == next.state, "time chunking preserves state")

func test_saves(store: RefCounted) -> void:
	var sim: RefCounted = load("res://src/simulation/Simulation.gd").new(Registry.time_config())
	var state: Dictionary = sim.initial(42)
	check(store.read().is_empty(), "no fabricated save")
	for n: int in range(5):
		state.minute = n
		check(store.write(state) == OK, "save snapshot")
	check(store.read() == state, "round trip")
	var file: FileAccess = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(store.read().get("minute") == 3, "corrupt main falls back to last valid backup")
	check(store.write(state) == OK and store.read() == state, "recovered save can be written")
	file = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string('{"save_version":99}')
	file.close()
	check(store.read().is_empty() and store.write(state) != OK, "future save protected")

func test_scene() -> void:
	var room: Node = load("res://scenes/main/Main.tscn").instantiate()
	room.save_dir = "user://p0_tests/room_" + str(Time.get_ticks_usec())
	root.add_child(room)
	await process_frame
	var before: Vector2 = room.player.position
	Input.action_press("move_right")
	for i: int in 8:
		await physics_frame
	Input.action_release("move_right")
	check(room.player.position.x > before.x, "main scene responds to input")
	room.interact()
	check(room.board_open, "nearby player can inspect board")
	room.interact()
	check(not room.board_open, "board closes")
	var saved: Vector2 = room.player.position
	for key: Key in [KEY_F5, KEY_F9]:
		var input_event: InputEventKey = InputEventKey.new()
		input_event.keycode = key
		input_event.pressed = true
		room._unhandled_input(input_event)
		if key == KEY_F5:
			room.position_exact = Vector2(151, 167)
			await physics_frame
			await physics_frame
			check(room.player.position != saved, "moved after save")
	check(room.player.position == saved, "F5/F9 restore position")
	room.game.dispatch({"type":"advance", "minutes":1200})
	check(room.game.store.read().get("day") == 2, "rollover saves day two")
	room.queue_free()

func test_samples() -> void:
	var path: String = "res://scenes/main/Showcase.tscn"
	var gallery: Node = load(path).instantiate()
	root.add_child(gallery)
	await process_frame
	check(gallery.has_method("open_sample"), "launch into playable P1 samples")
	if gallery.has_method("open_sample"):
		load("res://tests/samples.gd").new().exercise(gallery, check)
	gallery.queue_free()

func test_game() -> void:
	var scene: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	scene.world_seed = 42
	scene.save_dir = "user://p2_tests/scene_" + str(Time.get_ticks_usec())
	root.add_child(scene)
	await process_frame
	check(scene.mode == "title","P2 launches title")
	scene.handle(KEY_ENTER)
	check(scene.mode == "create","character selection before new game")
	scene.handle(KEY_ENTER)
	check(scene.game.state.map == "farm" and scene.world.can_walk(scene.world.feet),"new game outside cabin")
	scene.handle(KEY_B)
	scene._physics_process(1.0)
	check(scene.mode == "bag" and scene.game.state.minute == 0,"bag pauses time")
	scene.handle(KEY_ESCAPE)
	load("res://tests/play.gd").new().exercise(scene,check)
	scene.queue_free()
