extends RefCounted

const DOOR = Vector2(147,136)
const FIELD = Vector2(234,149)
const YUN = Vector2(190,169)
const BEACH = Vector2(142,216)
const CAVE = Vector2(355,174)
const SHORE = Vector2(142,80)
const BENCH = Vector2(250,82)
const SAFE = Vector2(182,88)
const BED = Vector2(159,120)
const OUT = Vector2(240,195)
const LADDER = Vector2(50,157)
const FOE = Vector2(336,151)
const SHELLS = [Vector2(203,143),Vector2(307,158),Vector2(112,183)]
const ROCKS = [Vector2(208,158),Vector2(275,106),Vector2(143,189)]
const CRYSTAL = 2
const TOWN = Vector2(70,166)
const RETURN = Vector2(239,203)
const SHIP = Vector2(295,187)
const SHOP = Vector2(346,151)
const LAB = Vector2(143,154)
const BOX = Vector2(320,132)
const LIFT = Vector2(90,101)
const FIELDS = [FIELD,Vector2(278,147),Vector2(234,108),Vector2(278,108)]
const ENTRANCES = {"town":Vector2(237,191),"farm":Vector2(147,152),"beach":SAFE,"mine_01":Vector2(85,157),"home":Vector2(240,162)}
const TRAVEL = {
	"town":["farm",TOWN,"town"], "return_farm":["town",RETURN,"farm"],
	"home":["farm",DOOR,"home"], "outside":["home",OUT,"farm"],
	"beach":["farm",BEACH,"beach"], "farm":["beach",SHORE,"farm"],
	"mine":["farm",CAVE,"mine_01"], "ladder":["mine_01",LADDER,"farm"]
}

static func resident(s: Dictionary, id: String) -> Vector2:
	var evening: bool = s.minute >= 660
	match id:
		"yun": return YUN if s.minute < 300 or evening or not s.recipe else Vector2(109,174)
		"man": return Vector2(393,188) if evening else Vector2(395,151)
		_: return Vector2(283,181) if evening else Vector2(245,121)

static func yun_home(s: Dictionary) -> bool:
	return resident(s,"yun") == YUN

static func near(point: Vector2, target: Vector2) -> bool:
	return point.distance_to(target) < 32

static func spot(point: Vector2, targets: Array) -> int:
	var best: int = -1
	for i: int in targets.size():
		if near(point,targets[i]) and (best == -1 or point.distance_to(targets[i]) < point.distance_to(targets[best])):
			best = i
	return best

static func enter(s: Dictionary, location: String) -> void:
	s.map = location
	if location == "mine_01":
		s.depth = 1
	var p: Vector2 = ENTRANCES[location]
	s.x = p.x
	s.y = p.y
