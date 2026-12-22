extends RefCounted

const VERSION: int = 1
const DAY_END: int = 1200
const SPAWN: Vector2 = Vector2(226, 154)

static func create(seed_value: int) -> Dictionary:
	return {
		"save_version": VERSION, "seed": seed_value, "day": 1, "minute": 0,
		"x": SPAWN.x, "y": SPAWN.y, "board_reads": 0,
	}

# JSON reads all numbers as floats. Reject fractional counters before conversion.
static func decode(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var state: Dictionary = create(0)
	for key: String in state:
		var number: Variant = raw.get(key)
		if typeof(number) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(number)):
			return {}
		if key in ["x", "y"]:
			state[key] = float(number)
		elif number == int(number):
			state[key] = int(number)
		else:
			return {}
	if state.save_version != VERSION or state.day < 1 or state.board_reads < 0:
		return {}
	if state.minute < 0 or state.minute >= DAY_END or state.seed < 0 or state.seed > 4294967295:
		return {}
	return state
