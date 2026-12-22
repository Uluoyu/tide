extends Node2D

const Harbor = preload("res://scenes/main/Main.tscn")
const World = preload("res://scenes/world/WorldSample.gd")
const Battle = preload("res://scenes/battle/BattleSample.gd")
var current: Node2D
var selected: int = 1

func _ready() -> void:
	open_sample(1)

func open_sample(number: int) -> void:
	if current:
		remove_child(current)
		current.queue_free()
	selected = number
	match number:
		0:
			current = Harbor.instantiate()
		5:
			current = Battle.new()
		_:
			current = World.new(number)
	if number != 0:
		current.request_scene.connect(open_sample)
	add_child(current)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.keycode
	if key >= KEY_0 and key <= KEY_5:
		open_sample(key - KEY_0)
	elif key == KEY_TAB:
		open_sample(selected % 5 + 1)
	elif selected and key == KEY_R:
		open_sample(selected)
	elif selected:
		current.handle(key)
	else:
		return
	get_viewport().set_input_as_handled()
