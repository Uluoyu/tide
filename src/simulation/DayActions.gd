extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const Places = State.Places
const Town = preload("res://src/simulation/Town.gd")
const Mine = preload("res://src/simulation/Mine.gd")
const Battle = preload("res://src/simulation/Battle.gd")
var rules: Dictionary
var combat: Battle

func _init(data: Dictionary) -> void:
	rules = data
	combat = Battle.new(data)

func crop_action(s: Dictionary, index: int = 0) -> String:
	var crop: Dictionary = State.field(s,index)
	if not crop.tilled:
		return "hoe"
	if not crop.planted:
		return "sow"
	if crop.age >= rules.crop.growth_days:
		return "harvest"
	return "wet" if crop.wet else "water"

func dialogue(s: Dictionary) -> String:
	if not s.recipe:
		return "teach"
	if Battle.lead(s) < 0:
		return "aid"
	if not s.first_catch.is_empty() and not s.answered:
		return "remember"
	if s.answered and not s.evolution_seen and State.find_pet(s,s.first_catch.creature_uid).species != s.first_catch.species:
		return "remember_evolution"
	if s.bag.seed == 0 and not s.crop.planted and not s.fields.values().any(func(c: Dictionary) -> bool: return c.planted):
		return "seed_help"
	if s.first_catch.is_empty() and s.bag.shell_capsule == 0 and not s.today.hint:
		return "hint"
	return "chat"

func _talk(s: Dictionary, action: String) -> String:
	if action != dialogue(s):
		return "already_taught" if action == "teach" else "unavailable"
	Town.talk(s,"yun")
	match action:
		"teach":
			s.recipe = true
			s.old_shell = true
			s.bag.tide_crystal += 1
			combat.recruit(s,s.starter,combat.stat(s.starter,"hp"))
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
	var chain: Array = State.lineage(pet.species)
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
	var chain: Array = State.lineage(pet.species)
	var stage: int = chain.find(pet.species)
	s.bag.tide_crystal -= int(rules.crystal_costs[stage])
	pet.species = chain[stage+1]
	var new_max: int = combat.stat(pet.species,"hp",pet.level)
	pet.hp += new_max - pet.max_hp
	pet.max_hp = new_max
	s.dex[pet.species] = 2
	return ""

func _garden(s: Dictionary, action: String, index: int) -> String:
	var crop: Dictionary = State.field(s,index)
	if action != crop_action(s,index):
		return "unavailable"
	match action:
		"hoe": crop.tilled = true
		"sow":
			if s.bag.seed == 0:
				return "no_seed"
			s.bag.seed -= 1
			crop.planted = true
		"water": crop.wet = true
		"harvest":
			s.bag.bean += 1
			s.bag.seed += int(rules.crop.seeds_per_harvest)
			s.today.harvest += 1
			crop.planted = false
			crop.age = 0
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
	s.crafts += 1
	s.today.crafted += int(recipe.result.count)
	return ""

func perform(s: Dictionary, action: String, pos: Vector2, low_index: int) -> String:
	if Places.TRAVEL.has(action):
		var gate: Array = Places.TRAVEL[action]
		if s.map == gate[0] and Places.near(pos,gate[1]):
			Places.enter(s,gate[2],action)
			return ""
	if action in ["teach","aid","remember","remember_evolution","hint","chat","seed_help"] and Town.at_person(s,pos,"yun"):
		return _talk(s,action)
	match s.map:
		"home":
			if action == "sleep" and Places.near(pos,Places.BED):
				return ""
		"farm":
			var plot: int = Places.spot(pos,Places.FIELDS)
			if action in ["hoe","sow","water","harvest"] and plot >= 0:
				return _garden(s,action,plot)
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
		"mine_01": return Mine.act(s,action,pos,combat)
	return "unavailable"

func finish_day(s: Dictionary, reason: String, events: Array) -> void:
	if reason == "sleep":
		for pet: Dictionary in s.party:
			Town.heal(pet)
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
	for i: int in 4:
		var crop: Dictionary = State.field(s,i)
		if crop.wet:
			crop.age += 1
			crop.wet = false
	s.money += s.today.shipped * int(rules.market.bean)
	s.sales += s.today.shipped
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
