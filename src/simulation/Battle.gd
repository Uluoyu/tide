extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const Mine = preload("res://src/simulation/Mine.gd")
const FOE = "pebblet"
const ATTACKS = ["attack","strong","skill","guard"]
const STATUS = {"":"","burn":"灼伤","sleep":"睡眠","para":"麻痹"}
const TYPES = {"tide":"潮","fire":"火","kelp":"藻","rock":"岩","volt":"电","gale":"风","relic":"灵","lumen":"光"}
var data: Dictionary

func _init(config: Dictionary) -> void:
	data = config

func stat(species: String, key: String, level: int = 5) -> int:
	return State.stat(species,key,level)

func recruit(s: Dictionary, species: String, hp: int, level: int = 5) -> String:
	var number: int = 1
	for pet: Dictionary in s.party+s.box:
		number = maxi(number,pet.uid.trim_prefix("c_").to_int()+1)
	var uid: String = "c_%06d" % number
	var pet: Dictionary = State.member(species,uid,level,s.day,0 if number == 1 else s.depth)
	pet.hp = hp
	if s.party.size() == State.MAX_PARTY:
		if s.box.size() >= State.MAX_BOX:
			return ""
		s.box.append(pet)
	else:
		s.party.append(pet)
	s.dex[species] = 2
	return uid

static func lead(s: Dictionary) -> int:
	if not s.party.is_empty() and s.party[s.preferred].hp > 0:
		return s.preferred
	for i: int in s.party.size():
		if s.party[i].hp > 0:
			return i
	return -1

static func stages() -> Dictionary:
	return {"atk":0,"def":0,"spd":0}

func start(s: Dictionary, kind: String = FOE, which: int = 0) -> String:
	if Mine.gone(s,which):
		return "gone"
	var active: int = lead(s)
	if active < 0:
		return "need_partner" if s.party.is_empty() else "need_aid"
	var level: int = 4+s.depth
	s.battle = State.member(kind,"wild",level,s.day,s.depth)
	s.battle.merge({"which":which,"attempts":0,"active":active,"used":[active],"ally":stages(),"wild":stages(),"last_move":""})
	s.dex[kind] = maxi(1,s.dex[kind])
	return ""

func chance(hp: int, kind: String = FOE, level: int = 5, status: String = "") -> float:
	var rate: float = data.species[kind].catch_rate
	if rate == 0:
		return 0.0
	var total: float = 3.0 * stat(kind,"hp",level)
	var boost: float = 2.0 if status == "sleep" else (1.0 if status.is_empty() else 1.5)
	return clampf((total - 2.0*hp) * rate * boost / total / 255.0,0.02,1.0)

static func multiplier(stage: int) -> float:
	return maxf(2,2+stage)/maxf(2,2-stage)

func _speed(pet: Dictionary, mods: Dictionary) -> float:
	return stat(pet.species,"spd",pet.level)*multiplier(mods.spd)*(0.5 if pet.status == "para" else 1.0)

func _power(user: Dictionary, target: Dictionary, move: Dictionary, own: Dictionary, other: Dictionary) -> float:
	if move.power == 0:
		return 0.0
	var atk: float = stat(user.species,"atk",user.level)*multiplier(own.atk)
	var defense: float = stat(target.species,"def",target.level)*multiplier(other.def)
	var base: float = (2.0*user.level/5+2)*move.power*atk/defense/50+2
	if data.species[user.species].type == move.type:
		base *= data.battle.stab
	return base*data.types[move.type].get(data.species[target.species].type,1.0)

func choose(f: Dictionary, ally: Dictionary, rng: RandomNumberGenerator) -> int:
	var moves: Array = data.species[f.species].moves
	if rng.randf() < 0.10:
		return rng.randi_range(2,3)
	var weights: PackedFloat32Array = []
	for i: int in 2:
		weights.append(maxf(0.3,_power(f,ally,data.moves[moves[i]],f.wild,f.ally)))
	return rng.rand_weighted(weights)

static func change(mods: Dictionary, key: String, delta: int) -> void:
	mods[key] = clampi(mods[key]+delta,-6,6)

func _strike(user: Dictionary, target: Dictionary, slot: int, own: Dictionary, other: Dictionary, rng: RandomNumberGenerator, events: Array) -> void:
	if user.status == "sleep" or (user.status == "para" and rng.randf() < 0.25):
		events.append("skip_"+user.status)
		return
	var move: Dictionary = data.moves[data.species[user.species].moves[slot]]
	var value: float = _power(user,target,move,own,other)
	if value > 0:
		value *= rng.randf_range(data.battle.min_roll,1.0)
		if rng.randf() < data.battle.critical:
			value *= data.battle.critical_multiplier
			events.append("critical")
		target.hp = maxi(0,target.hp-maxi(1,floori(value)))
	if target.hp == 0:
		return
	var effect: String = move.get("effect","")
	match effect:
		"boost": change(own,"atk",1)
		"guard": change(own,"def",1)
		"weaken": change(other,"atk",-1)
		"slow": change(other,"spd",-1)
		"sleep","burn","para":
			if not target.status.is_empty() or rng.randf() > (0.65 if effect == "sleep" else 0.45):
				return
			target.status = effect
			target.sleep = 2 if effect == "sleep" else 0
		_: return
	events.append(effect)

static func end_status(pet: Dictionary) -> void:
	if pet.status == "burn":
		pet.hp = maxi(0,pet.hp-maxi(1,floori(pet.max_hp/8.0)))
	elif pet.status == "sleep":
		pet.sleep -= 1
		if pet.sleep == 0:
			pet.status = ""

func _capture(s: Dictionary, events: Array) -> void:
	var f: Dictionary = s.battle
	var boxed: bool = s.party.size() == State.MAX_PARTY
	var uid: String = recruit(s,f.species,f.hp,f.level)
	var pet: Dictionary = State.find_pet(s,uid)
	pet.status = f.status
	pet.sleep = f.sleep
	s.today.caught = true
	s.today.last_catch = f.species
	events.append("caught")
	if boxed:
		events.append("boxed")
	if s.first_catch.is_empty():
		s.first_catch = {"id":"first_catch","day":s.day,"species":f.species,"creature_uid":uid,
			"location":"mine_%02d" % s.depth,"importance":"IMPORTANT"}

func _experience(s: Dictionary, events: Array) -> void:
	var f: Dictionary = s.battle
	var pool: float = data.species[f.species].base_exp*f.level/7.0/f.used.size()
	for i: int in s.party.size():
		var pet: Dictionary = s.party[i]
		if pet.hp == 0 or pet.level == 50:
			continue
		pet.exp = mini(125000,pet.exp+floori(pool*(1.0 if i in f.used else 0.5)))
		while pet.level < 50 and pet.exp >= (pet.level+1)**3:
			pet.level += 1
			var top: int = stat(pet.species,"hp",pet.level)
			pet.hp += top-pet.max_hp
			pet.max_hp = top
			s.today.levels += 1
			events.append("level_up")
	events.append("exp")

static func _switch(f: Dictionary, index: int) -> void:
	f.active = index
	f.ally = stages()
	if index not in f.used:
		f.used.append(index)

func turn(s: Dictionary, action: String, events: Array, index: Variant = null) -> String:
	var f: Dictionary = s.battle
	var ally: Dictionary = s.party[f.active]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([s.seed,"battle",s.day,s.turns])
	var slot: int = ATTACKS.find(action)
	match action:
		"switch":
			if typeof(index) != TYPE_INT or index < 0 or index >= s.party.size() or index == f.active or s.party[index].hp == 0:
				return "invalid_partner"
			_switch(f,index)
			ally = s.party[index]
			events.append("switched")
		"throw":
			if s.party.size() >= State.MAX_PARTY and s.box.size() >= State.MAX_BOX:
				return "party_full"
			var odds: float = chance(f.hp,f.species,f.level,f.status)
			if odds == 0:
				return "protected"
			if s.bag.shell_capsule == 0:
				return "no_capsule"
			s.bag.shell_capsule -= 1
			if rng.randf() < odds:
				_capture(s,events)
			else:
				events.append("missed")
		"escape":
			var odds: float = (_speed(ally,f.ally)*128.0/maxf(1,_speed(f,f.wild))+30*f.attempts)/256.0
			if rng.randf() < clampf(odds,0.5,1.0):
				events.append("escaped")
			else:
				f.attempts += 1
				events.append("blocked")
		_:
			if slot < 0:
				return "in_battle"
	s.turns += 1
	if not ("caught" in events or "escaped" in events):
		var speed: float = _speed(ally,f.ally)-_speed(f,f.wild)
		var first: bool = speed > 0 or (speed == 0 and rng.randf() < 0.5)
		for player: bool in [first,not first]:
			if player and slot >= 0:
				_strike(ally,f,slot,f.ally,f.wild,rng,events)
			elif not player:
				if f.species in ["crane","ember"] and f.hp*4 < f.max_hp and f.status != "sleep" and rng.randf() < 0.30:
					events.append("fled")
					break
				var enemy: int = choose(f,ally,rng)
				f.last_move = data.moves[data.species[f.species].moves[enemy]].name
				_strike(f,ally,enemy,f.wild,f.ally,rng,events)
			if ally.hp == 0 or f.hp == 0:
				break
		end_status(f)
		end_status(ally)
		if ally.hp == 0:
			var next: int = lead(s)
			if next == -1:
				events.append("wiped")
			else:
				_switch(f,next)
				events.append("relief")
		if f.hp == 0 and "wiped" not in events and "fled" not in events:
			events.append("won")
			_experience(s,events)
	if "caught" in events or "won" in events or "fled" in events:
		s.today.gone |= 1 << ((s.depth-1)*2+f.which)
	if Mine.gone(s,f.which) or "escaped" in events or "wiped" in events:
		s.battle = {}
	return ""
