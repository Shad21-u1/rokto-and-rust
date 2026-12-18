extends Control

const LEVEL := "res://scenes/levels/level3.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const ART := "res://assets/sprites/cinematics/"
const MUSIC := "res://assets/audio/music/"
const PANELS: Array[String] = ["intro_1_betrayal.png", "intro_2_curse.png", "intro_3_cathedral.png", "intro_4_vow.png"]
const LINES: Array[String] = [
	"Long ago, he stood beside his own order. They repaid his loyalty in iron and blood.",
	"Left to rot in chains, his blood bound itself to the rust—forging a blade of wrath.",
	"Now two wardens seal the spires of Ravensfall Cathedral.",
	"Bleed to strike. Shatter the rust.",
]
const CUES: Array[String] = ["menu_confirm", "parry_stance", "gate"]
const DESIGN_SIZE := Vector2(1920, 1080)

var ending_mode := false
var combat_music: AudioStreamPlayer
var _stage: Control
var _art: TextureRect
var _black: ColorRect
var _flash: ColorRect
var _caption: Label
var _score: AudioStreamPlayer
var _sfx: Node
var _zoom: Tween
var _transition: Tween
var _music_fade: Tween
var _index := 0
var _clock := 0.0
enum Phase { TRANSITION, TYPING, HOLD, EXIT }
var _phase := Phase.TRANSITION

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx = get_node_or_null("/root/SfxSynth")
	_solid(self, Color.BLACK, Rect2())
	_stage = Control.new()
	_stage.size = DESIGN_SIZE
	add_child(_stage)
	resized.connect(_fit_stage)
	_fit_stage()
	_add_embers()
	_build_frame()
	if ending_mode:
		var title := _label("ACT I COMPLETE", 58, Rect2(360, 66, 1200, 85))
		var font := load("res://assets/fonts/CinzelDecorative-Bold.ttf") as Font
		if font:
			title.add_theme_font_override("font", font)
	_caption = _label("", 34, Rect2(340, 770, 1240, 142))
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := "[R] REPLAY ACT I   •   [ESC] MAIN MENU" if ending_mode else "[SPACE / CLICK] NEXT   •   [ESC] SKIP"
	var controls := _label(hint, 22, Rect2(630, 984, 1190, 50))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.add_theme_color_override("font_color", Color("9c8980"))
	_black = _solid(self, Color.BLACK, Rect2())
	_start_score()
	_show_panel()

func _fit_stage() -> void:
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = ((size - DESIGN_SIZE * factor) * 0.5).round()

func _solid(parent: Control, color: Color, bounds: Rect2) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	if bounds.size == Vector2.ZERO:
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		rect.position = bounds.position
		rect.size = bounds.size
	return rect

func _label(value: String, font_size: int, bounds: Rect2) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.text = value
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("e8dec8"))
	_stage.add_child(label)
	return label

func _build_frame() -> void:
	var bounds := Rect2(448, 168, 1024, 576)
	_solid(_stage, Color("6e5140"), bounds.grow(10))
	_solid(_stage, Color("160f13"), bounds.grow(7))
	_solid(_stage, Color("a58159"), bounds.grow(3))
	var aperture := Control.new()
	aperture.position = bounds.position
	aperture.size = bounds.size
	aperture.clip_contents = true
	_stage.add_child(aperture)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.size = bounds.size
	_art.pivot_offset = bounds.size * 0.5
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aperture.add_child(_art)
	_flash = _solid(aperture, Color(0.49, 0.02, 0.09, 0.0), Rect2())
	var vignette := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment() { COLOR.a *= smoothstep(0.24, 0.69, length(UV - vec2(0.5))); }"
	vignette.shader = shader
	_flash.material = vignette

func _add_embers() -> void:
	for x in [224.0, 1696.0]:
		var embers := CPUParticles2D.new()
		embers.position = Vector2(x, 1040)
		embers.amount = 12
		embers.lifetime = 12.0
		embers.preprocess = 12.0
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(180, 175)
		embers.direction = Vector2.UP
		embers.spread = 24.0
		embers.gravity = Vector2(0, -5)
		embers.initial_velocity_min = 17.0
		embers.initial_velocity_max = 40.0
		var pixel := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		embers.texture = ImageTexture.create_from_image(pixel)
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color(0.66, 0.11, 0.17, 0.0), Color("9d644d"), Color(0.66, 0.11, 0.17, 0.0)])
		gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		embers.color_ramp = gradient
		_stage.add_child(embers)

func _show_panel() -> void:
	var path := ART + ("ending_act1.png" if ending_mode else PANELS[_index])
	if ResourceLoader.exists(path):
		_art.texture = load(path) as Texture2D
	_caption.text = "The wardens of Ravensfall have fallen. Beyond this spire, the Betrayer awaits." if ending_mode else LINES[_index]
	_caption.visible_characters = 0
	_art.scale = Vector2.ONE
	_zoom = create_tween()
	_zoom.tween_property(_art, "scale", Vector2.ONE * 1.05, 4.5)
	_transition = create_tween()
	_transition.tween_property(_black, "modulate:a", 0.0, 0.45)
	_transition.finished.connect(func():
		_phase = Phase.TYPING
		_clock = 0.038
		if ending_mode:
			_cue("menu_confirm", -13.0)
		elif _index < CUES.size():
			_cue(CUES[_index], -14.0)
	)

func _process(delta: float) -> void:
	if _phase != Phase.TYPING and _phase != Phase.HOLD:
		return
	_clock -= delta
	if _phase == Phase.HOLD:
		if _clock <= 0.0:
			if ending_mode:
				_open_credits()
			else:
				_advance()
		return
	while _clock <= 0.0 and _phase == Phase.TYPING:
		var character := _caption.text.substr(_caption.visible_characters, 1)
		_caption.visible_characters += 1
		if _sfx and character != " " and character != "." and character != "—":
			_sfx.call("play_voice", "narrator")
		_clock += 0.22 if character == "." or character == "—" else 0.038
		if _caption.visible_characters >= _caption.text.length():
			_finish_line()

func _finish_line() -> void:
	_caption.visible_characters = -1
	_phase = Phase.HOLD
	_clock = 4.5 if ending_mode else 2.2
	if not ending_mode and _index == PANELS.size() - 1:
		_cue("berserk_activate", -16.0)
		_flash.color.a = 0.55
		create_tween().tween_property(_flash, "color:a", 0.0, 0.45)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_exit_to(MENU if ending_mode else LEVEL)
			return
		if ending_mode and event.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_exit_to(LEVEL)
			return
	var next_key: bool = event is InputEventKey and event.pressed and not event.is_echo() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if next_key or click:
		get_viewport().set_input_as_handled()
		if _phase == Phase.TYPING:
			_finish_line()
		elif _phase == Phase.HOLD:
			if ending_mode:
				_open_credits()
			else:
				_advance()

func _open_credits() -> void:
	if _phase == Phase.EXIT:
		return
	_phase = Phase.EXIT
	if _transition and _transition.is_valid():
		_transition.kill()
	if _music_fade and _music_fade.is_valid():
		_music_fade.kill()
	var fade := create_tween()
	fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(_black, "modulate:a", 1.0, 0.45)
	fade.finished.connect(func():
		var credits := Control.new()
		credits.process_mode = Node.PROCESS_MODE_ALWAYS
		credits.size = get_viewport_rect().size
		credits.set_script(preload("res://scripts/ui/credits_scene.gd"))
		if is_instance_valid(_score):
			remove_child(_score)
			credits.add_child(_score)
			credits.set("score_player", _score)
		get_parent().add_child(credits)
		queue_free()
	)

func _advance() -> void:
	if _index == PANELS.size() - 1:
		_exit_to(LEVEL)
		return
	_phase = Phase.TRANSITION
	_transition = create_tween()
	_transition.tween_property(_black, "modulate:a", 1.0, 0.45)
	_transition.finished.connect(func():
		_index += 1
		if _zoom and _zoom.is_valid():
			_zoom.kill()
		_show_panel()
	)

func _exit_to(path: String) -> void:
	if _phase == Phase.EXIT:
		return
	_phase = Phase.EXIT
	if _transition and _transition.is_valid():
		_transition.kill()
	if _music_fade and _music_fade.is_valid():
		_music_fade.kill()
	var fade := create_tween().set_parallel()
	fade.tween_property(_black, "modulate:a", 1.0, 0.35)
	fade.tween_property(_score, "volume_db", -55.0, 0.35)
	if is_instance_valid(combat_music) and combat_music.playing:
		fade.tween_property(combat_music, "volume_db", -55.0, 0.35)
	fade.finished.connect(func():
		_score.stop()
		get_tree().paused = false
		get_tree().change_scene_to_file(path)
	)

func _cue(cue: String, volume: float) -> void:
	if _sfx:
		_sfx.call("play", cue, volume)

func _start_score() -> void:
	_score = AudioStreamPlayer.new()
	_score.bus = &"Master"
	add_child(_score)
	if not ending_mode:
		for file in ["intro_theme.ogg", "intro_theme.mp3"]:
			_score.stream = _music_stream(MUSIC + file)
			if _score.stream:
				break
	if not _score.stream:
		_score.stream = _music_stream(MUSIC + "Nox Arcana.mp3")
		_score.pitch_scale = 0.88 if ending_mode else 0.92
	if not _score.stream:
		_score.stream = _music_box()
		_score.pitch_scale = 1.0
	_score.finished.connect(_score.play)
	_score.volume_db = -30.0
	_score.play()
	_music_fade = create_tween().set_parallel()
	_music_fade.tween_property(_score, "volume_db", -9.0 if ending_mode else -8.0, 1.2)
	if is_instance_valid(combat_music) and combat_music.playing:
		combat_music.process_mode = Node.PROCESS_MODE_ALWAYS
		_music_fade.tween_property(combat_music, "volume_db", -50.0, 1.2)
		_music_fade.finished.connect(combat_music.stop)

func _music_stream(path: String) -> AudioStream:
	return load(path) as AudioStream if ResourceLoader.exists(path) else null

func _music_box() -> AudioStreamWAV:
	const RATE := 44100
	const STEP := 24255
	var notes := [293.665, 349.228, 440.0, 523.251, 466.164, 440.0, 391.995, 329.628]
	var samples := PackedFloat32Array()
	samples.resize(notes.size() * STEP)
	for note in range(notes.size()):
		for i in range(STEP * 2):
			var t := float(i) / RATE
			var phase := TAU * float(notes[note]) * t
			var attack := minf(t / 0.008, 1.0)
			var tail := minf((STEP * 2 - i) / 1102.0, 1.0)
			var tone := sin(phase) + 0.24 * sin(phase * 2.01) * exp(-t * 4.0)
			var index := (note * STEP + i) % samples.size()
			samples[index] += tone * attack * tail * exp(-t * 5.0) * 0.23
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in range(samples.size()):
		pcm.encode_s16(i * 2, roundi(samples[i] * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples.size()
	return stream
