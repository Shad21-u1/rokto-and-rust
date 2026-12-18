extends Control

const LEVEL := "res://scenes/levels/level3.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const DESIGN_SIZE := Vector2(1920, 1080)
const ROLL_DURATION := 30.0

var score_player: AudioStreamPlayer = null
var _stage: Control
var _scroll_box: VBoxContainer
var _black: ColorRect
var _elapsed: float = 0.0
var _start_y: float = 1100.0
var _end_y: float = 280.0
var _finished: bool = false
var _exiting: bool = false

const TEAM_MEMBERS: Array[String] = [
	"Talha Zubayer",
	"Abu Shalaho Shad",
	"Rifat Al Faysal Rimel",
	"Aireen Hossain Borsa",
	"Rafid Al Fahad Himel",
	"Irfat Chowdhury",
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.04, 1.0)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	_stage = Control.new()
	_stage.size = DESIGN_SIZE
	add_child(_stage)
	resized.connect(_fit_stage)
	_fit_stage()

	_add_embers()
	_build_credits()

	var skip_hint := Label.new()
	skip_hint.text = "[R] REPLAY ACT I   •   [ESC] MAIN MENU"
	skip_hint.position = Vector2(1140, 1004)
	skip_hint.size = Vector2(700, 44)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skip_hint.add_theme_font_size_override("font_size", 20)
	skip_hint.add_theme_color_override("font_color", Color("8f7e75"))
	_stage.add_child(skip_hint)

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(PRESET_FULL_RECT)
	_black.size = get_viewport_rect().size
	add_child(_black)
	var fade_in := create_tween()
	fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_in.tween_property(_black, "modulate:a", 0.0, 0.7)

func _fit_stage() -> void:
	var vp := size if (size.x > 1.0 and size.y > 1.0) else get_viewport_rect().size
	var factor := minf(vp.x / DESIGN_SIZE.x, vp.y / DESIGN_SIZE.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = ((vp - DESIGN_SIZE * factor) * 0.5).round()

func _add_embers() -> void:
	for x in [240.0, 1680.0]:
		var embers := CPUParticles2D.new()
		embers.position = Vector2(x, 1060)
		embers.amount = 14
		embers.lifetime = 12.0
		embers.preprocess = 10.0
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(200, 140)
		embers.direction = Vector2.UP
		embers.spread = 22.0
		embers.gravity = Vector2(0, -6)
		embers.initial_velocity_min = 18.0
		embers.initial_velocity_max = 42.0
		var pixel := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		embers.texture = ImageTexture.create_from_image(pixel)
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0.66, 0.11, 0.17, 0.0), Color("9d644d"), Color(0.66, 0.11, 0.17, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		embers.color_ramp = grad
		_stage.add_child(embers)

func _build_credits() -> void:
	var cinzel: Font = load("res://assets/fonts/CinzelDecorative-Bold.ttf") as Font if ResourceLoader.exists("res://assets/fonts/CinzelDecorative-Bold.ttf") else null

	_scroll_box = VBoxContainer.new()
	_scroll_box.position = Vector2(360, _start_y)
	_scroll_box.custom_minimum_size = Vector2(1200, 0)
	_scroll_box.add_theme_constant_override("separation", 28)
	_stage.add_child(_scroll_box)

	var title := _make_lbl("ROKTO & RUST", 64, Color("e8c488"), cinzel)
	_scroll_box.add_child(title)
	_scroll_box.add_child(_make_lbl("ACT I  —  CATHEDRAL OF RUST", 26, Color("b89d8a"), null))
	_scroll_box.add_child(_spacer(90))
	_scroll_box.add_child(_make_lbl("CREATED BY", 24, Color("c47d56"), cinzel))
	_scroll_box.add_child(_spacer(14))
	var team_font := SystemFont.new()
	team_font.font_weight = 800
	var team_lbl := _make_lbl("Team Rongbyte", 48, Color("f2d08a"), cinzel if cinzel else team_font)
	team_lbl.add_theme_constant_override("outline_size", 4)
	_scroll_box.add_child(team_lbl)
	_scroll_box.add_child(_spacer(24))

	for member_name in TEAM_MEMBERS:
		_scroll_box.add_child(_make_lbl(member_name, 38, Color("efe6d5"), null))
		_scroll_box.add_child(_spacer(18))

	_scroll_box.add_child(_spacer(120))
	_scroll_box.add_child(_make_lbl("THANK YOU FOR PLAYING", 44, Color("e8c488"), cinzel))
	_scroll_box.add_child(_make_lbl("Beyond Ravensfall, the Spire awaits.", 24, Color("b5a49a"), null))

	await get_tree().process_frame
	if is_instance_valid(_scroll_box):
		_end_y = 420.0 - _scroll_box.size.y

func _make_lbl(txt: String, font_px: int, col: Color, custom_font: Font) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if custom_font:
		lbl.add_theme_font_override("font", custom_font)
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("outline_size", 2)
	return lbl

func _spacer(h: float) -> Control:
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, h)
	return sp

func _process(delta: float) -> void:
	if _exiting or not is_instance_valid(_scroll_box):
		return
	if not _finished:
		_elapsed = minf(ROLL_DURATION, _elapsed + delta)
		var p := _elapsed / ROLL_DURATION
		_scroll_box.position.y = lerpf(_start_y, _end_y, p)
		if _elapsed >= ROLL_DURATION:
			_finished = true

func _input(event: InputEvent) -> void:
	if _exiting:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_exit_to(MENU)
		elif event.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_exit_to(LEVEL)
		elif _finished and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_exit_to(MENU)

func _exit_to(path: String) -> void:
	if _exiting:
		return
	_exiting = true
	var tw := create_tween().set_parallel()
	tw.tween_property(_black, "modulate:a", 1.0, 0.45)
	if is_instance_valid(score_player) and score_player.playing:
		tw.tween_property(score_player, "volume_db", -55.0, 0.45)
	tw.finished.connect(func():
		if is_instance_valid(score_player):
			score_player.stop()
		get_tree().paused = false
		get_tree().change_scene_to_file(path)
	)
