extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const Tide = preload("res://src/time/TideSystem.gd")
const SEASONS: Array[String] = ["春", "夏", "秋", "冬"]
const Coast = preload("res://src/time/Coast.gd")
const Day = preload("res://src/simulation/DayActions.gd")
var day: Day
var tides: Tide

func _init(config: Dictionary) -> void:
	tides = Tide.new(config.windows)
	day = Day.new(config.rules)

func initial(seed_value: int, player: String = "小满", look: int = 0, starter: String = "tide_bubble") -> Dictionary:
	return State.create(seed_value,player,look,starter)

func date_text(day: int) -> String:
	var index: int = (day - 1) % 112
	return "%s %02d" % [SEASONS[floori(index / 28.0)], index % 28 + 1]

func clock_text(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0 + 6) % 24, minute % 60]

func tide(state: Dictionary) -> String:
	return Tide.phase(state.minute, tides.schedule(state.seed, state.day))

func window_index(s: Dictionary) -> int:
	return int(s.minute >= tides.schedule(s.seed,s.day)[1].x - Tide.BUFFER)

func _advance(s: Dictionary, amount: int, events: Array) -> void:
	var today: Array[Vector2i] = tides.schedule(s.seed,s.day)
	var previous: String = Tide.phase(s.minute,today)
	for m: int in range(s.minute+1,mini(State.DAY_END,s.minute+amount)+1):
		s.minute = m
		var phase: String = Tide.phase(m,today)
		if phase != previous:
			events.append(phase)
			previous = phase
		if s.map == "beach" and phase in ["high","flooding"]:
			var i: int = int(m >= today[1].x)
			if roundf(s.y) >= Coast.shoreline(roundf(s.x),m,today[i]):
				State.Places.enter(s,"beach")
				if not s.today.rescued & (1 << i):
					s.today.rescued |= 1 << i
					if s.today.fresh > 0:
						s.bag.shell -= 1
						s.today.fresh -= 1
					events.append("rescued")

func step(state: Dictionary, command: Dictionary) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	var events: Array = []
	var error: String = ""
	var action: String = command.get("type","") if command.get("type") is String else ""
	var pos: Variant = command.get("position",Vector2(s.x,s.y))
	if not pos is Vector2 or not pos.is_finite():
		return {"state":state,"events":[],"error":"invalid_position"}
	s.x = pos.x
	s.y = pos.y
	if not s.battle.is_empty():
		error = day.combat.turn(s,action,events,command.get("index"))
		if error.is_empty():
			_advance(s,int(day.rules.battle.minutes),events)
	elif action in Day.Town.COMMANDS:
		error = Day.Town.perform(s,command,pos,day.rules)
		events.append(action)
	elif action in ["evolve","set_lead"]:
		error = day.manage_partner(s,action,command.get("index"))
		events.append(action)
	elif action == "advance":
		var amount: Variant = command.get("minutes")
		if typeof(amount) != TYPE_INT or amount <= 0 or amount > State.DAY_END:
			error = "invalid_minutes"
		else:
			_advance(s,amount,events)
	elif action == "read_board":
		s.board_reads += 1
		events.append("board_read")
	else:
		error = day.perform(s,action,pos,window_index(s) if tide(s) == "low" else -1)
		events.append(action)
	if not State.fits(s.bag,s.pack):
		error = "full"
	if not error.is_empty():
		return {"state":state,"events":[],"error":error}
	var reason: String = ""
	if "wiped" in events:
		reason = "wiped"
	elif s.energy <= 0:
		reason = "exhausted"
	elif s.minute >= State.DAY_END:
		reason = "late"
	elif action == "sleep":
		reason = "sleep"
	if not reason.is_empty():
		day.finish_day(s,reason,events)
	return {"state":s,"events":events,"error":""}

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
