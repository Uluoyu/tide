## SceneRouter：场景切换 + 淡入淡出 + 加载保持（总纲 §34 autoload、Phase 0 TASK-008）。
## 用法：SceneRouter.change_scene("res://scenes/world/Farm.tscn", {"spawn": "door"})
## 流程：淡出 → 卸载旧场景 → 实例化新场景（挂到 Main 的 SceneHolder 下）→ 淡入。
## 切换期间输入被遮罩层吞掉；目标场景若定义 `func on_scene_entered(params: Dictionary)` 会被调用。
extends Node

const FADE_SECONDS: float = 0.2
const FADE_COLOR: Color = Color(0.043, 0.039, 0.063)  # 与 Theme 的 bg_panel 同系深色

var current_scene: Node = null
var current_scene_path: String = ""
var is_changing: bool = false

var _holder: Node = null
var _overlay: CanvasLayer
var _fade_rect: ColorRect
var _pending: Array[Dictionary] = []


func _ready() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	_overlay.name = "SceneRouterOverlay"
	add_child(_overlay)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = FADE_COLOR
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_fade_rect)


## 由 Main.tscn 在 _ready 时注册场景容器；未注册时退回到当前场景树根。
func register_holder(holder: Node) -> void:
	_holder = holder


## 切换到指定场景。切换中再次调用会排队，按顺序执行。
func change_scene(scene_path: String, params: Dictionary = {}, fade_seconds: float = FADE_SECONDS) -> void:
	if is_changing:
		_pending.append({"path": scene_path, "params": params, "fade": fade_seconds})
		return
	await _do_change(scene_path, params, fade_seconds)
	while not _pending.is_empty():
		var next: Dictionary = _pending.pop_front()
		await _do_change(String(next["path"]), next["params"], float(next["fade"]))


## 立即切换（无淡入淡出），用于测试与启动。
func change_scene_immediate(scene_path: String, params: Dictionary = {}) -> void:
	await _do_change(scene_path, params, 0.0)


## 独立的淡入淡出（睡觉、昏倒过场）。
func fade_out(seconds: float = FADE_SECONDS) -> void:
	await _fade_to(1.0, seconds)


func fade_in(seconds: float = FADE_SECONDS) -> void:
	await _fade_to(0.0, seconds)


func _do_change(scene_path: String, params: Dictionary, fade_seconds: float) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: 场景不存在 %s" % scene_path)
		return
	is_changing = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	EventBus.scene_change_started.emit(scene_path)
	await _fade_to(1.0, fade_seconds)

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_error("SceneRouter: 加载失败 %s" % scene_path)
		await _fade_to(0.0, fade_seconds)
		is_changing = false
		return

	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
		await current_scene.tree_exited
	current_scene = null

	var parent: Node = _holder if _holder != null else get_tree().current_scene
	if parent == null:
		parent = get_tree().root
	var instance: Node = packed.instantiate()
	parent.add_child(instance)
	current_scene = instance
	current_scene_path = scene_path
	if instance.has_method("on_scene_entered"):
		instance.call("on_scene_entered", params)

	# 给新场景一帧完成 _ready 与首帧布局，再淡入。
	await get_tree().process_frame
	await _fade_to(0.0, fade_seconds)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_changing = false
	EventBus.scene_change_finished.emit(scene_path)


func _fade_to(alpha: float, seconds: float) -> void:
	if seconds <= 0.0:
		_fade_rect.modulate.a = alpha
		return
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "modulate:a", alpha, seconds)
	await tween.finished
