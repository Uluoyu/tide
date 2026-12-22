extends RefCounted

const Simulation = preload("res://src/simulation/Simulation.gd")
const Registry = preload("res://autoload/DataRegistry.gd")
const Store = preload("res://autoload/SaveStore.gd")

signal committed(events: Array)

var sim: Simulation = Simulation.new(Registry.time_config())
var state: Dictionary
var store: Store

func _init(seed_value: int, directory: String) -> void:
	state = sim.initial(seed_value)
	store = Store.new(directory)

func dispatch(command: Dictionary) -> void:
	var result: Dictionary = sim.step(state, command)
	if result.error.is_empty():
		state = result.state
		committed.emit(result.events)

func restore() -> bool:
	var loaded: Dictionary = store.read()
	if loaded.is_empty():
		return false
	state = loaded
	committed.emit(["loaded"])
	return true
