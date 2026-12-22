extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const Tide = preload("res://src/time/TideSystem.gd")
const SEASONS: Array[String] = ["春", "夏", "秋", "冬"]
var tides: Tide

func _init(config: Dictionary) -> void:
	tides = Tide.new(config.windows)

func initial(seed_value: int) -> Dictionary:
	return State.create(seed_value)

func date_text(day: int) -> String:
	var index: int = (day - 1) % 112
	return "%s %02d" % [SEASONS[floori(index / 28.0)], index % 28 + 1]

func clock_text(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0 + 6) % 24, minute % 60]

func tide(state: Dictionary) -> String:
	return Tide.phase(state.minute, tides.schedule(state.seed, state.day))

func step(state: Dictionary, command: Dictionary) -> Dictionary:
	var result: Dictionary = {"state": state, "events": [], "error": ""}
	var updated: Dictionary = state.duplicate()
	match command.get("type"):
		"advance":
			var amount: Variant = command.get("minutes")
			if typeof(amount) != TYPE_INT or amount <= 0 or amount > State.DAY_END:
				result.error = "invalid_minutes"
				return result
			var today: Array[Vector2i] = tides.schedule(state.seed, state.day)
			var previous: String = Tide.phase(state.minute, today)
			for m: int in range(state.minute + 1, mini(State.DAY_END, state.minute + amount) + 1):
				updated.minute = m
				var phase: String = Tide.phase(m, today)
				if phase != previous:
					result.events.append(phase)
					previous = phase
			if updated.minute == State.DAY_END:
				updated.day += 1
				updated.minute = 0
				updated.x = State.SPAWN.x
				updated.y = State.SPAWN.y
				result.events.append("day_started")
		"read_board":
			updated.board_reads += 1
			result.events.append("board_read")
		_:
			result.error = "unknown_command"
			return result
	result.state = updated
	return result

func replay(start: Dictionary, commands: Array) -> Array[Dictionary]:
	var current: Dictionary = start
	var trace: Array[Dictionary] = []
	for command: Dictionary in commands:
		var result: Dictionary = step(current, command)
		trace.append(result)
		if not result.error.is_empty():
			break
		current = result.state
	return trace
