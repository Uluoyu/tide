extends RefCounted

const BUFFER: int = 40
var windows: Array

func _init(base_windows: Array) -> void:
	windows = base_windows.duplicate(true)

# One derived stream per purpose/day. Reading the forecast cannot advance gameplay RNG.
func schedule(world_seed: int, day: int) -> Array[Vector2i]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world_seed, "tide", day])
	var shift: int = 0 if day == 1 else rng.randi_range(-20, 20)
	var result: Array[Vector2i] = []
	for pair: Array in windows:
		result.append(Vector2i(int(pair[0]) + shift, int(pair[1]) + shift))
	return result

static func phase(minute: int, today: Array[Vector2i]) -> String:
	for window: Vector2i in today:
		if minute < window.x - BUFFER:
			break
		if minute < window.x:
			return "ebbing"
		if minute < window.y:
			return "low"
		if minute < window.y + BUFFER:
			return "flooding"
	return "high"
