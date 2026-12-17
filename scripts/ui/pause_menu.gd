extends CanvasLayer

const LEVEL := "res://scenes/levels/level3.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const PANEL := "res://assets/sprites/ui/gothic_panel_9slice.png"
const GOLD := Color("#E6C280")
const BONE := Color("#E8DEC8")

var _lighting: CanvasItem
var _gameplay_can_pause: Callable
var _previous_mouse_mode: Input.MouseMode
var _owns_pause := false
var _leaving := false

var _header: Label
var _main: VBoxContainer
var _options: VBoxContainer
var _resume_button: Button
var _volume: HSlider
var _percentage: Label
var _sound: Button
var _music: Button
var _display: Button
var _vsync: Button
var _brightness: Button

@onready var _settings = get_node("/root/SettingsManager")
@onready var _sfx: Node = get_node_or_null("/root/SfxSynth")

func configure(tracks: Array, lighting: CanvasItem, gameplay_can_pause: Callable) -> void:
	_lighting = lighting
	_gameplay_can_pause = gameplay_can_pause
	for track in tracks:
		if track is AudioStreamPlayer:
			track.bus = _settings.LEVEL_MUSIC_BUS
	_apply_lighting()

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_build_menu()
	_settings.volume_changed.connect(_refresh_options)

func _input(event: InputEvent) -> void:
	var escape_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if _leaving or not (escape_key or event.is_action_pressed("ui_cancel")):
		return
	if not _owns_pause:
		if get_tree().paused or not _gameplay_can_pause.is_valid() or not _gameplay_can_pause.call():
			return
		get_viewport().set_input_as_handled()
		_open()
		return
	get_viewport().set_input_as_handled()
	if _options.visible:
		_show_main()
	else:
		_resume()

func _open() -> void:
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_owns_pause = true
	get_tree().paused = true
	show()
	_show_main()

func _resume() -> void:
	hide()
	_owns_pause = false
	Input.mouse_mode = _previous_mouse_mode
	get_tree().paused = false

func _change_scene(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	var result := get_tree().change_scene_to_file(path)
	if result != OK:
		_leaving = false
		get_tree().paused = true
		push_error("Could not open %s (error %d)" % [path, result])

func _exit_tree() -> void:
	if get_tree():
		get_tree().paused = false
	Engine.time_scale = 1.0

func _apply_lighting() -> void:
	if is_instance_valid(_lighting):
		_lighting.visible = not _settings.lighting_bright

func _show_main() -> void:
	_header.text = "PAUSED"
	_options.hide()
	_main.show()
	_resume_button.grab_focus()

func _show_options() -> void:
	_header.text = "OPTIONS"
	_main.hide()
	_options.show()
	_refresh_options(_settings.master_volume)
	_volume.grab_focus()

func _refresh_options(volume: float) -> void:
	_volume.set_value_no_signal(volume)
	_percentage.text = "%d%%" % roundi(volume)
	_sound.text = "ON" if volume > 0.0 else "OFF"
	_music.text = "ON" if _settings.music_enabled else "OFF"
	_display.text = "FULLSCREEN" if _settings.is_fullscreen else "WINDOWED"
	_vsync.text = "ON" if _settings.vsync_enabled else "OFF"
	_brightness.text = "BRIGHT" if _settings.lighting_bright else "ATMOSPHERIC"

func _build_menu() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.74)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 460
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	layout.add_theme_constant_override("separation", 16)
	panel.add_child(layout)
	_header = _label("PAUSED", 32, GOLD)
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font_path := "res://assets/fonts/CinzelDecorative-Bold.ttf"
	if ResourceLoader.exists(font_path):
		_header.add_theme_font_override("font", load(font_path) as Font)
	layout.add_child(_header)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 8)
	layout.add_child(_main)
	_resume_button = _button(_main, "RESUME", _resume)
	_button(_main, "OPTIONS", _show_options)
	_button(_main, "RESTART ACT I", _change_scene.bind(LEVEL))
	_button(_main, "MAIN MENU", _change_scene.bind(MENU))
	var reminder := _label("LMB Strike • RMB Parry • Shift Dash • Q Mend • T Overdrive", 12, Color("#B5A594"))
	reminder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main.add_child(reminder)

	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 8)
	layout.add_child(_options)
	_options.hide()
	_options.add_child(_label("AUDIO", 15, GOLD))

	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 12)
	_options.add_child(volume_row)
	volume_row.add_child(_label("MASTER VOLUME", 14, BONE))
	_volume = HSlider.new()
	_volume.max_value = 100
	_volume.step = 1
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slider_track := _flat(Color("#211925"), Color("#644E41"), 1)
	slider_track.content_margin_top = 3
	slider_track.content_margin_bottom = 3
	_volume.add_theme_stylebox_override("slider", slider_track)
	_volume.add_theme_stylebox_override("grabber_area", _flat(Color("#87534E"), Color("#87534E"), 1))
	_volume.add_theme_stylebox_override("grabber_area_highlight", _flat(Color("#AF715D"), GOLD, 1))
	_volume.add_theme_stylebox_override("focus", _focus_style())
	_volume.mouse_entered.connect(_cue.bind("menu_move", -12.0))
	_volume.value_changed.connect(_settings.set_volume)
	volume_row.add_child(_volume)
	_percentage = _label("", 14, BONE)
	_percentage.custom_minimum_size.x = 44
	_percentage.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(_percentage)

	_sound = _toggle_row("SOUND", func(): _settings.toggle_sound())
	_music = _toggle_row("MUSIC", func(): _settings.set_music_enabled(not _settings.music_enabled))
	_options.add_child(_label("GRAPHICS", 15, GOLD))
	_display = _toggle_row("DISPLAY", func(): _settings.set_fullscreen(not _settings.is_fullscreen))
	_vsync = _toggle_row("VSYNC", func(): _settings.set_vsync(not _settings.vsync_enabled))
	_brightness = _toggle_row("LIGHTING", func():
		_settings.set_lighting_bright(not _settings.lighting_bright)
		_apply_lighting()
	)
	_button(_options, "BACK", _show_main)

func _toggle_row(text: String, action: Callable) -> Button:
	var row := HBoxContainer.new()
	_options.add_child(row)
	var label := _label(text, 14, BONE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var toggle := _button(row, "", func():
		action.call()
		_refresh_options(_settings.master_volume)
	)
	toggle.custom_minimum_size.x = 160
	return toggle

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(parent: Container, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_hover_color", BONE)
	button.add_theme_color_override("font_focus_color", BONE)
	button.add_theme_stylebox_override("normal", _flat(Color("#1B1522"), Color("#49382F"), 1))
	button.add_theme_stylebox_override("hover", _flat(Color("#29202D"), Color("#A4815B"), 1))
	button.add_theme_stylebox_override("pressed", _flat(Color("#34222D"), GOLD, 1))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.mouse_entered.connect(_cue.bind("menu_move", -12.0))
	button.pressed.connect(func():
		_cue("menu_confirm", -10.0)
		action.call()
	)
	parent.add_child(button)
	return button

func _cue(cue: String, volume: float) -> void:
	if _sfx:
		_sfx.call("play", cue, volume)

func _focus_style() -> StyleBoxFlat:
	var outline := _flat(Color.TRANSPARENT, Color("#C29B6B"), 2)
	outline.draw_center = false
	return outline

func _flat(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(2)
	return style

func _panel_style() -> StyleBox:
	var style: StyleBox
	if ResourceLoader.exists(PANEL):
		var frame := StyleBoxTexture.new()
		frame.texture = load(PANEL) as Texture2D
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			frame.set_texture_margin(side, 19)
		style = frame
	else:
		style = _flat(Color("#120E18"), Color("#7A5C43"), 2)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 24)
	return style
