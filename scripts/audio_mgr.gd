extends Node

const SFX_NAMES: Array[String] = [
	"coin",
	"jackpot",
	"dodge",
	"graze_shutter",
	"gunshot",
	"explosion",
	"hurt",
	"ricochet",
	"shockwave",
	"laser_fire",
	"ui_click",
	"ui_upgrade",
]

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer = null
var _last_play_ms: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(14):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = -11.5
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	reload_audio()


func reload_audio() -> void:
	for sname: String in SFX_NAMES:
		var path: String = "res://assets/audio/" + sname + ".wav"
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path) as AudioStream
			if st != null:
				_streams[sname] = st

	var bgm_path: String = "res://assets/audio/rally_bed.wav"
	if ResourceLoader.exists(bgm_path):
		var bst: AudioStream = load(bgm_path) as AudioStream
		if bst != null and _bgm_player != null:
			_bgm_player.stream = bst
			if not _bgm_player.playing:
				_bgm_player.play()


func _on_bgm_finished() -> void:
	if _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


func play_sfx(sname: String, vol_db: float = -4.0, pitch_var: float = 0.06, min_gap_ms: int = 45) -> void:
	if not _streams.has(sname):
		return
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(sname, -9999))
	if now_ms - prev_ms < min_gap_ms:
		return
	_last_play_ms[sname] = now_ms

	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[sname] as AudioStream
	p.volume_db = vol_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()
