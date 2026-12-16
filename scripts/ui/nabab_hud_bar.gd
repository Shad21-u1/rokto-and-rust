class_name NababHudBar
extends Control

const HUD_FRAME := preload("res://assets/sprites/ui/nabab_v2_hud_frame.png")
const HP_MASK := preload("res://assets/sprites/ui/nabab_v2_hud_fill_mask.png")
const HP_SLOT := Rect2(13, 2, 22, 6)
const HP_COLOR := Color("#cc1f34")

var current_ratio: float = 1.0
var _target_ratio := 1.0
var _frame: TextureRect
var _hp_progress: TextureProgressBar
var _hp_tween: Tween
var _flash_tween: Tween
var _base_pos: Vector2 = Vector2.ZERO
var _rokto := 0.0
var _rokto_ratio := 0.0
var _current_hp := 5.0
var _mend_ready := false
var _pulse := 0.0

static func attach_to_hud(hud_root: Control, top_left_pos: Vector2 = Vector2(22.0, 16.0), hud_scale: Vector2 = Vector2(8.5, 8.0)) -> NababHudBar:
	if not hud_root:
		return null
	var existing := hud_root.get_node_or_null("NababHudBar") as NababHudBar
	if existing:
		return existing

	var old_health := hud_root.get_node_or_null("HEALTH")
	if old_health:
		old_health.visible = false

	var bar := load("res://scripts/ui/nabab_hud_bar.gd").new() as NababHudBar
	bar.name = "NababHudBar"
	bar.position = top_left_pos
	bar._base_pos = top_left_pos
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.scale = hud_scale
	hud_root.add_child(bar)
	bar._build()
	return bar

func _build() -> void:
	set_process(false)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = HUD_FRAME.get_size()

	var backing := _add_texture_layer(HP_MASK)
	backing.name = "HealthBacking"
	backing.modulate = Color("#18151c")

	# Crop the fill texture to its slot so percentages exclude the portrait.
	var slot_texture := AtlasTexture.new()
	slot_texture.atlas = HP_MASK
	slot_texture.region = HP_SLOT
	slot_texture.filter_clip = true

	_hp_progress = TextureProgressBar.new()
	_hp_progress.name = "HealthFill"
	_hp_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_progress.texture_progress = slot_texture
	_hp_progress.tint_progress = HP_COLOR
	_hp_progress.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	_hp_progress.max_value = 100.0
	_hp_progress.step = 0.1
	_hp_progress.value = 100.0
	_hp_progress.position = HP_SLOT.position
	_hp_progress.size = HP_SLOT.size
	add_child(_hp_progress)

	_frame = _add_texture_layer(HUD_FRAME)
	_frame.name = "HealthFrame"

func _add_texture_layer(texture: Texture2D) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = texture
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = size
	add_child(layer)
	return layer

func set_rokto(current: float, max_val: float) -> void:
	_rokto = current
	_rokto_ratio = clampf(current / max_val, 0.0, 1.0) if max_val > 0.0 else 0.0
	_mend_ready = current >= 50.0
	set_process(_rokto_ratio >= 1.0)
	queue_redraw()

func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta * 5.0, TAU)
	queue_redraw()

func _draw() -> void:
	# Use the HP slot's horizontal bounds and draw beneath the frame in screen pixels.
	var meter_origin := Vector2(HP_SLOT.position.x, HUD_FRAME.get_height() + 1.0)
	draw_set_transform(meter_origin, 0.0, Vector2.ONE / scale)
	var width := roundf(HP_SLOT.size.x * scale.x)
	var track := Rect2(0, 0, width, 6)
	var fill := Color("ce123b")
	if _rokto_ratio >= 1.0:
		var intensity := 0.5 + 0.5 * sin(_pulse)
		fill = Color("ff3934").lerp(Color("ffce58"), intensity)
		draw_rect(track.grow(5), Color(1.0, 0.14, 0.05, 0.15 + intensity * 0.25))
	draw_rect(track.grow(2), Color("190d1c"))
	draw_rect(track, Color("49182a"))
	if _rokto_ratio > 0.0:
		var filled := width * _rokto_ratio
		draw_rect(Rect2(0, 0, filled, 6), fill)
		draw_rect(Rect2(0, 0, filled, 1), fill.lightened(0.5))
	draw_rect(Rect2(floorf(width * 0.5), 0, 1, 6), Color("190d1c"))
	var t_hint := ""
	if _rokto >= 100.0:
		t_hint = "T: BLOOD OVERDRIVE!"
	elif _current_hp > 1.0:
		t_hint = "T: SACRIFICE (1 HP)"
	var tag := ""
	if _mend_ready and not t_hint.is_empty():
		tag = "Q: HEAL    " + t_hint
	elif _mend_ready:
		tag = "Q: HEAL"
	else:
		tag = t_hint
	if not tag.is_empty():
		var font := get_theme_default_font()
		var hint_col := Color("ff6b7a") if (_rokto < 100.0 and not _mend_ready) else Color("ffda98")
		draw_string_outline(font, Vector2(0, 23), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("190d1c"))
		draw_string(font, Vector2(0, 23), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, hint_col)

func set_health(current_hp: float, max_hp: float) -> void:
	_current_hp = current_hp
	queue_redraw()
	if not _hp_progress:
		return
	var target_ratio := clampf(current_hp / maxf(1.0, max_hp), 0.0, 1.0)
	if is_equal_approx(target_ratio, _target_ratio):
		return
	var took_damage := target_ratio < _target_ratio
	_target_ratio = target_ratio

	if _hp_tween and _hp_tween.is_valid():
		_hp_tween.kill()
	_hp_tween = create_tween()
	_hp_tween.tween_method(_update_health_fill, current_ratio, _target_ratio, 0.38) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if took_damage:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		_hp_progress.tint_progress = Color("#ff7487")
		_frame.modulate = Color(1.6, 1.16, 1.2)
		position = _base_pos + Vector2(-4.0, 2.0)
		_flash_tween = create_tween().set_parallel()
		_flash_tween.tween_property(_hp_progress, "tint_progress", HP_COLOR, 0.30) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_flash_tween.tween_property(_frame, "modulate", Color.WHITE, 0.30) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_flash_tween.tween_property(self, "position", _base_pos, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_health_fill(ratio: float) -> void:
	current_ratio = ratio
	_hp_progress.value = ratio * 100.0
