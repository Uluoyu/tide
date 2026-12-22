extends RefCounted

const Places = preload("res://src/simulation/Places.gd")
const VERSION: int = 2
const DAY_END: int = 1200
const SPAWN: Vector2 = Vector2(226,154) # Legacy pier
const MAX_PARTY: int = 6
const STACK: int = 99
const SLOTS: int = 24

static func daily() -> Dictionary:
	return {"shells":0,"rescued":0,"mined":0,"wild_gone":false,"hint":false,
		"fresh":0,"harvest":0,"crafted":0,"caught":false}

static func create(seed_value: int) -> Dictionary:
	var start: Vector2 = Places.ENTRANCES.farm
	return {
		"save_version":VERSION,"seed":seed_value,"day":1,"minute":0,
		"map":"farm","x":start.x,"y":start.y,"board_reads":0,
		"energy":100,"energy_max":100,"money":500,"reason":"",
		"bag":{"shell":0,"tide_crystal":0,"copper":0,"seed":3,"bean":0,"shell_capsule":0},
		"crop":{"tilled":false,"planted":false,"wet":false,"age":0},
		"today":daily(),"old_shell":false,"recipe":false,"party":[],"battle":{},"turns":0,
		"dex":{"tide_bubble":0,"pebblet":0},"first_catch":{},"answered":false,
	}

static func fits(bag: Dictionary) -> bool:
	var slots: int = 0
	for item: String in bag:
		var count: int = bag[item]
		if count < 0 or count > STACK*SLOTS:
			return false
		if item == "shell_capsule":
			if count > STACK:
				return false
		else:
			slots += ceili(count / float(STACK))
	return slots <= SLOTS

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
				if not value is Array or value.size() > MAX_PARTY:
					return false
				for member: Variant in value:
					var pet: Dictionary = {"uid":"","species":"","hp":0,"max_hp":0}
					if not member is Dictionary or not _fill(pet,member) or pet.hp > pet.max_hp or pet.max_hp < 1:
						return false
					var i: int = target[key].size()
					if pet.uid != "c_%06d" % (i+1) or pet.species != ("tide_bubble" if i == 0 else "pebblet"):
						return false
					target[key].append(pet)
			_:
				if typeof(value) != typeof(target[key]):
					return false
				target[key] = value
	return true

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
		if raw.get("first_catch") is Dictionary and not raw.first_catch.is_empty():
			s.first_catch = {"id":"","day":0,"species":"","creature_uid":"","location":"","importance":""}
		if not _fill(s,raw) or s.save_version != VERSION:
			return {}
	if s.day < 1 or s.minute >= DAY_END or not Places.ENTRANCES.has(s.map) or not fits(s.bag):
		return {}
	if s.energy_max not in [50,100] or s.energy < 1 or s.energy > s.energy_max:
		return {}
	if s.today.shells > 63 or s.today.mined > 7 or s.today.rescued > 3 or s.today.fresh > mini(s.bag.shell,6):
		return {}
	if (s.crop.planted and not s.crop.tilled) or (not s.crop.planted and (s.crop.wet or s.crop.age > 0)):
		return {}
	if s.old_shell != s.recipe or s.recipe != (s.party.size() > 0) or s.dex.tide_bubble != (2 if s.recipe else 0):
		return {}
	if s.dex.pebblet > 2 or (s.dex.pebblet == 2) != (s.party.size() > 1):
		return {}
	var fact: Dictionary = s.first_catch
	if fact.is_empty():
		if s.answered or s.party.size() > 1:
			return {}
	elif s.party.size() < 2 or fact.id != "first_catch" or fact.day < 1 or fact.day > s.day or fact.species != "pebblet" or fact.creature_uid != s.party[1].uid or fact.location != "mine_01" or fact.importance != "IMPORTANT":
		return {}
	return s
