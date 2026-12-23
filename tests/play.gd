extends RefCounted

const Route = preload("res://tests/day.gd")
const Samples = preload("res://tests/samples.gd")
var scene: Node
var verify: Callable

func visit(p: Vector2, action: String) -> void:
	verify.call(scene.world.can_walk(p),"walkable " + action)
	scene.world.feet = p
	verify.call(scene.world.target() == action,"target " + action)
	scene.handle(KEY_E)

func walk_through(start: Vector2, direction: String, destination: String) -> void:
	scene.world.feet = start
	verify.call(scene.world.can_walk(start) and scene.world.target() == "", "passage has no E prompt: " + destination)
	Input.action_press(direction)
	for i: int in 18:
		scene._physics_process(1.0/60)
		if scene.game.state.map == destination:
			break
	Input.action_release(direction)
	verify.call(scene.game.state.map == destination and scene.world.can_walk(scene.world.feet.round()), "walk through to " + destination)

func exercise(room: Node, check: Callable) -> void:
	scene = room
	verify = check
	var path: RefCounted = Samples.new()
	check.call(path.reachable(scene.world,[Route.DOOR,Route.YUN,Route.FIELD,Route.BEACH,Route.CAVE]),"farm destinations reachable")
	Input.action_press("move_left")
	scene._physics_process(0.1)
	Input.action_release("move_left")
	check.call(scene.world.feet.x < 147,"player moves")
	visit(Route.YUN,"teach")
	scene._physics_process(1.0)
	check.call(scene.mode == "talk" and scene.game.state.minute == 0,"dialogue pauses clock")
	scene.handle(KEY_E)
	scene.world.feet = Vector2(28,166)
	scene.handle(KEY_ESCAPE)
	Input.action_press("move_left")
	scene._physics_process(0.15)
	Input.action_release("move_left")
	check.call(scene.mode == "pause" and scene.game.state.map == "farm", "paused at passage")
	scene.handle(KEY_ESCAPE)
	scene.world.feet = Vector2(142,215)
	scene._physics_process(0.02)
	check.call(scene.game.state.map == "farm", "standing still at passage does not travel")
	Input.action_press("move_right")
	scene._physics_process(0.05)
	Input.action_release("move_right")
	check.call(scene.game.state.map == "farm", "walking across passage does not travel")
	walk_through(Vector2(28,163),"move_left","town")
	check.call(scene.world.feet == Vector2(448,163),"street arrival keeps lane on the east side")
	walk_through(scene.world.feet,"move_right","farm")
	check.call(scene.world.feet == Vector2(32,163),"street returns directly to west entrance")
	for x: int in [112,147,169]:
		walk_through(Vector2(x,208),"move_down","beach")
		check.call(scene.world.feet == Vector2(x,88),"shore arrival keeps lane")
		walk_through(scene.world.feet,"move_up","farm")
		check.call(scene.world.feet == Vector2(x,208),"shore returns along the same lane")
	walk_through(Vector2(147,208),"move_down","beach")
	scene.handle(KEY_T)
	check.call(path.reachable(scene.world,[Route.SHORE,Route.BENCH,Vector2(203,143),Vector2(307,158),Vector2(112,183)]),"shells and workbench reachable")
	for p: Vector2 in scene.world.shells:
		visit(p,"gather")
	visit(Route.BENCH,"craft")
	scene.handle(KEY_E)
	scene.handle(KEY_F5)
	var saved: Dictionary = scene.game.state.duplicate(true)
	check.call(saved.bag.shell_capsule == 2 and scene.game.store.read() == saved,"save after crafting")
	for skip: bool in [false,true]:
		if skip:
			scene.handle(KEY_ESCAPE)
			scene.handle(KEY_Q)
			scene.handle(KEY_E)
			scene.handle(KEY_ENTER)
			check.call(scene.game.state == saved,"continue from title")
		walk_through(Vector2(142,88),"move_up","farm")
		visit(Route.CAVE,"mine")
		check.call(path.reachable(scene.world,[Route.LADDER,Route.CRYSTAL,Route.FOE,Vector2(190,158)]),"mine reachable")
		scene.handle(KEY_F5)
		check.call(scene.game.store.read() == saved,"no save underground")
		visit(Route.CRYSTAL,"pick")
		visit(Route.FOE,"encounter")
		if not scene.battle:
			check.call(false,"battle opened")
			return
		scene.handle(KEY_E)
		scene.handle(KEY_Q)
		check.call(scene.game.state.bag.shell_capsule == 2,"busy ignores throw")
		if skip:
			scene.handle(KEY_SPACE)
		else:
			scene.battle._physics_process(0.8)
		scene.handle(KEY_Q)
		if skip:
			scene.handle(KEY_SPACE)
		else:
			scene.battle._physics_process(1.4)
		check.call(scene.battle.captured and scene.game.state.party.size() == 2,"capture in game")
		scene.handle(KEY_E)
		visit(Route.LADDER,"ladder")
		visit(Route.YUN,"remember")
		scene.handle(KEY_ESCAPE)
		check.call(not scene.game.state.answered,"canceled conversation retained")
		visit(Route.YUN,"remember")
		scene.handle(KEY_E)
		if skip:
			check.call(scene.game.state == first_run,"skipped animation after reload identical")
		else:
			first_run = scene.game.state.duplicate(true)
	visit(Route.DOOR,"home")
	check.call(path.reachable(scene.world,[Route.BED,Route.OUT]),"bed and door reachable")
	visit(Route.BED,"sleep")
	scene.handle(KEY_E)
	check.call(scene.mode == "summary" and scene.game.store.read() == scene.game.state and scene.game.state.day == 2,"saved next morning")
	scene.handle(KEY_E)
	visit(Route.OUT,"outside")
	check.call(scene.mode == "play" and scene.game.state.answered,"return to farm")
	scene.world.feet = Vector2(147.1333,151.5745)
	scene.handle(KEY_F5)
	check.call(scene.game.store.read().get("x") == scene.world.feet.x,"fractional feet round trip")
	var snapshot: Dictionary = scene.game.state.duplicate(true)
	scene.handle(KEY_TAB)
	scene.handle(KEY_DOWN)
	scene.handle(KEY_E)
	check.call(scene.mode == "evolve" and scene.partner == 1,"preview evolution of captured partner")
	scene._physics_process(1.5)
	scene.handle(KEY_ESCAPE)
	check.call(scene.mode == "team" and scene.game.state == snapshot,"cancel evolution without cost or clock advance")
	scene.handle(KEY_E)
	scene.handle(KEY_E)
	check.call(scene.mode == "evolved" and scene.game.state.party[1].species == "brocade_lion","confirm lion evolution")
	scene.handle(KEY_E)
	scene.handle(KEY_F)
	scene.handle(KEY_E)
	check.call(scene.mode == "team" and scene.game.state.preferred == 1 and scene.game.state.bag.tide_crystal == 0,"lead changed and unaffordable evolution blocked")
	scene.handle(KEY_B)
	visit(Route.YUN,"remember_evolution")
	scene.handle(KEY_ESCAPE)
	check.call(not scene.game.state.evolution_seen,"cancelled evolution story preserved")
	visit(Route.YUN,"remember_evolution")
	scene.handle(KEY_E)
	scene.game.state.minute = 1199
	scene._physics_process(1.0)
	check.call(scene.mode == "summary" and scene.game.store.read().get("day") == 3 and scene.game.state.reason == "late","late autosave")

var first_run: Dictionary
