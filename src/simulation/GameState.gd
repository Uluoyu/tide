extends RefCounted

const Places = preload("res://src/simulation/Places.gd")
const Registry = preload("res://autoload/DataRegistry.gd")
const VERSION: int = 4
const MAX_BOX = 120
const DAY_END: int = 1200
const SPAWN: Vector2 = Vector2(226,154) # Legacy pier
const MAX_PARTY: int = 6
const STACK: int = 99
const SLOTS: int = 24

static func daily() -> Dictionary:
	return {"shells":0,"rescued":0,"mined":0,"gone":0,"veins":0,"gifts":0,"talks":0,"shipped":0,"spent":0,"income":0,"levels":0,"last_catch":"","hint":false,
		"fresh":0,"harvest":0,"crafted":0,"caught":false}

static func _empty_dex() -> Dictionary:
	var dex: Dictionary = {}
	for kind: String in Registry.day_rules().species:
		dex[kind] = 0
	return dex

static func create(seed_value: int, player: String = "小满", look: int = 0, starter: String = "tide_bubble") -> Dictionary:
	var start: Vector2 = Places.ENTRANCES.farm
	return {
		"save_version":VERSION,"seed":seed_value,"day":1,"minute":0,
		"player":player,"look":look,"starter":starter,"pack":0,"box":[],"depth":1,"deepest":1,
		"repair":0,"friends":{"yun":0,"man":0,"lin":0},"sales":0,"crafts":0,
		"map":"farm","x":start.x,"y":start.y,"board_reads":0,
		"energy":100,"energy_max":100,"money":500,"reason":"",
		"bag":{"shell":0,"tide_crystal":0,"copper":0,"seed":3,"bean":0,"shell_capsule":0},
		"crop":plot(),"fields":{"1":plot(),"2":plot(),"3":plot()},
		"today":daily(),"old_shell":false,"recipe":false,"party":[],"battle":{},"turns":0,
		"dex":_empty_dex(),"first_catch":{},"answered":false,"preferred":0,"evolution_seen":false,
	}

static func plot() -> Dictionary:
	return {"tilled":false,"planted":false,"wet":false,"age":0}

static func field(s: Dictionary, i: int) -> Dictionary:
	return s.crop if i == 0 else s.fields[str(i)]

static func lineage(kind: String) -> Array:
	for chain: Array in Registry.day_rules().lineages.values():
		if kind in chain:
			return chain
	return []

static func find_pet(s: Dictionary, uid: String) -> Dictionary:
	for pet: Dictionary in s.party+s.box:
		if pet.uid == uid:
			return pet
	return {}

static func stat(kind: String, key: String, level: int = 5) -> int:
	var base: int = int(Registry.day_rules().species[kind][key])
	return floori(base * 2.0 * level / 100.0) + (level + 10 if key == "hp" else 5)

static func member(kind: String, uid: String, level: int, day: int, depth: int) -> Dictionary:
	var hp: int = stat(kind,"hp",level)
	return {"uid":uid,"species":kind,"hp":hp,"max_hp":hp,"level":level,"exp":level**3,
		"status":"","sleep":0,"caught_day":day,"floor":depth}

static func slots(bag: Dictionary) -> int:
	var used: int = 0
	for item: String in bag:
		if item != "shell_capsule":
			used += ceili(bag[item] / float(STACK))
	return used

static func fits(bag: Dictionary, pack: int = 0) -> bool:
	for item: String in bag:
		if bag[item] < 0 or bag[item] > STACK*(SLOTS+12*pack):
			return false
	return bag.shell_capsule <= STACK and slots(bag) <= SLOTS+12*pack

# Normalize JSON numbers recursively. Only stable boundaries (no battle) can be saved.
static func _fill(target: Dictionary, raw: Dictionary) -> bool:
	for key: String in target:
		var value: Variant = raw.get(key)
		match typeof(target[key]):
			TYPE_INT, TYPE_FLOAT:
				if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
					return false
				if typeof(target[key]) == TYPE_INT:
					if value != int(value) or value < 0 or value > 4294967295:
						return false
					target[key] = int(value)
				else:
					target[key] = float(value)
			TYPE_DICTIONARY:
				if not value is Dictionary or value.size() != target[key].size() or not _fill(target[key],value):
					return false
			TYPE_ARRAY:
				if not value is Array or value.size() > (MAX_BOX if key == "box" else MAX_PARTY):
					return false
				for entry: Variant in value:
					var pet: Dictionary = member("pebblet","",5,1,0)
					if not entry is Dictionary or not _fill(pet,entry) or lineage(pet.species).is_empty():
						return false
					if pet.level < 1 or pet.level > 50 or pet.exp < pet.level**3 or pet.exp >= (pet.level+1)**3:
						return false
					if pet.hp > pet.max_hp or pet.max_hp != stat(pet.species,"hp",pet.level) or pet.floor > 5:
						return false
					if pet.status not in ["","burn","sleep","para"] or pet.sleep > 3 or (pet.status == "sleep") != (pet.sleep > 0):
						return false
					target[key].append(pet)
			_:
				if typeof(value) != typeof(target[key]):
					return false
				target[key] = value
	return true

static func _upgrade(old: Dictionary, defaults: Dictionary) -> Dictionary:
	if not old.get("dex") is Dictionary or not old.get("party") is Array or not old.get("today") is Dictionary:
		return {}
	if not old.dex.has_all(["tide_bubble","pebblet"]) or (old.save_version == 2 and old.dex.size() != 2):
		return {}
	var raw: Dictionary = old.duplicate(true)
	raw.dex.merge(defaults.dex)
	if raw.today.has("wild_gone"):
		if not raw.today.wild_gone is bool:
			return {}
		raw.today.gone = int(raw.today.wild_gone)
		raw.today.erase("wild_gone")
	raw.today.merge(defaults.today)
	for i: int in raw.party.size():
		var pet: Variant = raw.party[i]
		if not pet is Dictionary or not pet.has_all(["species","uid","max_hp","hp"]):
			return {}
		var born: int = 1
		if i == 1 and raw.get("first_catch") is Dictionary and typeof(raw.first_catch.get("day")) in [TYPE_FLOAT,TYPE_INT]:
			born = int(raw.first_catch.day)
		pet.merge(member("pebblet","",5,born,0 if i == 0 else 1))
	for key: String in ["player","look","starter","pack","box","depth","deepest","repair","friends","sales","crafts","fields","preferred","evolution_seen"]:
		if not raw.has(key):
			raw[key] = defaults[key]
	raw.save_version = VERSION
	return raw

static func decode(raw: Variant) -> Dictionary:
	if not raw is Dictionary or typeof(raw.get("save_version")) not in [TYPE_FLOAT,TYPE_INT]:
		return {}
	var s: Dictionary = create(0)
	if raw.save_version == 1:
		var legacy: Dictionary = {"seed":0,"day":1,"minute":0,"x":0.0,"y":0.0,"board_reads":0}
		if not _fill(legacy,raw):
			return {}
		s.merge(legacy,true)
	else:
		if raw.save_version == 2 or raw.save_version == 3:
			raw = _upgrade(raw,create(0))
		if raw.get("first_catch") is Dictionary and not raw.first_catch.is_empty():
			s.first_catch = {"id":"","day":0,"species":"","creature_uid":"","location":"","importance":""}
		if not _fill(s,raw) or s.save_version != VERSION:
			return {}
	if s.day < 1 or s.minute >= DAY_END or not Places.ENTRANCES.has(s.map) or s.pack > 2 or not fits(s.bag,s.pack):
		return {}
	if s.energy_max not in [50,100] or s.energy < 1 or s.energy > s.energy_max:
		return {}
	if s.player.strip_edges().is_empty() or s.player.length() > 8 or s.look > 3 or s.starter not in Registry.day_rules().starters:
		return {}
	if s.depth < 1 or s.depth > s.deepest or s.deepest > 5 or s.repair > 2:
		return {}
	var t: Dictionary = s.today
	if t.shells > 63 or t.mined >= 1<<15 or t.rescued > 3 or t.fresh > mini(s.bag.shell,6) or t.gone >= 1024 or t.veins >= 1024:
		return {}
	if t.talks > 7 or t.gifts > 7 or (t.last_catch != "" and not s.dex.has(t.last_catch)):
		return {}
	for i: int in 4:
		var crop: Dictionary = field(s,i)
		if (crop.planted and not crop.tilled) or (not crop.planted and (crop.wet or crop.age > 0)):
			return {}
	if s.old_shell != s.recipe or s.recipe != (s.party.size() > 0) or s.preferred >= maxi(1,s.party.size()):
		return {}
	var all: Array = s.party+s.box
	var expected: Dictionary = _empty_dex()
	for base: String in Registry.day_rules().lineages:
		if s.dex[base] == 1 and s.recipe:
			expected[base] = 1
	var ids: Dictionary = {}
	for pet: Dictionary in all:
		var number: int = pet.uid.trim_prefix("c_").to_int()
		if number < 1 or number > all.size() or pet.uid != "c_%06d" % number or ids.has(pet.uid):
			return {}
		ids[pet.uid] = pet
		var chain: Array = lineage(pet.species)
		if pet.caught_day < 1 or pet.caught_day > s.day or (number == 1) != (pet.floor == 0):
			return {}
		if number == 1 and chain[0] != s.starter:
			return {}
		for kind: String in chain:
			expected[kind] = 2
			if kind == pet.species:
				break
	if s.dex != expected or (not s.recipe and not all.is_empty()):
		return {}
	var fact: Dictionary = s.first_catch
	if fact.is_empty():
		if s.answered or s.evolution_seen or all.size() > 1:
			return {}
	else:
		var first: Dictionary = ids.get("c_000002",{})
		if first.is_empty() or fact.id != "first_catch" or fact.day != first.caught_day or fact.creature_uid != first.uid:
			return {}
		if fact.species != lineage(first.species)[0] or fact.location != "mine_%02d" % first.floor or fact.importance != "IMPORTANT":
			return {}
		if s.evolution_seen and (not s.answered or first.species == fact.species):
			return {}
	return s
