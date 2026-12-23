extends RefCounted

const DOOR = Vector2(147,136)
const FIELD = Vector2(234,149)
const YUN = Vector2(190,169)
const BEACH = Vector2(140.5,220)
const CAVE = Vector2(355,174)
const SHORE = Vector2(BEACH.x,76)
const BENCH = Vector2(250,82)
const SAFE = Vector2(182,88)
const WAIT_Y = 98
const BED = Vector2(159,120)
const OUT = Vector2(240,195)
const LADDER = Vector2(50,157)
const FOE = Vector2(336,151)
const SHELLS = [Vector2(203,143),Vector2(307,158),Vector2(112,183)]
const ROCKS = [Vector2(208,158),Vector2(275,106),Vector2(143,189)]
const CRYSTAL = 2
const TOWN = Vector2(20,166)
const RETURN = Vector2(460,TOWN.y)
const SHIP = Vector2(295,187)
const SHOP = Vector2(346,151)
const LAB = Vector2(143,154)
const BOX = Vector2(320,132)
const LIFT = Vector2(90,101)
const FIELDS = [FIELD,Vector2(278,147),Vector2(234,108),Vector2(278,108)]
const ENTRANCES = {"town":RETURN + Vector2.LEFT*12,"farm":Vector2(147,152),"beach":SAFE,"mine_01":Vector2(85,157),"home":Vector2(240,162)}
const TRAVEL = {
	"town":["farm",TOWN,"town"], "return_farm":["town",RETURN,"farm"],
	"home":["farm",DOOR,"home"], "outside":["home",OUT,"farm"],
	"beach":["farm",BEACH,"beach"], "farm":["beach",SHORE,"farm"],
	"mine":["farm",CAVE,"mine_01"], "ladder":["mine_01",LADDER,"farm"]
}

# Both ends share the same lane. Keep the player's position across its width.
const PATHS = {
	"town": {"direction":Vector2.LEFT, "reverse":"return_farm", "half_width":18},
	"return_farm": {"direction":Vector2.RIGHT, "reverse":"town", "half_width":18},
	"beach": {"direction":Vector2.DOWN, "reverse":"farm", "half_width":28.5},
	"farm": {"direction":Vector2.UP, "reverse":"beach", "half_width":28.5}
}

static func nearby_path(location: String, feet: Vector2) -> String:
	for action: String in PATHS:
		if TRAVEL[action][0] != location:
			continue
		var offset: Vector2 = feet.round() - TRAVEL[action][1]
		var outward: Vector2 = PATHS[action].direction
		if absf(offset.dot(outward)) <= 28 and absf(offset.cross(outward)) <= PATHS[action].half_width:
			return action
	return ""

static func passage(location: String, feet: Vector2, motion: Vector2) -> String:
	var action: String = nearby_path(location,feet)
	if action.is_empty():
		return ""
	var outward: Vector2 = PATHS[action].direction
	var offset: Vector2 = feet - TRAVEL[action][1]
	return action if motion.dot(outward) > 0 and offset.dot(outward) >= 0 else ""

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

static func enter(s: Dictionary, location: String, action: String = "") -> void:
	s.map = location
	if location == "mine_01":
		s.depth = 1
	var p: Vector2 = ENTRANCES[location]
	if action in PATHS:
		var path: Dictionary = PATHS[action]
		var axis: Vector2 = path.direction.orthogonal()
		var offset: Vector2 = Vector2(s.x,s.y)-TRAVEL[action][1]
		var lane: float = clampf(offset.dot(axis),-path.half_width,path.half_width)
		p = TRAVEL[path.reverse][1] + path.direction*12 + axis*lane
	s.x = p.x
	s.y = p.y
