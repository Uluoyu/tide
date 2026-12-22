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
const ENTRANCES = {"farm":Vector2(147,152),"beach":SAFE,"mine_01":Vector2(85,157),"home":Vector2(240,162)}
const TRAVEL = {
	"home":["farm",DOOR,"home"], "outside":["home",OUT,"farm"],
	"beach":["farm",BEACH,"beach"], "farm":["beach",SHORE,"farm"],
	"mine":["farm",CAVE,"mine_01"], "ladder":["mine_01",LADDER,"farm"]
}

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
	var p: Vector2 = ENTRANCES[location]
	s.x = p.x
	s.y = p.y
