extends RefCounted

# Same stepped edge for rendering, collision, gathering and rescue.
static func shoreline(x: float, minute: int, window: Vector2i) -> int:
	var distance: int = maxi(window.x - minute, minute - window.y)
	var low: float = 1.0 - clampf(distance / 40.0, 0.0, 1.0)
	var column: int = floori(x / 3.0)
	return roundi(109 + 96 * low + 6 * sin(column * 0.185) + 4 * cos(column * 0.391))

static func in_pool(point: Vector2) -> bool:
	for center: Vector2 in [Vector2(49,105), Vector2(347,139), Vector2(418,104)]:
		if ((point-center) / Vector2(31,16)).length_squared() < 1:
			return true
	return false
