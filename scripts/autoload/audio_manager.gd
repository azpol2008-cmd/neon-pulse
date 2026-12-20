extends Node

const SAMPLE_RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _sfx_cache: Dictionary = {}
var _last_sfx_time: Dictionary = {}
var _music_player: AudioStreamPlayer
var _gem_combo: int = 0
var _gem_combo_timer: float = 0.0
var muted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_build_sfx_library()
	_build_ambient_loop()

	if has_node("/root/SaveManager"):
		muted = SaveManager.muted
	if not muted:
		_music_player.play()

func _process(delta: float) -> void:
	if _gem_combo_timer > 0.0:
		_gem_combo_timer -= delta
		if _gem_combo_timer <= 0.0:
			_gem_combo = 0

func set_muted(value: bool) -> void:
	muted = value
	if has_node("/root/SaveManager"):
		SaveManager.muted = muted
		SaveManager.save_data()
	if muted:
		_music_player.stop()
		for p in _players:
			if p.playing:
				p.stop()
	else:
		if not _music_player.playing:
			_music_player.play()

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func _play_stream(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted or stream == null or _players.is_empty():
		return
	# Prefer a currently idle player to avoid hot-swapping active stream on Android audio thread
	var chosen: AudioStreamPlayer = null
	for i in range(_players.size()):
		var idx := (_next_player + i) % _players.size()
		if not _players[idx].playing:
			chosen = _players[idx]
			_next_player = (idx + 1) % _players.size()
			break
	if chosen == null:
		chosen = _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
		chosen.stop()
	chosen.stream = stream
	chosen.volume_db = volume_db
	chosen.pitch_scale = clampf(pitch, 0.4, 2.2)
	chosen.play()

func play(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted or not _sfx_cache.has(sfx_name):
		return
	var now := Time.get_ticks_msec()
	var prev := int(_last_sfx_time.get(sfx_name, 0))
	if now - prev < 40:
		return
	_last_sfx_time[sfx_name] = now
	_play_stream(_sfx_cache[sfx_name], volume_db, pitch)

func play_hit() -> void:
	play("hit", -11.0, randf_range(0.85, 1.25))

func play_gem() -> void:
	_gem_combo = mini(_gem_combo + 1, 14)
	_gem_combo_timer = 0.45
	var pitch := 0.88 + _gem_combo * 0.055
	play("gem", -9.0, pitch)

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	# Pad 2 extra samples so linear resampler at loop_end never reads out of bounds
	var data := PackedByteArray()
	data.resize((n + 2) * 2)
	for i in range(n):
		var v := clampf(samples[i], -1.0, 1.0)
		var s := clampi(int(v * 32760.0), -32767, 32767)
		data.encode_s16(i * 2, s)
	if loop and n > 1:
		var s0 := clampi(int(clampf(samples[0], -1.0, 1.0) * 32760.0), -32767, 32767)
		var s1 := clampi(int(clampf(samples[1], -1.0, 1.0) * 32760.0), -32767, 32767)
		data.encode_s16(n * 2, s0)
		data.encode_s16((n + 1) * 2, s1)
	else:
		data.encode_s16(n * 2, 0)
		data.encode_s16((n + 1) * 2, 0)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop and n > 1:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

func _synth_tone(duration: float, freq_start: float, freq_end: float, wave: String = "sine", vol: float = 0.5, decay: float = 4.0) -> AudioStreamWAV:
	var count := maxi(16, int(SAMPLE_RATE * duration))
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var f := lerpf(freq_start, freq_end, t)
		phase += TAU * f / float(SAMPLE_RATE)
		var sample := 0.0
		match wave:
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				sample = fmod(phase / PI, 2.0) - 1.0
			"triangle":
				sample = asin(clampf(sin(phase), -1.0, 1.0)) * (2.0 / PI)
			"noise":
				sample = randf_range(-1.0, 1.0)
			_:
				sample = sin(phase)
		var env := exp(-t * decay) * (1.0 - maxf(0.0, (t - 0.92) / 0.08))
		buf[i] = sample * env * vol
	return _make_wav(buf)

func _build_sfx_library() -> void:
	_sfx_cache["shoot"] = _synth_tone(0.085, 920.0, 260.0, "saw", 0.19, 6.0)
	_sfx_cache["missile"] = _synth_tone(0.14, 340.0, 120.0, "noise", 0.22, 4.5)
	_sfx_cache["beam"] = _synth_tone(0.22, 1180.0, 420.0, "square", 0.16, 4.0)
	_sfx_cache["lightning"] = _synth_tone(0.13, 1480.0, 320.0, "square", 0.16, 6.5)
	_sfx_cache["nova"] = _synth_tone(0.32, 220.0, 48.0, "saw", 0.34, 3.4)
	_sfx_cache["hit"] = _synth_tone(0.055, 290.0, 110.0, "triangle", 0.24, 9.0)
	_sfx_cache["kill"] = _synth_tone(0.14, 190.0, 48.0, "noise", 0.26, 5.8)
	_sfx_cache["dash"] = _synth_tone(0.16, 520.0, 180.0, "noise", 0.22, 4.2)
	_sfx_cache["gem"] = _synth_tone(0.095, 660.0, 990.0, "sine", 0.22, 6.5)
	_sfx_cache["heal"] = _synth_tone(0.28, 440.0, 880.0, "triangle", 0.26, 3.2)
	_sfx_cache["player_hurt"] = _synth_tone(0.24, 175.0, 52.0, "saw", 0.42, 4.0)
	_sfx_cache["boss_spawn"] = _synth_tone(0.68, 110.0, 55.0, "saw", 0.36, 1.8)
	_sfx_cache["click"] = _synth_tone(0.05, 760.0, 1140.0, "triangle", 0.18, 9.0)
	_sfx_cache["select"] = _synth_tone(0.14, 523.25, 1046.5, "triangle", 0.25, 5.0)
	_sfx_cache["gameover"] = _synth_tone(0.65, 260.0, 62.0, "saw", 0.30, 2.2)

	var dur := 0.52
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var ni := mini(int(t * notes.size()), notes.size() - 1)
		phase += TAU * notes[ni] / float(SAMPLE_RATE)
		var local_t := fmod(t * notes.size(), 1.0)
		var env := exp(-local_t * 2.2) * (1.0 - t * 0.35)
		buf[i] = (sin(phase) * 0.7 + asin(clampf(sin(phase * 2.0), -1.0, 1.0)) * 0.2) * env * 0.32
	_sfx_cache["level_up"] = _make_wav(buf)

	var vdur := 0.85
	var vcount := int(SAMPLE_RATE * vdur)
	var vbuf := PackedFloat32Array()
	vbuf.resize(vcount)
	var vnotes: Array[float] = [440.0, 554.37, 659.25, 880.0, 1108.73]
	var vphase := 0.0
	for i in range(vcount):
		var t := float(i) / float(vcount)
		var ni := mini(int(t * vnotes.size()), vnotes.size() - 1)
		vphase += TAU * vnotes[ni] / float(SAMPLE_RATE)
		var env := exp(-maxf(0.0, t - 0.65) * 4.5) * 0.3
		vbuf[i] = (sin(vphase) * 0.65 + sin(vphase * 0.5) * 0.35) * env
	_sfx_cache["victory"] = _make_wav(vbuf)

func _build_ambient_loop() -> void:
	var dur := 4.0
	var count := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var chord_freqs: Array[float] = [55.0, 55.0, 65.41, 49.0]
	var phase := 0.0
	var sub_phase := 0.0
	var step_len := 0.25
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var chord_idx := int(t) % chord_freqs.size()
		var base_f: float = chord_freqs[chord_idx]
		var step_t := fmod(t, step_len) / step_len
		var f := base_f * (2.0 if int(t / step_len) % 2 == 1 else 1.0)
		phase += TAU * f / float(SAMPLE_RATE)
		sub_phase += TAU * base_f * 0.5 / float(SAMPLE_RATE)
		var raw_saw := fmod(phase / PI, 2.0) - 1.0
		var env := exp(-step_t * 3.8)
		var kick_t := fmod(t, 0.5) / 0.5
		var kick := sin(TAU * (85.0 * exp(-kick_t * 6.0) + 34.0) * kick_t * 0.08) * exp(-kick_t * 8.5) * 0.35
		buf[i] = (raw_saw * 0.14 + sin(phase) * 0.22 + sin(sub_phase) * 0.12) * env + kick
	_music_player.stream = _make_wav(buf, true)
