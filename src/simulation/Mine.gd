extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const P = State.Places
# Six connected rooms. Obstacles stay inside the tiles, leaving the crossing lanes open.
const BLOCKS = [
	[Rect2(9,6,20,12),Rect2(64,46,17,10)],
	[Rect2(20,44,23,12),Rect2(67,7,19,13)],
	[Rect2(10,7,13,15),Rect2(65,43,22,12)],
	[Rect2(12,45,15,11),Rect2(69,6,13,18)]]
const ROOMS = [Vector2(150,107),Vector2(251,107),Vector2(352,107),Vector2(150,175),Vector2(251,175),Vector2(352,175)]

static func layout(s: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([s.seed,"rooms",s.day,s.depth])
	var walls: Array = []
	var centers: Array = ROOMS.duplicate()
	for center: Vector2 in ROOMS:
		var block: Array = BLOCKS[rng.randi_range(0,BLOCKS.size()-1)]
		for r: Rect2 in block:
			var wall: Rect2 = Rect2(r.position+center-Vector2(48,30),r.size)
			if s.depth > 1:
				walls.append(wall)
	var spots: Array = []
	for i: int in 6:
		spots.append(centers.pop_at(rng.randi_range(0,centers.size()-1)))
	var rocks: Array = spots.slice(0,3) if s.depth > 1 else P.ROCKS
	var foes: Array = spots.slice(3,5) if s.depth > 1 else [P.FOE,Vector2(175,102)]
	var pair: Array = State.Registry.day_rules().wild[s.depth-1].duplicate()
	if s.depth > 1 and rng.randi_range(0,1):
		pair.reverse()
	return {"walls":walls,"rocks":rocks,"foes":foes,"species":pair,"ladder":rng.randi_range(0,1),
		"vein":spots[5] if s.depth > 1 else Vector2(391,107)}

static func mined(s: Dictionary, i: int) -> bool:
	return (s.today.mined & (1 << ((s.depth-1)*3+i))) != 0

static func gone(s: Dictionary, i: int) -> bool:
	return (s.today.gone & (1 << ((s.depth-1)*2+i))) != 0

static func hits(s: Dictionary) -> int:
	return (s.today.veins >> ((s.depth-1)*2)) & 3

static func targets(s: Dictionary, room: Dictionary) -> Dictionary:
	var result: Dictionary = {P.LADDER:"ladder"}
	for i: int in 3:
		if not mined(s,i):
			result[room.rocks[i]] = "pick"
		elif i == room.ladder and s.depth < 5:
			result[room.rocks[i]] = "descend"
	if hits(s) < 3:
		result[room.vein] = "vein"
	for i: int in 2:
		if not gone(s,i):
			result[room.foes[i]] = "encounter"
	if s.depth in [1,5]:
		result[P.LIFT] = "lift"
	return result

static func act(s: Dictionary, action: String, pos: Vector2, combat: RefCounted) -> String:
	var room: Dictionary = layout(s)
	match action:
		"encounter":
			var foe: int = P.spot(pos,room.foes)
			if foe >= 0:
				return combat.start(s,room.species[foe],foe)
		"pick":
			var rock: int = P.spot(pos,room.rocks)
			if rock >= 0:
				if mined(s,rock):
					return "already_taken"
				s.today.mined |= 1 << ((s.depth-1)*3+rock)
				s.energy -= int(combat.data.cost.pick)
				s.bag["tide_crystal" if rock == P.CRYSTAL else "copper"] += 1
				return ""
		"vein":
			if hits(s) < 3 and P.near(pos,room.vein):
				s.today.veins += 1 << ((s.depth-1)*2)
				s.energy -= int(combat.data.cost.pick)
				if hits(s) == 3:
					s.bag.copper += 3
				return ""
		"descend","lift":
			if action == "descend":
				if s.depth >= 5 or not mined(s,room.ladder) or not P.near(pos,room.rocks[room.ladder]):
					return "unavailable"
				s.depth += 1
				s.deepest = maxi(s.deepest,s.depth)
			else:
				if not P.near(pos,P.LIFT) or s.depth not in [1,5]:
					return "unavailable"
				if s.repair != 2 or s.deepest < 5:
					return "lift_locked"
				s.depth = 6-s.depth
			s.x = 85.0
			s.y = 157.0
			return ""
	return "unavailable"
