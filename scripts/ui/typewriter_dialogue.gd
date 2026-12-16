extends CanvasLayer
class_name TypewriterDialogue

signal dialogue_finished

var _panel: PanelContainer = null
var _speaker_lbl: Label = null
var _body_lbl: RichTextLabel = null
var _prompt_lbl: Label = null

var _lines: Array = []
var _line_idx: int = 0
var _char_idx: int = 0
var _char_timer: float = 0.0
var _typing: bool = false
var _active: bool = false
var _pulse: float = 0.0

const CHAR_INTERVAL := 0.028

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -460
	_panel.offset_top = -228
	_panel.offset_right = 460
	_panel.offset_bottom = -42

	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.09, 0.88)
	style.border_color = Color(0.54, 0.41, 0.27, 0.90)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 14.0
	_panel.add_theme_stylebox_override("panel", style)
	root.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	var font_res: Font = null
	if ResourceLoader.exists("res://assets/fonts/CinzelDecorative-Bold.ttf"):
		font_res = load("res://assets/fonts/CinzelDecorative-Bold.ttf")

	_speaker_lbl = Label.new()
	_speaker_lbl.text = "OVERLORD"
	if font_res:
		_speaker_lbl.add_theme_font_override("font", font_res)
	_speaker_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.add_theme_color_override("font_color", Color(0.95, 0.65, 1.0, 1.0))
	vbox.add_child(_speaker_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = false
	_body_lbl.fit_content = false
	_body_lbl.scroll_active = false
	_body_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("normal_font_size", 21)
	_body_lbl.add_theme_color_override("default_color", Color(0.96, 0.95, 1.0, 1.0))
	_body_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_body_lbl.add_theme_constant_override("outline_size", 1)
	vbox.add_child(_body_lbl)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "[ SPACE / CLICK ]"
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_prompt_lbl.add_theme_font_size_override("font_size", 13)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.75, 0.68, 0.95, 0.85))
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_prompt_lbl.add_theme_constant_override("outline_size", 1)
	vbox.add_child(_prompt_lbl)

func start_dialogue(entries: Array) -> void:
	if entries.is_empty():
		emit_signal("dialogue_finished")
		return
	_lines = entries.duplicate()
	_line_idx = 0
	_active = true
	visible = true
	_begin_line()

func _begin_line() -> void:
	var entry: Dictionary = _lines[_line_idx]
	_speaker_lbl.text = str(entry.get("speaker", "UNKNOWN"))
	_speaker_lbl.add_theme_color_override("font_color", entry.get("color", Color(0.95, 0.65, 1.0, 1.0)))
	_body_lbl.text = str(entry.get("text", ""))
	_body_lbl.visible_characters = 0
	_char_idx = 0
	_char_timer = 0.0
	_typing = true

func _process(delta: float) -> void:
	if not _active:
		return
	_pulse += delta * 4.5
	if _prompt_lbl:
		_prompt_lbl.modulate.a = 0.45 + 0.55 * sin(_pulse) if not _typing else 0.25

	if not _typing:
		return

	_char_timer += delta
	while _char_timer >= CHAR_INTERVAL and _typing:
		_char_timer -= CHAR_INTERVAL
		_char_idx += 1
		var full_txt: String = _body_lbl.text
		_body_lbl.visible_characters = _char_idx
		if _char_idx <= full_txt.length():
			var ch := full_txt[_char_idx - 1]
			if ch != " " and ch != "\n" and ch != "*":
				var sfx := get_node_or_null("/root/SfxSynth")
				if sfx and sfx.has_method("play_voice"):
					sfx.play_voice(str(_lines[_line_idx].get("voice", "overlord")))
			if ch in [".", "!", "?"]:
				_char_timer -= CHAR_INTERVAL * 3.0
		if _char_idx >= full_txt.length():
			_typing = false

func _input(event: InputEvent) -> void:
	if not _active:
		return
	var advance: bool = (
		(event is InputEventKey and event.pressed and not event.is_echo() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_Z])
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	)
	if not advance:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_typing = false
		_body_lbl.visible_characters = -1
	else:
		_line_idx += 1
		if _line_idx >= _lines.size():
			_active = false
			visible = false
			emit_signal("dialogue_finished")
		else:
			_begin_line()
