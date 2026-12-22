extends SceneTree

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Capture needs a rendering device")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scenario: String = "harbor"
	var world_seed: int = 42
	if args.size() % 2 != 0:
		quit(2)
		return
	for i: int in range(0, args.size(), 2):
		match args[i]:
			"--scenario": scenario = args[i + 1]
			"--seed": world_seed = int(args[i + 1])
			_:
				quit(2)
				return
	if scenario not in ["harbor", "beach_low", "board"]:
		printerr("Unknown scenario: ", scenario)
		quit(2)
		return
	var room: Node = load("res://scenes/main/Main.tscn").instantiate()
	room.save_dir = "user://p0_tests/capture"
	room.world_seed = world_seed
	root.add_child(room)
	room.set_physics_process(false)
	if scenario == "beach_low":
		room.game.dispatch({"type":"advance", "minutes":200})
	if scenario == "board":
		room.interact()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	var folder: String = ProjectSettings.globalize_path("res://output")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(scenario + ".png")
	if frame == null or frame.is_empty() or frame.save_png(path) != OK:
		quit(1)
		return
	print(path, "  ", JSON.stringify(room.game.state))
	quit(0)
