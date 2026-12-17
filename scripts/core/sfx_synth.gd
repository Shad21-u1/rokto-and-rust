extends Node

const MIX_RATE := 44100
const POOL_SIZE := 8
const SFX_DIRECTORY := "res://assets/audio/sfx/"
const SFX_EXTENSIONS := ["ogg", "wav", "mp3"]

var _cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx := 0
var _voice_cooldown := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)
	_build_sfx_bank()

func _process(delta: float) -> void:
	_voice_cooldown = maxf(0.0, _voice_cooldown - delta)

func play(sfx_name: String, volume_db: float = -4.0, pitch_scale: float = 1.0) -> void:
	var stream := _cache.get(sfx_name) as AudioStream
	if not stream or _players.is_empty():
		return
	var player := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	if sfx_name in ["parry_deflect", "parry"]:
		player.pitch_scale = randf_range(0.98, 1.03)
	else:
		player.pitch_scale = pitch_scale * randf_range(0.94, 1.06)
	player.play()

func play_voice(voice_id: String = "narrator") -> void:
	if _voice_cooldown > 0.0:
		return
	_voice_cooldown = 0.042
	var cue := "voice_" + voice_id
	play(cue if _cache.has(cue) else "voice_nabab", -17.0)

func _register_cue(cue: String, synthesize: Callable, alias: String = "") -> void:
	var stream := _load_override(cue)
	var alias_stream := _load_override(alias) if not alias.is_empty() else null
	if not stream:
		stream = alias_stream if alias_stream else _pack_pcm(synthesize.call())
	_cache[cue] = stream
	if not alias.is_empty():
		_cache[alias] = alias_stream if alias_stream else stream

func _load_override(cue: String) -> AudioStream:
	for extension: String in SFX_EXTENSIONS:
		var path := SFX_DIRECTORY + cue + "." + extension
		var stream: AudioStream
		if ResourceLoader.exists(path, "AudioStream"):
			stream = ResourceLoader.load(path, "AudioStream") as AudioStream
		elif FileAccess.file_exists(path):
			# Also support loose files that have yet to go through the editor importer.
			match extension:
				"ogg": stream = AudioStreamOggVorbis.load_from_file(path)
				"wav": stream = AudioStreamWAV.load_from_file(path)
				"mp3": stream = AudioStreamMP3.load_from_file(path)
		if stream:
			return stream
	return null

func _build_sfx_bank() -> void:
	_register_cue("parry_stance", func(): return _mix([
		_band_noise(0.10, Vector2(1700, 5600), Vector2(2300, 7000), 0.23, 0.024, 3.0),
		_bell(0.12, [2460.0, 3710.0], [0.026, 0.014], [27.0, 39.0], 0.035),
	]))
	_register_cue("parry_deflect", func(): return _mix([
		_band_noise(0.012, Vector2(900, 11500), Vector2(550, 9000), 0.80, 0.0004, 2.6),
		_bell(0.48, [1920.0, 2870.0, 4310.0, 6140.0], [0.26, 0.21, 0.15, 0.10],
			[7.2, 9.1, 12.5, 16.0], 0.0014),
	]), "parry")
	_register_cue("sword_swing", _band_noise.bind(0.17, Vector2(260, 2200), Vector2(1000, 6400), 0.69, 0.033, 2.35))
	_register_cue("dodge", _band_noise.bind(0.21, Vector2(210, 3100), Vector2(90, 950), 0.61, 0.030, 2.75))
	_register_cue("sword_hit", _sword_impact.bind(false))
	_register_cue("crit_hit", _sword_impact.bind(true))
	_register_cue("heal", _bell.bind(0.68, [293.6648, 440.0, 739.9888], [0.21, 0.16, 0.12],
		[5.2, 6.2, 7.4], 0.011, 0.035, 0.19))
	_register_cue("berserk_activate", func(): return _mix([
		_thump(95.0, 28.0, 0.65, 0.73, 0.11),
		_band_noise(0.65, Vector2(100, 2100), Vector2(55, 780), 0.55, 0.045, 3.25, 36.0),
		_bell(0.65, [79.0, 137.0, 231.0], [0.14, 0.15, 0.09], [5.8, 6.0, 7.5], 0.038, 0.0, 0.26),
	]))
	_register_cue("mech_arm", func(): return _mix([
		_thump(88.0, 35.0, 0.32, 0.54, 0.09),
		_band_noise(0.25, Vector2(105, 1350), Vector2(55, 500), 0.45, 0.002, 4.1, 28.0),
	]))
	_register_cue("jump", func(): return _mix([
		_thump(96.0, 58.0, 0.11, 0.25),
		_band_noise(0.11, Vector2(220, 3400), Vector2(125, 1350), 0.40, 0.004, 4.7),
	]))
	_register_cue("cling", _band_noise.bind(0.094, Vector2(430, 4400), Vector2(170, 2100),
		0.55, 0.006, 4.6, 47.0), "wall_cling")
	_register_cue("hurt", func(): return _mix([
		_thump(92.0, 46.0, 0.17, 0.57, 0.04),
		_band_noise(0.11, Vector2(150, 1550), Vector2(95, 750), 0.40, 0.0017, 5.2),
	]), "player_hurt")
	_register_cue("menu_move", func(): return _mix([
		_band_noise(0.044, Vector2(550, 3800), Vector2(300, 2350), 0.42, 0.001, 5.0),
		_bell(0.046, [740.0, 1190.0], [0.09, 0.05], [92.0, 125.0]),
	]))
	_register_cue("menu_confirm", _bell.bind(0.57, [143.0, 285.0, 349.0, 591.0],
		[0.31, 0.20, 0.12, 0.06], [5.0, 7.0, 9.0, 12.0], 0.007))
	_register_cue("key", _bell.bind(0.22, [1470.0, 2135.0, 3170.0],
		[0.13, 0.09, 0.05], [13.0, 19.0, 25.0], 0.002, 0.017), "key_pickup")
	_register_cue("chest", func(): return _mix([
		_thump(125.0, 59.0, 0.16, 0.31),
		_band_noise(0.22, Vector2(210, 3700), Vector2(135, 1300), 0.51, 0.004, 3.6, 39.0),
		_bell(0.25, [658.0, 1031.0], [0.09, 0.05], [21.0, 29.0], 0.008, 0.055),
	]), "chest_open")
	_register_cue("gate", func(): return _mix([
		_thump(68.0, 32.0, 0.46, 0.36, 0.09),
		_band_noise(0.59, Vector2(75, 2200), Vector2(65, 620), 0.63, 0.045, 3.0, 21.0),
	]), "gate_open")
	_register_cue("telegraph", _bell.bind(0.31, [117.0, 173.0, 246.0, 391.0], [0.19, 0.15, 0.09, 0.06],
		[6.0, 6.5, 8.0, 12.0], 0.062, 0.0, 0.11), "boss_telegraph")
	_register_cue("defeat", func(): return _mix([
		_band_noise(0.15, Vector2(220, 3600), Vector2(100, 1650), 0.28, 0.003, 4.8),
		_bell(0.92, [78.0, 125.0, 181.0, 306.0, 486.0], [0.35, 0.21, 0.13, 0.09, 0.07],
			[3.8, 4.7, 6.3, 8.2, 11.0], 0.009),
	]), "boss_defeat")
	_register_cue("boss_roar_colossus", func(): return _mix([
		_thump(72.0, 26.0, 0.95, 0.78, 0.24),
		_band_noise(0.95, Vector2(75, 620), Vector2(45, 290), 0.62, 0.08, 1.8, 22.0),
		_bell(0.92, [64.0, 96.0, 148.0], [0.22, 0.16, 0.11], [2.4, 2.8, 3.6], 0.09, 0.0, 0.35),
	]))
	_register_cue("boss_roar_executioner", func(): return _mix([
		_band_noise(1.0, Vector2(1450, 5200), Vector2(680, 2500), 0.58, 0.05, 1.9, 54.0),
		_bell(1.0, [92.0, 130.0, 615.0, 922.0], [0.20, 0.16, 0.18, 0.12], [2.1, 2.5, 3.2, 4.0], 0.04, 0.015, 0.25),
	]))
	_register_cue("mob_slash", _band_noise.bind(0.18, Vector2(300, 2600), Vector2(950, 5800), 0.58, 0.02, 2.6))
	_register_cue("golem_slam", func(): return _mix([
		_thump(82.0, 30.0, 0.42, 0.72, 0.14),
		_band_noise(0.32, Vector2(85, 1100), Vector2(55, 420), 0.52, 0.005, 3.4, 24.0),
	]))
	_register_cue("golem_shot", func(): return _mix([
		_thump(130.0, 48.0, 0.22, 0.50, 0.10),
		_band_noise(0.28, Vector2(280, 2800), Vector2(820, 6400), 0.56, 0.02, 2.8),
	]))
	_register_cue("executioner_scythe", _band_noise.bind(0.36, Vector2(190, 2100), Vector2(650, 5200), 0.64, 0.03, 2.1))
	_register_cue("scythe_wave", func(): return _mix([
		_band_noise(0.38, Vector2(380, 3600), Vector2(920, 6200), 0.58, 0.02, 2.2, 32.0),
		_bell(0.34, [240.0, 510.0], [0.14, 0.09], [4.5, 6.2], 0.01),
	]))
	_register_cue("boss_entrance_hit", func(): return _mix([
		_thump(76.0, 28.0, 0.45, 0.75, 0.18),
		_band_noise(0.42, Vector2(110, 1800), Vector2(65, 580), 0.56, 0.01, 2.8),
	]))
	_register_cue("voice_overlord", _voice_tick.bind(110.0, Vector2(160, 970)))
	_register_cue("voice_guard", _voice_tick.bind(153.0, Vector2(260, 1430)))
	_register_cue("voice_nabab", _voice_tick.bind(132.0, Vector2(220, 1250)), "voice_narrator")

func _sword_impact(critical: bool) -> PackedFloat32Array:
	var layers := [
		_thump(110.0, 42.0, 0.16, 0.62, 0.065),
		_band_noise(0.054, Vector2(850, 8600), Vector2(340, 2500), 0.70, 0.001, 4.8),
	]
	if critical:
		layers.append(_bell(0.23, [2210.0, 3490.0, 5180.0], [0.20, 0.13, 0.085],
			[14.0, 19.0, 27.0], 0.0015))
	return _mix(layers)

func _voice_tick(fundamental: float, band: Vector2) -> PackedFloat32Array:
	return _mix([
		_band_noise(0.063, band, band * 0.65, 0.48, 0.009, 3.7, 45.0),
		_bell(0.055, [fundamental, fundamental * 2.02], [0.075, 0.027], [48.0, 67.0], 0.013),
	])

func _envelope(t: float, duration: float, attack: float) -> float:
	return minf(1.0, t / attack) * minf(1.0, (duration - t) / minf(0.018, duration * 0.22))

func _lowpass_coefficient(cutoff: float) -> float:
	return 1.0 - exp(-TAU * cutoff / MIX_RATE)

func _band_noise(duration: float, start_band: Vector2, end_band: Vector2, amplitude: float,
		attack: float, decay: float, flutter: float = 0.0) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * MIX_RATE))
	var start := Vector2(_lowpass_coefficient(start_band.x), _lowpass_coefficient(start_band.y))
	var finish := Vector2(_lowpass_coefficient(end_band.x), _lowpass_coefficient(end_band.y))
	var low := 0.0
	var high := 0.0
	for i in range(samples.size()):
		var t := float(i) / MIX_RATE
		var progress := t / duration
		var coeff := start.lerp(finish, progress)
		var noise := randf_range(-1.0, 1.0)
		low += (noise - low) * coeff.x
		high += (noise - high) * coeff.y
		var texture := 1.0 - 0.22 * sin(t * TAU * flutter)
		samples[i] = (high - low) * texture * amplitude * exp(-decay * progress) * _envelope(t, duration, attack)
	return samples

func _thump(start_hz: float, end_hz: float, duration: float, amplitude: float,
		grit: float = 0.0) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * MIX_RATE))
	var phase := 0.0
	var rumble := 0.0
	var rolloff := _lowpass_coefficient(1400.0)
	for i in range(samples.size()):
		var t := float(i) / MIX_RATE
		var progress := t / duration
		phase += lerpf(end_hz, start_hz, exp(-progress * 7.0)) * TAU / MIX_RATE
		var wave := sin(phase) + 0.15 * sin(phase * 2.0)
		wave += grit * (sin(phase * 3.0) + sin(phase * 5.0)) * (0.7 + 0.3 * cos(t * TAU * 29.0))
		rumble += (wave - rumble) * rolloff
		samples[i] = rumble * amplitude * exp(-progress * 5.0) * _envelope(t, duration, 0.003)
	return samples

func _bell(duration: float, partials: Array, gains: Array, decays: Array, attack: float = 0.0025,
		stagger: float = 0.0, overtone: float = 0.0) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * MIX_RATE))
	for partial in range(partials.size()):
		var start := partial * stagger
		var angular_frequency := float(partials[partial]) * TAU
		var amplitude := float(gains[partial])
		var decay := float(decays[partial])
		var shimmer := TAU * (4.3 + partial * 2.1)
		for i in range(roundi(start * MIX_RATE), samples.size()):
			var t := maxf(0.0, float(i) / MIX_RATE - start)
			var phase := t * angular_frequency
			var wave := sin(phase + 0.035 * sin(t * shimmer))
			wave += overtone * sin(phase * 2.01) * exp(-t * 9.0)
			samples[i] += wave * amplitude * exp(-t * decay) * _envelope(t, duration - start, attack)
	return samples

func _mix(layers: Array) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	for layer: PackedFloat32Array in layers:
		if layer.size() > samples.size():
			samples.resize(layer.size())
		for i in range(layer.size()):
			samples[i] += layer[i]
	return samples

func _pack_pcm(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.96
	for sample in samples:
		peak = maxf(peak, absf(sample))
	var gain := 0.96 / peak
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, roundi(samples[i] * gain * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
