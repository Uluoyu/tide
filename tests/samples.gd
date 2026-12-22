extends RefCounted

func press(gallery: Node, key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	gallery._input(event)

func exercise(gallery: Node, check: Callable) -> void:
	check.call(gallery.current.index == 1, "farm is the first sample")
	var goals: Array = [[],[Vector2(211,166),Vector2(313,119)],
		[Vector2(203,143),Vector2(307,158),Vector2(112,183)],
		[Vector2(145,69),Vector2(252,166)],
		[Vector2(190,158),Vector2(336,151),Vector2(50,157)]]
	for index: int in range(1,5):
		gallery.open_sample(index)
		var scene: Node = gallery.current
		var spawn: Vector2 = scene.feet
		check.call(scene.can_walk(spawn), "valid starting tile for scene %d" % index)
		check.call(reachable(scene, goals[index]), "all interaction routes open in scene %d" % index)
		Input.action_press("move_down")
		scene._physics_process(1.0/60.0)
		Input.action_release("move_down")
		check.call(scene.feet.y > spawn.y, "player can leave spawn in scene %d" % index)
	gallery.open_sample(1)
	var farm: Node = gallery.current
	check.call(not farm.can_walk(Vector2(145,100)), "house blocks movement")
	check.call(not farm.can_walk(Vector2(313,143)), "tree trunk blocks movement")
	check.call(farm.can_walk(Vector2(313,119)), "can walk behind canopy")
	farm.feet = Vector2(211,166)
	press(gallery, KEY_E)
	press(gallery, KEY_E)
	check.call(farm.watered.size() == 1, "watering a plot twice is idempotent")
	press(gallery, KEY_2)
	var beach: Node = gallery.current
	check.call(beach.index == 2, "beach shortcut")
	var shell: Vector2 = beach.shells[0]
	check.call(beach.can_walk(shell), "low tide exposes shell")
	beach.feet = shell
	press(gallery, KEY_E)
	press(gallery, KEY_E)
	check.call(beach.picked.size() == 1, "one shell per spot")
	press(gallery, KEY_T)
	check.call(beach.minute >= 300, "fast forward to flooding")
	beach.advance(40)
	check.call(not beach.can_walk(shell) and beach.can_walk(beach.feet), "rising water returns player to safety")
	check.call(beach.rescues == 1, "one rescue per window")
	press(gallery, KEY_3)
	var town: Node = gallery.current
	check.call(town.can_walk(Vector2(145,69)), "path behind shop")
	press(gallery, KEY_E)
	check.call(town.talking, "speak to aunt Yun")
	press(gallery, KEY_ESCAPE)
	check.call(not town.talking, "dismiss dialogue")
	press(gallery, KEY_4)
	var mine: Node = gallery.current
	press(gallery, KEY_L)
	check.call(not mine.lit, "portable light toggle")
	press(gallery, KEY_E)
	check.call(mine.ore == 1, "break copper rock")
	mine.feet = mine.creature + Vector2(2, 0)
	press(gallery, KEY_E)
	var battle: Node = gallery.current
	check.call(battle.index == 5, "approach brings up encounter")
	press(gallery, KEY_RIGHT)
	check.call(battle.slot == 1, "move selection")
	press(gallery, KEY_E)
	check.call(battle.hp < 40 and battle.busy(), "attack starts animation and settles damage")
	var hp: int = battle.hp
	press(gallery, KEY_E)
	check.call(battle.hp == hp, "no duplicate commands during animation")
	press(gallery, KEY_F)
	check.call(battle.speed > 1, "animation speed toggle")
	battle.finish_animation()
	press(gallery, KEY_Q)
	check.call(battle.capsules == 1, "one capsule spent per throw")
	check.call(battle.captured, "weakened wild creature captured in sample")
	press(gallery, KEY_Q)
	check.call(battle.capsules == 1, "no double-spend while throwing")
	battle.finish_animation()
	press(gallery, KEY_V)
	check.call(not battle.detailed, "walk frame comparison")
	for i: int in range(3):
		press(gallery, KEY_C)
		check.call(battle.species == (i+1)%3, "compare all starters")
	press(gallery, KEY_0)
	check.call(gallery.current.has_method("interact"), "original harbor accessible")
	press(gallery, KEY_1)
	check.call(gallery.current.index == 1, "return to farm")

# Check the actual collision map without teleporting across walls.
func reachable(scene: Node, goals: Array) -> bool:
	var todo: Array[Vector2] = [scene.feet]
	var visited: Dictionary = {scene.feet: true}
	var missing: Array = goals.duplicate()
	while not todo.is_empty():
		var point: Vector2 = todo.pop_back()
		for i: int in range(missing.size()-1,-1,-1):
			if point.distance_to(missing[i]) <= 5.0:
				missing.remove_at(i)
		if missing.is_empty():
			return true
		for axis: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var end: Vector2 = point + axis*6
			if visited.has(end):
				continue
			for n: int in range(1,7):
				if not scene.can_walk(point+axis*n):
					break
				if n == 6:
					visited[end] = true
					todo.append(end)
	return false
