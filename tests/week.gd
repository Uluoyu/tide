extends RefCounted

const Game = preload("res://scenes/main/Game.tscn")
const Manager = preload("res://autoload/GameManager.gd")
const State = Manager.Simulation.State
const P = State.Places
const Mine = Manager.Simulation.Day.Mine
const Paths = preload("res://tests/samples.gd")
const PLANS = ["farm","mine","mixed"]
var room: Node
var root: Node
var verify: Callable
var directory: String
var plan: int
var routes: Paths = Paths.new()

func exercise(tree: Node, check: Callable) -> void:
	root = tree
	verify = check
	var reports: Dictionary = {}
	for strategy: int in 3:
		plan = strategy
		directory = "user://week_tests/%d_%d" % [Time.get_ticks_usec(),plan]
		launch(false)
		var rows: Array = []
		for day: int in range(1,8):
			rows.append(play_day(day))
			if day == 3:
				var saved: Dictionary = room.game.state.duplicate(true)
				room.free()
				launch(true)
				verify.call(room.game.state == saved,"week resumes in new scene and manager")
		var s: Dictionary = room.game.state
		verify.call(s.day == 8 and s.crafts >= 2 and s.sales >= 1 and s.deepest == 5 and s.repair == 2,"seven playable days: "+PLANS[plan])
		verify.call(s.pack == 1 and s.friends.lin >= 3 and s.friends.yun > 0,"bag and relationships")
		reports[PLANS[plan]] = rows
		print("Week ",PLANS[plan]," seed ",s.seed," sales ",s.sales," crafts ",s.crafts," balance ",s.money," lift ",s.deepest)
		room.free()
	var file: FileAccess = FileAccess.open("res://output/week.json",FileAccess.WRITE)
	verify.call(file != null,"open week report")
	if file:
		file.store_string(JSON.stringify(reports,"  "))
		file.close()

func launch(resume: bool) -> void:
	room = Game.instantiate()
	room.save_dir = directory
	room.world_seed = 42+plan
	root.add_child(room)
	room.handle(KEY_ENTER)
	if not resume:
		room.name_edit.text = ["小禾","阿石","临江"][plan]
		for i: int in plan:
			room.handle(KEY_RIGHT)
		for i: int in plan+1:
			room.handle(KEY_DOWN)
		room.handle(KEY_ENTER)
		visit(P.YUN,"teach")
		room.handle(KEY_E)
		verify.call(room.game.state.party[0].species == room.game.sim.day.rules.starters[plan] and room.game.state.look == plan+1,"custom starter and look")
	verify.call(room.mode == "play","ready to play")

# Place the actor on a legal interaction tile. Navigation is checked separately by BFS.
func visit(target: Vector2, action: String) -> void:
	if action in P.PATHS:
		var direction: Vector2 = P.PATHS[action].direction
		var key: String = {Vector2.DOWN:"move_down",Vector2.UP:"move_up",Vector2.LEFT:"move_left",Vector2.RIGHT:"move_right"}[direction]
		room.world.feet = target-direction*4
		Input.action_press(key)
		for frame: int in 10:
			room._physics_process(1.0/60)
		Input.action_release(key)
		verify.call(room.game.state.map == P.TRAVEL[action][2],"walk " + action)
		return
	for offset: Vector2 in [Vector2.ZERO,Vector2(0,16),Vector2(-17,0),Vector2(17,0),Vector2(0,-17),Vector2(0,24)]:
		var point: Vector2 = target+offset
		if room.world.can_walk(point):
			room.world.feet = point
			if room.world.target() == action and room.mode == "play":
				room.handle(KEY_E)
				verify.call(true,action)
				return
	verify.call(false,"week %d day %d %s at %s got %s in %s" % [plan,room.game.state.day,action,target,room.world.target(),room.mode])

func buy(row: int) -> void:
	visit(P.SHOP,"shop")
	for i: int in row:
		room.handle(KEY_DOWN)
	room.handle(KEY_E)
	room.handle(KEY_ESCAPE)

func dig(deep: bool) -> void:
	visit(P.CAVE,"mine")
	for floor_no: int in range(1,6 if deep else 2):
		var layout: Dictionary = room.world.room
		verify.call(layout == Mine.layout(room.game.state),"deterministic floor")
		var goals: Array = [P.LADDER,layout.vein]+layout.foes
		for rock: Vector2 in layout.rocks:
			goals.append(rock+Vector2(-17,0))
		if floor_no in [1,5]:
			goals.append(P.LIFT)
		if deep:
			verify.call(routes.reachable(room.world,goals),"playable paths on floor %d" % floor_no)
		verify.call(room.game.state.depth == floor_no,"ladder progresses a single floor")
		visit(layout.rocks[2],"pick")
		if floor_no == 1:
			for hit: int in 3:
				visit(layout.vein,"vein")
		if not deep or floor_no == 5:
			break
		for i: int in 2:
			visit(layout.rocks[i],"pick")
		visit(layout.rocks[layout.ladder],"descend")
	visit(P.LADDER,"ladder")
	verify.call(room.game.state.map == "farm","return ladder")

func play_day(day: int) -> Dictionary:
	var start: Dictionary = room.game.state
	if day > 1:
		visit(P.OUT,"outside")
	verify.call(start.day == day and start.today.mined == 0,"fresh day")
	if day == 1:
		visit(P.TOWN,"town")
		verify.call(routes.reachable(room.world,[P.RETURN,P.LAB,P.SHOP,P.resident(start,"lin"),P.resident(start,"man")]),"town services reachable")
		visit(P.resident(start,"lin"),"lin")
		room.handle(KEY_E)
		buy(0)
		buy(2)
		visit(P.RETURN,"return_farm")
	var count: int = [4,1,2][plan]
	for i: int in count:
		if day == 1:
			visit(P.FIELDS[i],"hoe")
		if day == 5:
			visit(P.FIELDS[i],"harvest")
			visit(P.SHIP,"ship")
			room.handle(KEY_E)
		if day in [1,5]:
			visit(P.FIELDS[i],"sow")
		visit(P.FIELDS[i],"water")
	if day <= [2,3,4][plan]:
		visit(P.BEACH,"beach")
		room.handle(KEY_T)
		for shell: Vector2 in P.SHELLS:
			visit(shell,"gather")
		visit(P.BENCH,"craft")
		room.handle(KEY_E)
		visit(P.SHORE,"farm")
	var deep_day: int = [3,1,2][plan]
	if day <= [3,6,4][plan]:
		dig(day == deep_day)
	if day == 1:
		visit(P.TOWN,"town")
		visit(P.resident(room.game.state,"lin"),"lin")
		room.handle(KEY_E)
		verify.call(room.game.state.repair == 2,"repair paid")
		visit(P.LAB,"lab")
		room.handle(KEY_E)
		visit(P.RETURN,"return_farm")
	if day == 4:
		visit(P.TOWN,"town")
		var balance: int = room.game.state.money
		visit(P.resident(room.game.state,"lin"),"lin")
		room.handle(KEY_E)
		verify.call(room.game.state.money == balance,"no duplicate quest payout")
		visit(P.RETURN,"return_farm")
		visit(P.CAVE,"mine")
		visit(P.LIFT,"lift")
		verify.call(room.game.state.depth == 5,"lift persists on restart")
		visit(P.LADDER,"ladder")
	if day == 6:
		visit(P.TOWN,"town")
		buy(0)
		if plan != 0:
			buy(3)
		visit(P.RETURN,"return_farm")
	if day == 7:
		if plan == 1:
			room.handle(KEY_TAB)
			for stage: int in 2:
				room.handle(KEY_E)
				room.handle(KEY_E)
				room.handle(KEY_E)
			room.handle(KEY_B)
			verify.call(room.game.state.party[0].species == "sea_guardian","spend mined crystals before rock mirror match")
		visit(P.CAVE,"mine")
		visit(P.FOE,"encounter")
		for turn: int in 10:
			if room.battle.ended:
				break
			room.handle(KEY_RIGHT if turn == 0 else KEY_SPACE)
			room.handle(KEY_E)
			room.handle(KEY_SPACE)
		verify.call(room.battle.ended and room.game.state.day == 7,"starter completed battle")
		room.handle(KEY_E)
		if room.mode == "summary":
			return {"day":day,"reason":room.game.state.reason}
		visit(P.LADDER,"ladder")
	visit(P.DOOR,"home")
	visit(P.BED,"sleep")
	var today: Dictionary = room.game.state.today
	room.handle(KEY_E)
	var end: Dictionary = room.game.state
	var income: int = today.income+today.shipped*int(room.game.sim.day.rules.market.bean)
	verify.call(room.mode == "summary" and room.saved and room.game.store.read() == end,"night save")
	verify.call(end.money == start.money+income-today.spent,"income reconciles")
	room.handle(KEY_E)
	return {"day":day,"income":income,"spent":today.spent,"money":end.money,"shipped":today.shipped,
		"crafted":today.crafted,"supplies":end.bag.duplicate(),"deepest":end.deepest,"repair":end.repair}
