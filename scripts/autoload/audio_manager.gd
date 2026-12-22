extends Node
## 音频管理器：占位合成音效 + 预留探索/战斗/夜晚动态配乐接口
## 说明：当前使用程序化合成占位音效（无需外部素材），后续可在 assets/audio/ 替换为免版权音频资源。

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _current_music_state: String = "explore"
var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _music_elapsed: float = 0.0
var _music_timer: Timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	add_child(_ambience_player)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_pool.append(p)
	# 程序化生成简单占位配乐（柔和正弦琶音，区分探索/战斗/夜晚）
	_music_player.stream = _make_music_loop(_current_music_state)
	_music_player.volume_db = -18.0
	_music_player.play()
	_ambience_player.stream = _make_ambience_loop()
	_ambience_player.volume_db = -26.0
	_ambience_player.play()

func set_music_state(state: String) -> void:
	if _current_music_state == state:
		return
	_current_music_state = state
	if _music_player:
		_music_player.stop()
		_music_player.stream = _make_music_loop(state)
		_music_player.volume_db = -16.0 if state == "combat" else -18.0
		_music_player.play()

func play_sfx(sfx_name: String, _position: Vector3 = Vector3.ZERO) -> void:
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = _make_sfx(sfx_name)
	var stream: AudioStream = _sfx_cache.get(sfx_name)
	if stream == null:
		return
	var p := _sfx_pool[_pool_index]
	_pool_index = (_pool_index + 1) % _sfx_pool.size()
	p.stream = stream
	p.play()

# ---------------- 程序化占位音频 ----------------

func _make_sfx(sfx_name: String) -> AudioStream:
	var freq := 440.0
	var dur := 0.15
	var wave := "sine"
	var sweep := 0.0
	match sfx_name:
		"sword_swing", "heavy_swing":
			freq = 720.0
			dur = 0.16 if sfx_name == "sword_swing" else 0.3
			wave = "noise"
			sweep = -0.6
		"hit", "heavy_hit", "arrow_hit", "enemy_block":
			freq = 160.0
			dur = 0.12
			wave = "square"
			sweep = -0.7
		"jump":
			freq = 380.0
			dur = 0.14
			sweep = 0.6
		"dodge":
			freq = 260.0
			dur = 0.12
			wave = "noise"
			sweep = -0.4
		"footstep":
			freq = 110.0
			dur = 0.06
			wave = "noise"
		"charge":
			freq = 220.0
			dur = 0.35
			sweep = 1.0
		"bow", "bow_draw":
			freq = 520.0
			dur = 0.1
			sweep = 0.3
		"block", "block_hit", "parry":
			freq = 900.0 if sfx_name == "parry" else 520.0
			dur = 0.18
			wave = "square"
		"perfect_dodge":
			freq = 880.0
			dur = 0.35
			sweep = 1.0
		"skill":
			freq = 520.0
			dur = 0.3
			sweep = 0.8
		"player_hit":
			freq = 140.0
			dur = 0.18
			wave = "square"
			sweep = -0.5
		"player_die":
			freq = 200.0
			dur = 0.8
			sweep = -1.0
		"enemy_telegraph":
			freq = 660.0
			dur = 0.18
			wave = "square"
		"enemy_die":
			freq = 260.0
			dur = 0.3
			sweep = -0.8
		"slam", "quake", "shockwave":
			freq = 90.0
			dur = 0.4
			wave = "noise"
			sweep = -0.5
		"boss_roar", "boss_phase":
			freq = 120.0
			dur = 0.9
			wave = "saw"
			sweep = 0.4
		"chest_open":
			freq = 660.0
			dur = 0.4
			sweep = 0.6
	return _generate_tone(freq, dur, wave, sweep)

func _generate_tone(freq: float, dur: float, wave: String, sweep: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		var k := float(i) / float(frames)
		var f := freq * (1.0 + sweep * k)
		phase += TAU * f / float(rate)
		var v := 0.0
		match wave:
			"square":
				v = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				v = fmod(phase / PI, 2.0) - 1.0
			"noise":
				v = randf_range(-1.0, 1.0) * (1.0 - k)
			_:
				v = sin(phase)
		var env := (1.0 - k) * minf(1.0, t * 60.0)
		var sample := int(clampf(v * env * 0.5, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream

func _make_music_loop(state: String) -> AudioStreamWAV:
	# 生成 8 秒轻柔琶音循环，按状态改变音阶与速度
	var rate := 22050
	var dur := 8.0
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var scales := {
		"explore": [261.63, 329.63, 392.0, 523.25, 392.0, 329.63, 293.66, 392.0],
		"combat": [146.83, 174.61, 220.0, 293.66, 220.0, 174.61, 196.0, 146.83],
		"night": [220.0, 261.63, 329.63, 392.0, 329.63, 261.63, 246.94, 293.66],
	}
	var notes: Array = scales.get(state, scales["explore"])
	var beat := 0.5 if state == "combat" else 1.0
	var pad_freq := 130.81 if state != "combat" else 73.42
	for i in range(frames):
		var t := float(i) / float(rate)
		var idx := int(t / beat) % notes.size()
		var local := fmod(t, beat) / beat
		var f: float = float(notes[idx])
		var env := (1.0 - local) * minf(1.0, local * 25.0)
		var v := sin(TAU * f * t) * env * 0.35 + sin(TAU * pad_freq * t) * 0.18
		if state == "combat":
			v += sin(TAU * (f * 0.5) * t) * env * 0.2
		var sample := int(clampf(v, -1.0, 1.0) * 0.5 * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream

func _make_ambience_loop() -> AudioStreamWAV:
	# 低频风声环境音占位（4 秒循环）
	var rate := 11025
	var dur := 4.0
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var lp := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		var noise := randf_range(-1.0, 1.0)
		lp = lp * 0.985 + noise * 0.015
		var gust := 0.5 + 0.5 * sin(TAU * t / dur)
		var v := lp * 3.0 * (0.5 + gust * 0.5)
		var sample := int(clampf(v, -1.0, 1.0) * 0.5 * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
