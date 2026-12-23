extends SceneTree

const GALLERY = preload("res://scenes/main/Showcase.tscn")
const SAMPLES: Dictionary = {"farm":1, "beach_low":2, "town":3, "mine":4, "battle":5,
	"watered":1, "flood":2, "dialogue":3, "dark":4, "board":0, "harbor":0,
	"rock":5, "leaf":5, "field_0":5, "field_1":5, "field_2":5, "caught":5}
var folder: String = ProjectSettings.globalize_path("res://output")
var gallery: Node
var hd: SubViewport
var scaled: TextureRect

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Capture needs a rendering device")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scenario: String = "all"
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
	if scenario not in ["all","day"] and not SAMPLES.has(scenario):
		printerr("Unknown scenario: ", scenario)
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	gallery = GALLERY.instantiate()
	root.add_child(gallery)
	gallery.process_mode = Node.PROCESS_MODE_DISABLED
	# Render the native pixel buffer through a second 4x nearest viewport, even
	# when the desktop cannot accommodate a physical 1920x1080 window.
	hd = SubViewport.new()
	hd.size = Vector2i(1920,1080)
	hd.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(hd)
	scaled = TextureRect.new()
	scaled.size = Vector2(1920,1080)
	scaled.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hd.add_child(scaled)
	for sample: String in SAMPLES:
		if scenario != "all" and scenario != sample:
			continue
		gallery.open_sample(SAMPLES[sample])
		var room: Node = gallery.current
		if SAMPLES[sample] == 0:
			room.game.state.seed = world_seed
		match sample:
			"board": room.interact()
			"flood":
				room.feet = room.shells[0]
				room.advance(135)
			"watered":
				room.feet = Vector2(211,166)
				room.handle(KEY_E)
			"dialogue": room.handle(KEY_E)
			"dark": room.handle(KEY_L)
			"rock": room.handle(KEY_C)
			"leaf":
				room.handle(KEY_C)
				room.handle(KEY_C)
			"field_0", "field_1", "field_2":
				room.species = int(sample.right(1))
				room.handle(KEY_V)
			"caught":
				room.handle(KEY_RIGHT)
				room.handle(KEY_E)
				room.finish_animation()
				room.handle(KEY_Q)
				room.finish_animation()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var frame: Image = root.get_texture().get_image()
		if not _store(frame, sample, Vector2i(480,270)):
			quit(1)
			return
		if sample in ["farm", "beach_low", "town", "mine", "battle"]:
			scaled.texture = ImageTexture.create_from_image(frame)
			hd.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not _store(hd.get_texture().get_image(), sample+"_1080p",hd.size):
				quit(1)
				return
	if scenario in ["all","day"]:
		gallery.hide()
		if not await _day(world_seed):
			quit(1)
			return
	print("Capture complete")
	quit(0)

func _store(frame: Image, sample: String, size: Vector2i) -> bool:
	var path: String = folder.path_join(sample+".png")
	if frame == null or frame.get_size() != size or frame.save_png(path) != OK:
		printerr("Capture failed: ", path)
		return false
	print(path, "  ", size)
	return true

func _day(world_seed: int) -> bool:
	var scene: Node = load("res://scenes/main/Game.tscn").instantiate()
	scene.world_seed = world_seed
	scene.save_dir = "user://p2_capture/"+str(Time.get_ticks_usec())
	root.add_child(scene)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	var steps: Array = ["title",KEY_ENTER,"create",KEY_ENTER,"farm",Vector2(234,172),KEY_E,KEY_E,KEY_E,"garden",
		Vector2(168,169),KEY_E,"teach",KEY_E,Vector2(142,205),"passage",{"walk":"move_down"},"shore",KEY_T,"low",
		Vector2(203,143),KEY_E,Vector2(307,158),KEY_E,Vector2(112,183),KEY_E,
		KEY_B,"supplies",KEY_B,Vector2(250,82),KEY_E,"craft",KEY_E,KEY_B,"bag",KEY_B,Vector2(142,88),{"walk":"move_up"},"north",
		Vector2(355,175),KEY_E,"mine",Vector2(125,184),KEY_E,Vector2(190,158),KEY_E,
		Vector2(310,151),KEY_E,"battle",KEY_E,KEY_SPACE,"attack",KEY_Q,KEY_SPACE,"throw"]
	if world_seed == 42:
		steps.append_array([KEY_E,Vector2(67,157),KEY_E,Vector2(168,169),KEY_E,"memory",KEY_E,
			KEY_B,KEY_TAB,"team",KEY_DOWN,"lion",KEY_E,"evolution",KEY_E,"evolved",KEY_E,KEY_F,KEY_B,
			KEY_C,"calendar",KEY_ESCAPE,KEY_X,"dex",KEY_ESCAPE,Vector2(32,166),"west",{"walk":"move_left"},"town",
			Vector2(346,155),KEY_E,"shop",KEY_ESCAPE,Vector2(145,155),KEY_E,"lab",KEY_B,"box",KEY_ESCAPE,
			Vector2(245,121),KEY_E,"lin",KEY_E,KEY_J,"log",KEY_ESCAPE,Vector2(448,166),{"walk":"move_right"},"east",
			{"advance":650},"night",Vector2(147,140),KEY_E,"home",
			Vector2(176,120),KEY_E,"sleep",KEY_E,"summary",KEY_E,"morning",
			Vector2(240,195),KEY_E,Vector2(355,175),KEY_E,Vector2(310,151),KEY_E,"lion_battle",KEY_TAB,"switch"])
	for step: Variant in steps:
		match typeof(step):
			TYPE_VECTOR2: scene.world.feet = step
			TYPE_INT: scene.handle(step)
			TYPE_DICTIONARY:
				if step.has("walk"):
					var source: String = scene.game.state.map
					Input.action_press(step.walk)
					for i: int in 24:
						scene._physics_process(1.0/60)
						if scene.game.state.map != source:
							break
					Input.action_release(step.walk)
					if scene.game.state.map == source:
						printerr("Passage failed: ",source," ",step.walk)
						return false
				else:
					scene.commit("advance",step.advance)
			TYPE_STRING:
				scene._physics_process(0.0)
				if scene.battle:
					scene.battle.queue_redraw()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame: Image = root.get_texture().get_image()
				if not _store(frame,"day_"+step,Vector2i(480,270)):
					return false
		scene.timeout = 0
	if world_seed != 42:
		return true
	if scene.game.state.day != 2 or not scene.game.state.answered or not scene.saved or not scene.battle:
		return false
	scene.handle(KEY_ESCAPE)
	for i: int in 10:
		if scene.battle.ended:
			break
		scene.handle(KEY_ESCAPE)
		scene.handle(KEY_SPACE)
	scene.handle(KEY_E)
	for level: int in range(1,5):
		var room: Dictionary = scene.world.room
		scene.world.feet = room.rocks[room.ladder]+Vector2(-17,0)
		scene.handle(KEY_E)
		scene.handle(KEY_E)
	scene.timeout = 0
	scene._physics_process(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return scene.game.state.depth == 5 and _store(root.get_texture().get_image(),"day_fifth",Vector2i(480,270))
