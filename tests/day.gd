extends RefCounted

const Manager = preload("res://autoload/GameManager.gd")
var game: Manager
var verify: Callable

func act(action: String, at: Vector2 = Vector2.ZERO, value: int = 0) -> Array:
	var cmd: Dictionary = {"type":action,"minutes":value}
	if at != Vector2.ZERO:
		cmd.position = at
	var result: Dictionary = game.sim.step(game.state, cmd)
	verify.call(result.error == "", action + " -> " + result.error)
	game.state = result.state
	return result.events

func reject(action: String, at: Vector2, reason: String) -> void:
	var before: Dictionary = game.state.duplicate(true)
	var result: Dictionary = game.sim.step(game.state,{"type":action,"position":at})
	verify.call(result.error == reason and result.state == before and result.events.is_empty(), action + " rejected: " + reason)

const DOOR = Vector2(147,140)
const YUN = Vector2(168,169)
const FIELD = Vector2(234,172)
const BEACH = Vector2(142,215)
const SHORE = Vector2(142,80)
const BENCH = Vector2(250,82)
const CAVE = Vector2(355,175)
const LADDER = Vector2(67,157)
const FOE = Vector2(310,151)
const CRYSTAL = Vector2(125,184)
const BED = Vector2(176,120)
const OUT = Vector2(240,195)

func gather() -> void:
	for p: Vector2 in [Vector2(203,143),Vector2(307,158),Vector2(112,183)]:
		act("gather",p)
		reject("gather",p,"already_taken")

func route(seed_value: int) -> void:
	game.state = game.sim.initial(seed_value)
	act("teach",YUN)
	act("beach",BEACH)
	act("advance",Vector2.ZERO,200)
	gather()
	act("craft",BENCH)
	act("farm",SHORE)
	act("mine",CAVE)
	act("encounter",FOE)

func exercise(check: Callable) -> void:
	verify = check
	game = Manager.new(42,"user://p2_tests/"+str(Time.get_ticks_usec()))
	var initial: Dictionary = game.state
	verify.call(initial.has("bag"),"P2 day state available")
	if not initial.has("bag"):
		return
	act("beach",BEACH)
	reject("craft",BENCH,"recipe_locked")
	act("farm",SHORE)
	act("teach",YUN)
	reject("teach",YUN,"already_taught")
	verify.call(initial.party.is_empty() and initial.bag.tide_crystal == 0,"immutable source")
	act("beach",BEACH)
	reject("craft",BENCH,"materials")
	act("advance",Vector2.ZERO,640)
	gather()
	game.state.bag.shell_capsule = 98
	reject("craft",BENCH,"full")
	game.state.bag.shell_capsule = 0
	act("craft",BENCH)
	verify.call(game.state.bag.shell == 0 and game.state.bag.tide_crystal == 0 and game.state.bag.shell_capsule == 2,"exact recipe")
	game.state = game.sim.initial(42)
	act("hoe",FIELD)
	act("sow",FIELD)
	act("water",FIELD)
	verify.call(game.state.energy == 96,"farm costs")
	for i: int in 4:
		act("home",DOOR)
		act("sleep",BED)
		verify.call(game.state.day == i+2 and game.state.minute == 0 and game.state.crop.age == i+1,"watered overnight")
		act("outside",OUT)
		if i < 3:
			act("water",FIELD)
	act("harvest",FIELD)
	act("teach",YUN)
	verify.call(game.state.bag.bean == 1 and game.state.party.size() == 1,"delayed tutorial after harvest")
	game.state = game.sim.initial(42)
	act("beach",BEACH)
	act("advance",Vector2.ZERO,200)
	gather()
	var events: Array = act("advance",Vector2.ZERO,140)
	verify.call(events.count("rescued") == 1 and game.state.bag.shell == 2 and game.state.y < 100,"single rescue")
	verify.call(game.store.write(game.state) == OK and game.restore(),"restore rescue")
	act("advance",Vector2.ZERO,300)
	gather()
	verify.call(game.state.bag.shell == 5,"afternoon refresh")
	verify.call(is_equal_approx(game.sim.day.combat.chance(19),190.0/765.0),"full health catch probability")
	route(42)
	var start: Dictionary = game.state
	act("attack")
	verify.call(game.state.party[0].hp < 20 and game.state.battle.hp < 19 and game.state.minute == 201,"both attacks and time")
	verify.call("caught" in act("throw"),"seed 42 catches after ripple")
	var fact: Dictionary = game.state.first_catch.duplicate()
	verify.call(fact.day == 1 and fact.creature_uid == "c_000002" and game.state.dex.pebblet == 2 and game.state.party.size() == 2,"memory, party, dex")
	verify.call(game.sim.replay(start,[{"type":"attack"},{"type":"throw"}]).back().state == game.state,"battle replay")
	reject("encounter",FOE,"gone")
	act("ladder",LADDER)
	act("home",DOOR)
	act("sleep",BED)
	verify.call(game.store.write(game.state) == OK and game.restore() and game.state.party[1].hp == 19,"heal and reload")
	act("outside",OUT)
	act("remember",YUN)
	reject("remember",YUN,"unavailable")
	verify.call(game.state.answered and game.state.first_catch == fact,"permanent fact")
	act("mine",CAVE)
	act("encounter",FOE)
	for i: int in range(3,7):
		game.sim.day.combat.recruit(game.state,"pebblet",19)
	for i: int in Manager.Simulation.State.MAX_BOX:
		game.sim.day.combat.recruit(game.state,"pebblet",19)
	reject("throw",FOE,"party_full")
	route(1)
	verify.call("missed" in act("throw") and "missed" in act("throw"),"seed 1 misses twice")
	reject("throw",FOE,"no_capsule")
	for i: int in 6:
		if game.state.battle.is_empty():
			break
		act("escape")
	verify.call(game.state.map == "mine_01" and game.state.today.gone == 0,"escape preserves encounter")
	act("pick",CRYSTAL)
	act("ladder",LADDER)
	verify.call(game.store.write(game.state) == OK and game.restore(),"save on surface")
	act("mine",CAVE)
	reject("pick",CRYSTAL,"already_taken")
	act("ladder",LADDER)
	act("beach",BEACH)
	act("advance",Vector2.ZERO,640-game.state.minute)
	gather()
	act("craft",BENCH)
	verify.call(game.state.bag.shell_capsule == 2 and game.state.bag.tide_crystal == 0,"resupply after failures")
	route(6)
	game.state.minute = 1199
	events = act("throw")
	verify.call(events.count("day_started") == 1 and game.state.reason == "late" and game.state.day == 2 and game.state.first_catch.day == 1 and game.state.party.size() == 2,"catch before 02:00")
	verify.call(game.state.map == "home" and game.state.energy == 50 and game.state.money == 450 and game.state.battle.is_empty(),"late penalty")
	route(1)
	game.state.minute = 1199
	game.state.party[0].hp = 1
	events = act("throw")
	verify.call(events.count("day_started") == 1 and game.state.reason == "wiped" and game.state.money == 450 and game.state.bag.seed < 3 and game.state.bag.shell_capsule == 1 and game.state.energy == 100,"wipe priority and loss")
	act("outside",OUT)
	act("aid",YUN)
	verify.call(game.state.party[0].hp == 1,"emergency aid")
	verify.call(game.sim.day.dialogue(game.state) == "seed_help","Yun replaces lost last seed")
	act("seed_help",YUN)
	verify.call(game.state.bag.seed == 1,"one replacement seed")
	reject("seed_help",YUN,"unavailable")
	game.state = game.sim.initial(42)
	act("mine",CAVE)
	reject("encounter",FOE,"need_partner")
	game.state.energy = 2
	act("pick",CRYSTAL)
	verify.call(game.state.map == "home" and game.state.day == 2 and game.state.reason == "exhausted" and game.state.energy == 50 and game.state.money == 500 and game.state.bag.tide_crystal == 1,"exhaustion keeps loot")
	act("outside",OUT)
	act("mine",CAVE)
	act("pick",CRYSTAL)
	verify.call(game.state.bag.tide_crystal == 2,"daily mine refresh")
	var legacy: Dictionary = {"save_version":1,"seed":42,"day":2,"minute":14,"x":100,"y":128,"board_reads":1}
	verify.call(Manager.Simulation.State.decode(legacy).get("day") == 2,"v1 migration")
	var bad: Dictionary = game.state.duplicate(true)
	bad.bag.shell = 1.5
	verify.call(Manager.Simulation.State.decode(bad).is_empty(),"fractional inventory rejected")
	_evolution()

func _evolution() -> void:
	route(42)
	var evolve: Dictionary = {"type":"evolve","index":0}
	var before: Dictionary = game.state
	verify.call(game.dispatch(evolve).error == "in_battle" and game.state == before,"no evolution during battle")
	act("attack")
	act("throw")
	act("ladder",LADDER)
	act("remember",YUN)
	var legacy: Dictionary = game.state.duplicate(true)
	legacy.save_version = 2
	legacy.dex = {"tide_bubble":2,"pebblet":2}
	legacy.erase("evolution_seen")
	legacy.erase("preferred")
	verify.call(Manager.Simulation.State.decode(legacy) == game.state and legacy.save_version == 2,"v2 party and dex migration")
	var fact: Dictionary = game.state.first_catch.duplicate()
	before = game.state
	verify.call(game.dispatch(evolve).error == "need_crystal" and game.state == before,"no partial evolution")
	for invalid: Variant in [-1,2,0.5,"0",null]:
		verify.call(game.dispatch({"type":"evolve","index":invalid}).error == "invalid_partner","invalid partner rejected")
	game.sim.day.combat.recruit(game.state,"pebblet",19)
	game.state.bag.tide_crystal = 7
	verify.call(game.dispatch({"type":"evolve","index":2}).error == "" and game.sim.day.dialogue(game.state) != "remember_evolution","other lion does not trigger first-catch memory")
	game.state.party[2].hp = 0
	verify.call(game.dispatch({"type":"evolve","index":2}).error == "rest_first","cannot evolve fainted partner")
	for i: int in 2:
		evolve.index = i
		var old: Dictionary = game.state.party[i]
		var chain: Array = Manager.Simulation.State.lineage(old.species)
		for stage: int in [1,2]:
			before = game.state
			var result: Dictionary = game.dispatch(evolve)
			var pet: Dictionary = game.state.party[i]
			verify.call(result.events == ["evolve"] and pet.species == chain[stage] and pet.uid == old.uid,"evolved in place")
			verify.call(pet.max_hp > before.party[i].max_hp and pet.max_hp-pet.hp == old.max_hp-old.hp,"preserve missing health")
			verify.call(before.bag.tide_crystal-game.state.bag.tide_crystal == stage and game.state.dex[pet.species] == 2,"cost and registration")
			verify.call(game.store.write(game.state) == OK and game.restore() and game.state == result.state,"evolved party round trip")
		verify.call(game.dispatch(evolve).error == "final_form","final form cannot evolve again")
	verify.call(game.state.bag.tide_crystal == 0 and game.state.dex.values().count(2) == 6,"both chains complete")
	act("remember_evolution",YUN)
	reject("remember_evolution",YUN,"unavailable")
	verify.call(game.state.first_catch == fact,"first-catch history survives evolution")
	var bad: Dictionary = game.state.duplicate(true)
	bad.dex.gate_koi = 0
	verify.call(Manager.Simulation.State.decode(bad).is_empty(),"missing intermediate form rejected")
	bad = game.state.duplicate(true)
	bad.party[0].species = "sea_guardian"
	bad.party[0].max_hp = bad.party[1].max_hp
	verify.call(Manager.Simulation.State.decode(bad).is_empty(),"wrong lineage rejected")
	verify.call(game.dispatch({"type":"set_lead","index":1}).error == "","choose lion as lead")
	act("home",DOOR)
	act("sleep",BED)
	verify.call(game.store.write(game.state) == OK and game.restore() and game.state.preferred == 1 and game.state.evolution_seen,"lead and memory saved")
	act("outside",OUT)
	act("mine",CAVE)
	act("encounter",FOE)
	verify.call(game.state.battle.active == 1,"preferred partner leads")
	act("strong")
	verify.call(game.state.battle.is_empty() or game.state.battle.hp < 19,"evolved attack damages foe")
