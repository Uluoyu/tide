extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const Places = State.Places
const Battle = preload("res://src/simulation/Battle.gd")
var rules: Dictionary
var combat: Battle

func _init(data: Dictionary) -> void:
	rules = data
	combat = Battle.new(data)

func crop_action(s: Dictionary) -> String:
	if not s.crop.tilled:
		return "hoe"
	if not s.crop.planted:
		return "sow"
	if s.crop.age >= rules.crop.growth_days:
		return "harvest"
	return "wet" if s.crop.wet else "water"

func dialogue(s: Dictionary) -> String:
	if not s.recipe:
		return "teach"
	if Battle.lead(s) < 0:
		return "aid"
	if not s.first_catch.is_empty() and not s.answered:
		return "remember"
	if s.answered and not s.evolution_seen and s.party[1].uid == s.first_catch.creature_uid and s.party[1].species != "pebblet":
		return "remember_evolution"
	if s.bag.seed == 0 and not s.crop.planted:
		return "seed_help"
	if s.first_catch.is_empty() and s.bag.shell_capsule == 0 and not s.today.hint:
		return "hint"
	return "chat"

func _talk(s: Dictionary, action: String) -> String:
	if action != dialogue(s):
		return "already_taught" if action == "teach" else "unavailable"
	match action:
		"teach":
			s.recipe = true
			s.old_shell = true
			s.bag.tide_crystal += 1
			combat.recruit(s,"tide_bubble",combat.stat("tide_bubble","hp"))
		"seed_help": s.bag.seed = 1
		"aid": s.party[s.preferred].hp = 1
		"remember": s.answered = true
		"remember_evolution": s.evolution_seen = true
		"hint": s.today.hint = true
	return ""

func partner_error(s: Dictionary, action: String, index: Variant) -> String:
	if typeof(index) != TYPE_INT or index < 0 or index >= s.party.size():
		return "invalid_partner"
	var pet: Dictionary = s.party[index]
	if pet.hp == 0:
		return "rest_first"
	if action == "set_lead":
		return ""
	var chain: Array = State.lineage(index)
	var stage: int = chain.find(pet.species)
	if stage < 0 or stage == chain.size()-1:
		return "final_form"
	return "need_crystal" if s.bag.tide_crystal < rules.crystal_costs[stage] else ""

func manage_partner(s: Dictionary, action: String, index: Variant) -> String:
	var error: String = partner_error(s,action,index)
	if not error.is_empty():
		return error
	if action == "set_lead":
		s.preferred = index
		return ""
	var pet: Dictionary = s.party[index]
	var chain: Array = State.lineage(index)
	var stage: int = chain.find(pet.species)
	s.bag.tide_crystal -= int(rules.crystal_costs[stage])
	pet.species = chain[stage+1]
	var new_max: int = combat.stat(pet.species,"hp")
	pet.hp += new_max - pet.max_hp
	pet.max_hp = new_max
	s.dex[pet.species] = 2
	return ""

func _garden(s: Dictionary, action: String) -> String:
	if action != crop_action(s):
		return "unavailable"
	match action:
		"hoe": s.crop.tilled = true
		"sow":
			if s.bag.seed == 0:
				return "no_seed"
			s.bag.seed -= 1
			s.crop.planted = true
		"water": s.crop.wet = true
		"harvest":
			s.bag.bean += 1
			s.bag.seed += int(rules.crop.seeds_per_harvest)
			s.today.harvest += 1
			s.crop.planted = false
			s.crop.age = 0
	s.energy -= int(rules.cost.get(action,0))
	return ""

func _craft(s: Dictionary) -> String:
	if not s.recipe:
		return "recipe_locked"
	var recipe: Dictionary = rules.recipe
	for item: String in recipe.materials:
		var count: int = int(recipe.materials[item])
		if s.bag[item] < count:
			return "materials"
		s.bag[item] -= count
	# Consume today's harvest first. The tide cannot take older stock.
	s.today.fresh = maxi(0,s.today.fresh-int(recipe.materials.shell))
	s.bag[recipe.result.item] += int(recipe.result.count)
	s.today.crafted += int(recipe.result.count)
	return ""

func perform(s: Dictionary, action: String, pos: Vector2, low_index: int) -> String:
	if Places.TRAVEL.has(action):
		var gate: Array = Places.TRAVEL[action]
		if s.map == gate[0] and Places.near(pos,gate[1]):
			Places.enter(s,gate[2])
			return ""
	match s.map:
		"home":
			if action == "sleep" and Places.near(pos,Places.BED):
				return ""
		"farm":
			if action in ["teach","aid","remember","remember_evolution","hint","chat","seed_help"] and Places.near(pos,Places.YUN):
				return _talk(s,action)
			if action in ["hoe","sow","water","harvest"] and Places.near(pos,Places.FIELD):
				return _garden(s,action)
		"beach":
			if action == "craft" and Places.near(pos,Places.BENCH):
				return _craft(s)
			var shell: int = Places.spot(pos,Places.SHELLS)
			if action == "gather" and shell >= 0:
				if low_index < 0:
					return "tide_closed"
				var bit: int = 1 << (low_index*3+shell)
				if s.today.shells & bit:
					return "already_taken"
				s.today.shells |= bit
				s.today.fresh += 1
				s.bag.shell += 1
				return ""
		"mine_01":
			if action == "encounter" and Places.near(pos,Places.FOE):
				return combat.start(s)
			var rock: int = Places.spot(pos,Places.ROCKS)
			if action == "pick" and rock >= 0:
				if s.today.mined & (1 << rock):
					return "already_taken"
				s.today.mined |= 1 << rock
				s.energy -= int(rules.cost.pick)
				s.bag["tide_crystal" if rock == Places.CRYSTAL else "copper"] += 1
				return ""
	return "unavailable"

func finish_day(s: Dictionary, reason: String, events: Array) -> void:
	if reason == "sleep":
		for pet: Dictionary in s.party:
			pet.hp = pet.max_hp
	if reason in rules.passout:
		s.money -= mini(floori(s.money*0.1),int(rules.passout[reason]))
	if reason == "wiped":
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([s.seed,"loss",s.day])
		var pool: Array[String] = []
		for item: String in s.bag:
			if item != "shell_capsule" and s.bag[item] > 0:
				pool.append(item)
		for i: int in mini(pool.size(),rng.randi_range(1,3)):
			var item: String = pool.pop_at(rng.randi_range(0,pool.size()-1))
			s.bag[item] = maxi(0,s.bag[item]-State.STACK)
	if s.crop.wet:
		s.crop.age += 1
		s.crop.wet = false
	s.energy_max = 50 if reason in ["late","exhausted"] else 100
	s.energy = s.energy_max
	s.reason = reason
	s.day += 1
	s.minute = 0
	s.battle = {}
	s.today = State.daily()
	Places.enter(s,"home")
	if reason not in events:
		events.append(reason)
	events.append("day_started")
