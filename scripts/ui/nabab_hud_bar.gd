class_name NababHudBar
extends Control

const FRIEND_HP_STRIP_PATH := "res://assets/sprites/ui/nabab_friend_hp_bar.png"
const FRIEND_RAGE_STRIP_PATH := "res://assets/sprites/ui/nabab_friend_rage_bar.png"
const FRAME_COUNT := 5
const FRAME_W := 67
const FRAME_H := 30
const ANIM_FPS := 8.333
const BAR_SLOT := Rect2(5.0, 1.0, 29.0, 4.0)

var _hp_frames: Array[AtlasTexture] = []
var _rage_frames: Array[AtlasTexture] = []
var _bar_sprite: TextureRect
var _hp_trail_rect: ColorRect
var _hp_fill_rect: ColorRect
var _rokto_bg_rect: ColorRect
var _rokto_fill_rect: ColorRect
var _hint_label: Label

var _base_pos: Vector2 = Vector2.ZERO
var _eff_scale: Vector2 = Vector2(3.8, 3.8)
var _current_hp: float = 5.0
var _max_hp: float = 5.0
var _trail_ratio: float = 1.0
var _rokto: float = 0.0
var _max_rokto: float = 100.0
var _is_berserk: bool = false
var _berserk_remaining: float = 0.0
var _berserk_duration: float = 5.0
var _damage_flash: float = 0.0
var _shake_timer: float = 0.0
var _pulse_time: float = 0.0
var _anim_time: float = 0.0
var _anim_idx: int = 0

static func attach_to_hud(hud_root: Control, top_left_pos: Vector2 = Vector2(22.0, 16.0), hud_scale: Vector2 = Vector2(8.5, 8.0)) -> NababHudBar:
	if hud_root == null:
		return null
	for child in hud_root.get_children():
		if child is NababHudBar:
			return child
	var bar := NababHudBar.new()
	bar.name = "NababHudBar"
	bar._base_pos = top_left_pos
	bar._eff_scale = Vector2(3.8, 3.8) if hud_scale.x > 5.0 else hud_scale
	bar.position = top_left_pos
	hud_root.add_child(bar)
	return bar

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bar_w := float(FRAME_W) * _eff_scale.x
	var bar_h := float(FRAME_H) * _eff_scale.y
	custom_minimum_size = Vector2(bar_w, bar_h + 24.0)
	size = custom_minimum_size

	_hp_frames = _slice_strip(FRIEND_HP_STRIP_PATH)
	_rage_frames = _slice_strip(FRIEND_RAGE_STRIP_PATH)

	_bar_sprite = TextureRect.new()
	_bar_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bar_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_bar_sprite.size = Vector2(bar_w, bar_h)
	add_child(_bar_sprite)

	_hp_trail_rect = ColorRect.new()
	_hp_trail_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_trail_rect.color = Color(1.0, 0.72, 0.28, 0.92)
	_hp_trail_rect.position = BAR_SLOT.position * _eff_scale
	_hp_trail_rect.size = BAR_SLOT.size * _eff_scale
	_bar_sprite.add_child(_hp_trail_rect)

	_hp_fill_rect = ColorRect.new()
	_hp_fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill_rect.color = Color(0.84, 0.12, 0.16, 1.0)
	_hp_fill_rect.position = BAR_SLOT.position * _eff_scale
	_hp_fill_rect.size = BAR_SLOT.size * _eff_scale
	_bar_sprite.add_child(_hp_fill_rect)

	# Slim compact Rokto gauge tucked cleanly beneath the bar slot
	var rokto_w := BAR_SLOT.size.x * _eff_scale.x
	_rokto_bg_rect = ColorRect.new()
	_rokto_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rokto_bg_rect.color = Color(0.08, 0.05, 0.09, 0.90)
	_rokto_bg_rect.position = Vector2(BAR_SLOT.position.x * _eff_scale.x, bar_h + 2.0)
	_rokto_bg_rect.size = Vector2(rokto_w, 4.0)
	add_child(_rokto_bg_rect)

	_rokto_fill_rect = ColorRect.new()
	_rokto_fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rokto_fill_rect.color = Color(0.76, 0.10, 0.28, 1.0)
	_rokto_fill_rect.position = Vector2.ZERO
	_rokto_fill_rect.size = Vector2(0.0, 4.0)
	_rokto_bg_rect.add_child(_rokto_fill_rect)

	var hint_box := PanelContainer.new()
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hint_box.position = Vector2(2.0, bar_h + 8.0)
	var hint_sb := StyleBoxFlat.new()
	hint_sb.bg_color = Color(0.06, 0.05, 0.09, 0.85)
	hint_sb.border_color = Color(0.54, 0.41, 0.27, 0.85)
	hint_sb.set_border_width_all(1)
	hint_sb.set_corner_radius_all(2)
	hint_sb.content_margin_left = 6.0
	hint_sb.content_margin_right = 6.0
	hint_sb.content_margin_top = 2.0
	hint_sb.content_margin_bottom = 2.0
	hint_box.add_theme_stylebox_override("panel", hint_sb)
	add_child(hint_box)

	_hint_label = Label.new()
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(0.92, 0.84, 0.78, 0.92))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_hint_label.add_theme_constant_override("outline_size", 1)
	hint_box.add_child(_hint_label)

	_refresh_visuals()

func _slice_strip(path: String) -> Array[AtlasTexture]:
	var out: Array[AtlasTexture] = []
	if not ResourceLoader.exists(path):
		return out
	var tex := load(path) as Texture2D
	if tex == null:
		return out
	for i in range(FRAME_COUNT):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(i * FRAME_W), 0.0, float(FRAME_W), float(FRAME_H))
		out.append(at)
	return out

func set_health(current_hp: float, max_hp: float) -> void:
	var prev_hp := _current_hp
	_max_hp = maxf(max_hp, 1.0)
	_current_hp = clampf(current_hp, 0.0, _max_hp)
	if _current_hp < prev_hp:
		_damage_flash = 1.0
		_shake_timer = 0.22
	else:
		_trail_ratio = maxf(_trail_ratio, _current_hp / _max_hp)
	_refresh_visuals()

func set_rokto(current: float, max_val: float) -> void:
	_max_rokto = maxf(max_val, 1.0)
	_rokto = clampf(current, 0.0, _max_rokto)
	_refresh_visuals()

func set_berserk(active: bool) -> void:
	if _is_berserk == active:
		return
	_is_berserk = active
	if _is_berserk:
		_berserk_duration = 5.0
		_berserk_remaining = 5.0
	else:
		_berserk_remaining = 0.0
	_refresh_visuals()

func set_berserk_time(remaining: float, max_dur: float = 5.0) -> void:
	_berserk_duration = maxf(max_dur, 0.1)
	_berserk_remaining = clampf(remaining, 0.0, maxf(_berserk_duration, remaining))
	_berserk_duration = maxf(_berserk_duration, _berserk_remaining)

func _process(delta: float) -> void:
	_pulse_time += delta
	_anim_time += delta
	var frame_step := 1.0 / ANIM_FPS
	if _anim_time >= frame_step:
		_anim_time = fmod(_anim_time, frame_step)
		_anim_idx = (_anim_idx + 1) % FRAME_COUNT
		_apply_active_frame()

	var hp_ratio := clampf(_current_hp / maxf(_max_hp, 1.0), 0.0, 1.0)
	if _trail_ratio > hp_ratio:
		_trail_ratio = maxf(hp_ratio, _trail_ratio - delta * 0.55)
	if _damage_flash > 0.0:
		_damage_flash = maxf(0.0, _damage_flash - delta * 4.5)
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var amp := 4.5 * (_shake_timer / 0.22)
		position = _base_pos + Vector2(sin(_pulse_time * 58.0) * amp, cos(_pulse_time * 47.0) * amp * 0.6)
	elif position != _base_pos:
		position = _base_pos

	if _hp_trail_rect:
		_hp_trail_rect.size.x = BAR_SLOT.size.x * _eff_scale.x * _trail_ratio
	if _bar_sprite:
		if _current_hp <= 0.0:
			_bar_sprite.modulate = Color(0.42, 0.36, 0.38, 0.85)
		elif _damage_flash > 0.0:
			_bar_sprite.modulate = Color(1.0 + _damage_flash * 0.45, 0.55, 0.55, 1.0)
		elif _is_berserk:
			var p := 0.5 + 0.5 * sin(_pulse_time * 10.0)
			_bar_sprite.modulate = Color(1.0, 0.86 + 0.14 * p, 0.80 + 0.16 * p, 1.0)
		else:
			_bar_sprite.modulate = Color.WHITE

	if _hp_fill_rect:
		if _is_berserk:
			var bp := 0.5 + 0.5 * sin(_pulse_time * 10.0)
			_hp_fill_rect.color = Color(0.96, 0.22 + 0.42 * bp, 0.12 + 0.08 * bp, 1.0)
		else:
			_hp_fill_rect.color = Color(0.84, 0.12, 0.16, 1.0)

	if _rokto_fill_rect and _rokto_bg_rect:
		if _is_berserk:
			_berserk_remaining = maxf(0.0, _berserk_remaining - delta)
			var b_ratio := clampf(_berserk_remaining / maxf(_berserk_duration, 0.01), 0.0, 1.0)
			_rokto_fill_rect.size.x = _rokto_bg_rect.size.x * b_ratio
			var rp := 0.5 + 0.5 * sin(_pulse_time * 8.0)
			_rokto_fill_rect.color = Color(0.98, 0.28 + 0.52 * rp, 0.12 + 0.10 * rp, 1.0)
			if _hint_label:
				_hint_label.text = "BLOOD OVERDRIVE: %.1fs" % _berserk_remaining
		else:
			var r_ratio := clampf(_rokto / maxf(_max_rokto, 1.0), 0.0, 1.0)
			_rokto_fill_rect.size.x = _rokto_bg_rect.size.x * r_ratio
			if r_ratio >= 0.999:
				var rp := 0.5 + 0.5 * sin(_pulse_time * 8.0)
				_rokto_fill_rect.color = Color(0.95, 0.24 + 0.54 * rp, 0.14 + 0.12 * rp, 1.0)
			else:
				_rokto_fill_rect.color = Color(0.76, 0.10, 0.28, 1.0)

func _apply_active_frame() -> void:
	if not _bar_sprite:
		return
	var frames := _rage_frames if (_is_berserk and _rage_frames.size() == FRAME_COUNT) else _hp_frames
	if frames.size() == FRAME_COUNT:
		_bar_sprite.texture = frames[_anim_idx]

func _refresh_visuals() -> void:
	_apply_active_frame()
	if _hp_fill_rect:
		var hp_ratio := clampf(_current_hp / maxf(_max_hp, 1.0), 0.0, 1.0)
		_hp_fill_rect.size.x = BAR_SLOT.size.x * _eff_scale.x * hp_ratio

	if _rokto_fill_rect and _rokto_bg_rect:
		if _is_berserk:
			var b_ratio := clampf(_berserk_remaining / maxf(_berserk_duration, 0.01), 0.0, 1.0)
			_rokto_fill_rect.size.x = _rokto_bg_rect.size.x * b_ratio
		else:
			var r_ratio := clampf(_rokto / maxf(_max_rokto, 1.0), 0.0, 1.0)
			_rokto_fill_rect.size.x = _rokto_bg_rect.size.x * r_ratio

	if _hint_label:
		if _is_berserk:
			_hint_label.text = "BLOOD OVERDRIVE: %.1fs" % _berserk_remaining
			_hint_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
		else:
			var t_text := "T: BLOOD OVERDRIVE!" if _rokto >= 100.0 else ("T: SACRIFICE (1 HP)" if _current_hp > 1.0 else "T: NEED 100 ROKTO / >1 HP")
			_hint_label.text = "Q: HEAL | " + t_text
			_hint_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0) if _rokto >= 100.0 else Color(0.92, 0.84, 0.78, 0.92))
