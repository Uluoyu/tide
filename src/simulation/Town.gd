extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const P = State.Places
const IDS = ["yun","man","lin"]
const NAMES = {"yun":"芸姨","man":"阿满","lin":"林叔"}
const GIFTS = {"yun":"shell","man":"bean","lin":"copper"}
const BONDS = ["陌生","认识","熟悉","朋友","亲近","挚友"]
const COMMANDS = ["buy_seed","buy_shell","upgrade","ship","sell_copper","gift","chat_npc","quest","heal","deposit","withdraw","exchange","swap"]

static func bond(s: Dictionary, id: String) -> String:
	return BONDS[mini(5,ceili(s.friends[id]/3.0))]

static func talk(s: Dictionary, id: String) -> void:
	var bit: int = 1 << IDS.find(id)
	if not s.today.talks & bit:
		s.today.talks |= bit
		s.friends[id] += 1

static func at_person(s: Dictionary, pos: Vector2, id: String) -> bool:
	if id not in IDS:
		return false
	var home: bool = id == "yun" and P.yun_home(s)
	return s.map == ("farm" if home else "town") and P.near(pos,P.resident(s,id))

static func heal(pet: Dictionary) -> void:
	pet.hp = pet.max_hp
	pet.status = ""
	pet.sleep = 0

static func valid(i: Variant, pets: Array) -> bool:
	return typeof(i) == TYPE_INT and i >= 0 and i < pets.size()

static func manage(s: Dictionary, cmd: Dictionary, pos: Vector2) -> String:
	var action: String = cmd.type
	var i: Variant = cmd.get("index")
	var j: Variant = cmd.get("other")
	var lab: bool = s.map == "town" and P.near(pos,P.LAB)
	if action == "swap":
		if not valid(i,s.party) or not valid(j,s.party) or i == j:
			return "invalid_partner"
		var first: Dictionary = s.party[i]
		s.party[i] = s.party[j]
		s.party[j] = first
		if s.preferred in [i,j]:
			s.preferred = j if s.preferred == i else i
		return ""
	if not lab and not (s.map == "home" and P.near(pos,P.BOX)):
		return "unavailable"
	match action:
		"deposit":
			if not valid(i,s.party) or s.party.size() == 1:
				return "keep_one"
			if s.box.size() >= State.MAX_BOX:
				return "box_full"
			s.box.append(s.party.pop_at(i))
			if s.preferred >= i:
				s.preferred = 0 if s.preferred == i else s.preferred-1
		"withdraw":
			if not valid(i,s.box) or s.party.size() >= State.MAX_PARTY:
				return "team_full"
			s.party.append(s.box.pop_at(i))
		"exchange":
			if not valid(i,s.party) or not valid(j,s.box):
				return "invalid_partner"
			var pet: Dictionary = s.party[i]
			s.party[i] = s.box[j]
			s.box[j] = pet
		"heal":
			if not lab or s.minute >= 840:
				return "closed"
			for pet: Dictionary in s.party:
				heal(pet)
		_: return "unavailable"
	return ""

static func perform(s: Dictionary, cmd: Dictionary, pos: Vector2, rules: Dictionary) -> String:
	var action: String = cmd.type
	var prices: Dictionary = rules.market
	match action:
		"buy_seed","buy_shell","upgrade","sell_copper":
			if s.map != "town" or not P.near(pos,P.SHOP):
				return "unavailable"
			if action == "sell_copper":
				if s.bag.copper < 1:
					return "no_item"
				s.bag.copper -= 1
				s.money += int(prices.copper)
				s.today.income += int(prices.copper)
				return ""
			if action == "upgrade" and s.pack == 2:
				return "max_pack"
			var item: String = "seed" if action == "buy_seed" else "shell_capsule"
			var cost: int = int(prices.pack[s.pack] if action == "upgrade" else prices[item])
			if s.money < cost:
				return "poor"
			s.money -= cost
			s.today.spent += cost
			if action == "upgrade":
				s.pack += 1
			else:
				s.bag[item] += 1
		"ship":
			if s.map != "farm" or not P.near(pos,P.SHIP):
				return "unavailable"
			if s.bag.bean == 0:
				return "no_item"
			s.bag.bean -= 1
			s.today.shipped += 1
		"chat_npc","gift","quest":
			var id: Variant = cmd.get("npc")
			if not id is String or not at_person(s,pos,id):
				return "unavailable"
			if action == "gift":
				var bit: int = 1 << IDS.find(id)
				var item: String = GIFTS[id]
				if s.today.gifts & bit:
					return "gifted"
				if s.bag[item] == 0:
					return "no_item"
				s.bag[item] -= 1
				if item == "shell":
					s.today.fresh = maxi(0,s.today.fresh-1)
				s.today.gifts |= bit
				s.friends[id] += 2
			elif action == "quest":
				if id != "lin" or s.repair == 2:
					return "unavailable"
				if s.repair == 1:
					if s.bag.copper < prices.repair:
						return "need_ore"
					s.bag.copper -= int(prices.repair)
					s.money += int(prices.reward)
					s.today.income += int(prices.reward)
					s.friends.lin += 3
				s.repair += 1
			talk(s,id)
		_: return manage(s,cmd,pos)
	return ""
