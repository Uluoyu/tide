## 玩家控制器 (§68 §7 TASK-007)
## 8 方向移动 + 交互。仅负责移动/动画/碰撞/交互, 不涉及时间/潮汐/存档 (§68)。
## 视觉与碰撞体由代码生成 (原型阶段无美术资源)。
class_name PlayerController
extends CharacterBody2D

const SPEED: float = 150.0
const BODY_SIZE := Vector2(20, 28)
const INTERACT_RADIUS: float = 26.0

var _interactables: Array[Node] = []
var facing: Vector2 = Vector2.DOWN


func _ready() -> void:
	add_to_group("player")
	_build_body()
	_build_interactor()
	GameManager.register_player(self)


func _build_body() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = BODY_SIZE
	shape.shape = rect
	add_child(shape)

	var visual := Polygon2D.new()
	var hx := BODY_SIZE.x * 0.5
	var hy := BODY_SIZE.y * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)
	])
	visual.color = Color(0.95, 0.85, 0.6)
	add_child(visual)


func _build_interactor() -> void:
	var area := Area2D.new()
	area.name = "Interactor"
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = INTERACT_RADIUS
	shape.shape = circle
	area.add_child(shape)
	add_child(area)
	area.area_entered.connect(_on_area_entered)
	area.area_exited.connect(_on_area_exited)


func _on_area_entered(area: Area2D) -> void:
	var target := _interactable_from(area)
	if target != null and not _interactables.has(target):
		_interactables.append(target)


func _on_area_exited(area: Area2D) -> void:
	var target := _interactable_from(area)
	if target != null:
		_interactables.erase(target)


func _interactable_from(area: Area2D) -> Node:
	# 交互目标本身或其父节点属于 "interactable" 组。
	if area.is_in_group("interactable"):
		return area
	var parent := area.get_parent()
	if parent != null and parent.is_in_group("interactable"):
		return parent
	return null


func _physics_process(_delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input * SPEED
	if input != Vector2.ZERO:
		facing = input.normalized()
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("sleep"):
		EventBus.request_sleep.emit()


func _try_interact() -> void:
	var nearest := _nearest_interactable()
	if nearest != null and nearest.has_method("interact"):
		nearest.interact(self)


func _nearest_interactable() -> Node:
	var best: Node = null
	var best_d := INF
	for node in _interactables:
		if not is_instance_valid(node):
			continue
		var d := global_position.distance_squared_to((node as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = node
	return best
