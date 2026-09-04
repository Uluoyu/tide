## AudioManager：音频单例（总纲 §31）。Phase 0 为可运行的空实现：三条总线 + 音乐交叉淡入淡出 + SFX 池。
## 音频资源在 Phase 9 补齐；现在接口先定型，表现层可以开始调用而不报错。
extends Node

const BUS_MASTER: String = "Master"
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const SFX_POOL_SIZE: int = 8
const MUSIC_FADE_SECONDS: float = 1.0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _current_music_path: String = ""


func _ready() -> void:
	_ensure_buses()
	_music_a = _make_player(BUS_MUSIC)
	_music_b = _make_player(BUS_MUSIC)
	_active_music = _music_a
	for _i: int in range(SFX_POOL_SIZE):
		_sfx_pool.append(_make_player(BUS_SFX))


## 播放音乐，与当前曲目交叉淡入淡出；同一路径重复调用不打断。
func play_music(path: String, fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	if path == _current_music_path:
		return
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return
	_current_music_path = path
	var incoming: AudioStreamPlayer = _music_b if _active_music == _music_a else _music_a
	var outgoing: AudioStreamPlayer = _active_music
	incoming.stream = stream
	incoming.volume_db = -40.0
	incoming.play()
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(incoming, "volume_db", 0.0, fade_seconds)
	if outgoing.playing:
		tween.tween_property(outgoing, "volume_db", -40.0, fade_seconds)
		tween.chain().tween_callback(outgoing.stop)
	_active_music = incoming


func stop_music(fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	_current_music_path = ""
	if not _active_music.playing:
		return
	var tween: Tween = create_tween()
	tween.tween_property(_active_music, "volume_db", -40.0, fade_seconds)
	tween.tween_callback(_active_music.stop)


## 播放一次性音效；pitch_variation 给脚步/敲击等重复音加随机变调避免机械感。
func play_sfx(path: String, volume_db: float = 0.0, pitch_variation: float = 0.0) -> void:
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


## 设置总线音量（0.0 ~ 1.0 线性），供设置界面使用。
func set_bus_volume(bus: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))
	AudioServer.set_bus_mute(idx, linear <= 0.0001)


func get_bus_volume(bus: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx < 0:
		return 1.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


## 未配置 default_bus_layout 时在运行期补齐 Music / SFX 总线，保证接口可用。
func _ensure_buses() -> void:
	for bus: String in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus)
		AudioServer.set_bus_send(idx, BUS_MASTER)


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load_stream(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("AudioManager: 音频资源不存在 %s" % path)
		return null
	return load(path) as AudioStream
