extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const FOE = "pebblet"
var data: Dictionary

func _init(config: Dictionary) -> void:
	data = config

func stat(species: String, key: String) -> int:
	var level: int = int(data.battle.level)
	return floori(data.species[species][key] * 2.0 * level / 100.0) + (level + 10 if key == "hp" else 5)

func recruit(s: Dictionary, species: String, hp: int) -> String:
	var uid: String = "c_%06d" % (s.party.size()+1)
	s.party.append({"species":species,"uid":uid,"hp":hp,"max_hp":stat(species,"hp")})
	s.dex[species] = 2
	return uid

static func lead(s: Dictionary) -> int:
	for i: int in s.party.size():
		if s.party[i].hp > 0:
			return i
	return -1

func start(s: Dictionary) -> String:
	if s.today.wild_gone:
		return "gone"
	if lead(s) < 0:
		return "need_partner" if s.party.is_empty() else "need_aid"
	s.battle = {"hp":stat(FOE,"hp"),"attempts":0,"active":lead(s)}
	s.dex.pebblet = maxi(1,s.dex.pebblet)
	return ""

func chance(hp: int) -> float:
	var rate: float = data.species[FOE].catch_rate
	if rate == 0:
		return 0.0
	var total: float = 3.0 * stat(FOE,"hp")
	return clampf((total - 2.0*hp) * rate / total / 255.0,0.02,1.0)

func damage(attacker: String, defender: String, slot: int, rng: RandomNumberGenerator) -> int:
	var profile: Dictionary = data.species[attacker]
	var move: Dictionary = data.moves[profile.moves[slot]]
	var cfg: Dictionary = data.battle
	var value: float = (2.0 * cfg.level / 5 + 2) * move.power * stat(attacker,"atk") / stat(defender,"def") / 50 + 2
	if profile.type == move.type:
		value *= cfg.stab
	value *= data.types[move.type].get(data.species[defender].type,1.0)
	value *= rng.randf_range(cfg.min_roll,1.0)
	if rng.randf() < cfg.critical:
		value *= cfg.critical_multiplier
	return maxi(1,floori(value))

func _capture(s: Dictionary) -> void:
	var uid: String = recruit(s,FOE,s.battle.hp)
	s.today.caught = true
	if s.first_catch.is_empty():
		s.first_catch = {"id":"first_catch","day":s.day,"species":FOE,"creature_uid":uid,
			"location":s.map,"importance":"IMPORTANT"}

func turn(s: Dictionary, action: String, events: Array) -> String:
	var fight: Dictionary = s.battle
	var ally: Dictionary = s.party[fight.active]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([s.seed,"battle",s.day,s.turns])
	var attack: bool = action in ["attack","strong"]
	match action:
		"throw":
			if s.party.size() >= State.MAX_PARTY:
				return "party_full"
			if chance(fight.hp) == 0:
				return "protected"
			if s.bag.shell_capsule == 0:
				return "no_capsule"
			s.bag.shell_capsule -= 1
			if rng.randf() < chance(fight.hp):
				_capture(s)
				events.append("caught")
			else:
				events.append("missed")
		"escape":
			var odds: float = (stat(ally.species,"spd") * 128.0 / stat(FOE,"spd") + 30 * fight.attempts) / 256.0
			if rng.randf() < clampf(odds,0.5,1.0):
				events.append("escaped")
			else:
				fight.attempts += 1
				events.append("blocked")
		_:
			if not attack:
				return "in_battle"
	s.turns += 1
	if not ("caught" in events or "escaped" in events):
		var first: bool = stat(ally.species,"spd") > stat(FOE,"spd")
		if stat(ally.species,"spd") == stat(FOE,"spd"):
			first = rng.randf() < 0.5
		for player: bool in [first,not first]:
			if player:
				if not attack:
					continue
				fight.hp = maxi(0,fight.hp-damage(ally.species,FOE,int(action == "strong"),rng))
				if fight.hp == 0:
					events.append("won")
					break
			else:
				ally.hp = maxi(0,ally.hp-damage(FOE,ally.species,rng.randi_range(0,1),rng))
				if ally.hp == 0:
					fight.active = lead(s)
					events.append("wiped" if fight.active < 0 else "relief")
					break
	if "caught" in events or "won" in events:
		s.today.wild_gone = true
	if s.today.wild_gone or "escaped" in events or "wiped" in events:
		s.battle = {}
	return ""
