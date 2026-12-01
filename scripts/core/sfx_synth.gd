extends Node

# Procedural 16-bit retro/chiptune SFX synthesizer (zero external copyrighted audio needed).
const MIX_RATE := 22050
const POOL_SIZE := 8

var _cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _voice_cooldown: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	_build_sfx_bank()

func _process(delta: float) -> void:
	if _voice_cooldown > 0.0:
		_voice_cooldown = maxf(0.0, _voice_cooldown - delta)

func play(sfx_name: String, volume_db: float = -4.0, pitch_scale: float = 1.0) -> void:
	var stream := _cache.get(sfx_name) as AudioStreamWAV
	if not stream or _players.is_empty():
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()

func play_voice(voice_id: String = "narrator") -> void:
	if _voice_cooldown > 0.0:
		return
	_voice_cooldown = 0.042
	var jitter := randf_range(0.94, 1.06)
	match voice_id:
		"overlord":
			play("voice_overlord", -6.0, jitter)
		"guard":
			play("voice_guard", -7.0, jitter)
		_:
			play("voice_nabab", -7.0, jitter)

func _build_sfx_bank() -> void:
	_cache["menu_move"] = _make_sweep(520.0, 680.0, 0.045, "square", 0.32)
	_cache["menu_confirm"] = _make_arpeggio([440.0, 554.37, 659.25, 880.0], 0.055, "square", 0.36)
	_cache["jump"] = _make_sweep(210.0, 490.0, 0.11, "triangle", 0.42)
	_cache["wall_cling"] = _make_noise(0.055, 0.28, true)
	_cache["dodge"] = _make_noise_sweep(420.0, 140.0, 0.14, 0.35)
	_cache["sword_swing"] = _make_noise_sweep(580.0, 160.0, 0.10, 0.38)
	_cache["sword_hit"] = _make_impact(185.0, 58.0, 0.12, 0.55)
	_cache["parry"] = _make_clang(980.0, 1490.0, 0.22, 0.45)
	_cache["mech_arm"] = _make_impact(130.0, 38.0, 0.36, 0.62)
	_cache["player_hurt"] = _make_sweep(330.0, 88.0, 0.17, "saw", 0.48)
	_cache["key_pickup"] = _make_arpeggio([659.25, 880.0, 1318.5], 0.075, "triangle", 0.42)
	_cache["chest_open"] = _make_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.73], 0.065, "triangle", 0.44)
	_cache["gate_open"] = _make_impact(95.0, 45.0, 0.32, 0.48)
	_cache["boss_telegraph"] = _make_sweep(680.0, 960.0, 0.13, "square", 0.34)
	_cache["boss_defeat"] = _make_arpeggio([261.63, 329.63, 392.0, 523.25, 659.25], 0.11, "triangle", 0.48)
	_cache["voice_overlord"] = _make_sweep(108.0, 92.0, 0.04, "saw", 0.36)
	_cache["voice_guard"] = _make_sweep(255.0, 215.0, 0.032, "square", 0.28)
	_cache["voice_nabab"] = _make_sweep(185.0, 175.0, 0.034, "triangle", 0.35)

func _pack_pcm(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

func _osc(phase: float, kind: String) -> float:
	var frac := phase - floorf(phase)
	match kind:
		"square":
			return 1.0 if frac < 0.5 else -1.0
		"saw":
			return frac * 2.0 - 1.0
		"triangle":
			return 1.0 - absf(frac * 4.0 - 2.0)
		_:
			return sin(phase * TAU)

func _make_sweep(f0: float, f1: float, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var freq := lerpf(f0, f1, t)
		phase += freq / float(MIX_RATE)
		var env := (1.0 - t) * minf(1.0, float(i) / 40.0)
		buf[i] = _osc(phase, wave) * env * amp
	return _pack_pcm(buf)

func _make_arpeggio(notes: Array, step_dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var step_n := int(step_dur * MIX_RATE)
	var total := step_n * notes.size()
	var buf := PackedFloat32Array()
	buf.resize(total)
	var phase := 0.0
	for idx in range(notes.size()):
		var freq := float(notes[idx])
		for j in range(step_n):
			var i := idx * step_n + j
			var lt := float(j) / float(max(1, step_n - 1))
			phase += freq / float(MIX_RATE)
			var env := (1.0 - lt * 0.65) * minf(1.0, float(j) / 30.0)
			buf[i] = _osc(phase, wave) * env * amp
	return _pack_pcm(buf)

func _make_noise(dur: float, amp: float, fade: bool) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var raw := randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.45)
		var env := (1.0 - t) if fade else 1.0
		buf[i] = prev * env * amp
	return _pack_pcm(buf)

func _make_noise_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var prev_n := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var freq := lerpf(f0, f1, t)
		phase += freq / float(MIX_RATE)
		prev_n = lerpf(prev_n, randf_range(-1.0, 1.0), 0.35)
		var env := (1.0 - t) * minf(1.0, float(i) / 35.0)
		buf[i] = (_osc(phase, "triangle") * 0.45 + prev_n * 0.55) * env * amp
	return _pack_pcm(buf)

func _make_impact(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var freq := lerpf(f0, f1, minf(1.0, t * 2.2))
		phase += freq / float(MIX_RATE)
		var snap := randf_range(-1.0, 1.0) * maxf(0.0, 1.0 - t * 6.0)
		var env := pow(1.0 - t, 1.35)
		buf[i] = (_osc(phase, "saw") * 0.65 + snap * 0.45) * env * amp
	return _pack_pcm(buf)

func _make_clang(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p0 := 0.0
	var p1 := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		p0 += f0 / float(MIX_RATE)
		p1 += f1 / float(MIX_RATE)
		var env := pow(1.0 - t, 1.8) * minf(1.0, float(i) / 25.0)
		buf[i] = (sin(p0 * TAU) * 0.55 + sin(p1 * TAU) * 0.45) * env * amp
	return _pack_pcm(buf)
