class_name NababHudBar
extends Control

const HUD_TEX_PATH := "res://assets/sprites/ui/ui_game_hud.png"

const DRAIN_SHADER := """
shader_type canvas_item;

uniform float hp_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float flash_amt : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	// Frame width is 64px in a 256px horizontal strip (4 frames)
	float frame_x = mod(UV.x * 256.0, 64.0);
	// Dark purple fill color in ui_game_hud.png is (69, 40, 60) -> (0.2706, 0.1569, 0.2353)
	vec3 purple_target = vec3(0.2706, 0.1569, 0.2353);
	if (col.a > 0.1 && frame_x >= 18.0 && distance(col.rgb, purple_target) < 0.05) {
		float bar_t = clamp((frame_x - 18.0) / 17.0, 0.0, 1.0);
		if (bar_t > hp_ratio) {
			col.rgb = vec3(0.04, 0.02, 0.06);
		} else if (flash_amt > 0.01) {
			col.rgb = mix(col.rgb, vec3(0.95, 0.45, 0.85), flash_amt * 0.65);
		}
	} else if (col.a > 0.1 && flash_amt > 0.01) {
		col.rgb = mix(col.rgb, vec3(1.0, 0.6, 0.7), flash_amt * 0.35);
	}
	COLOR = col;
}
"""

var anim_sprite: AnimatedSprite2D = null
var shader_mat: ShaderMaterial = null
var current_ratio: float = 1.0
var _hp_tween: Tween = null
var _flash_tween: Tween = null
var _base_pos: Vector2 = Vector2.ZERO

static func attach_to_hud(hud_root: Control, top_left_pos: Vector2 = Vector2(22.0, 16.0), hud_scale: Vector2 = Vector2(8.5, 8.0)) -> NababHudBar:
	if not hud_root:
		return null
	var existing := hud_root.get_node_or_null("NababHudBar") as NababHudBar
	if existing:
		return existing

	# Hide legacy text / heart container if present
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
	if not ResourceLoader.exists(HUD_TEX_PATH):
		return
	var tex := load(HUD_TEX_PATH) as Texture2D
	if not tex:
		return

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 7.0)
	for i in range(4):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 64 + 1, 1, 37, 17)
		sf.add_frame("idle", at)

	var sh := Shader.new()
	sh.code = DRAIN_SHADER
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = sh
	shader_mat.set_shader_parameter("hp_ratio", 1.0)
	shader_mat.set_shader_parameter("flash_amt", 0.0)

	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.name = "HudAnim"
	anim_sprite.sprite_frames = sf
	anim_sprite.centered = false
	anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim_sprite.material = shader_mat
	anim_sprite.play("idle")
	add_child(anim_sprite)

func set_health(current_hp: float, max_hp: float) -> void:
	if not shader_mat:
		return
	var target_ratio := clampf(current_hp / maxf(1.0, max_hp), 0.0, 1.0)
	var took_damage := target_ratio < current_ratio - 0.001

	if _hp_tween and _hp_tween.is_valid():
		_hp_tween.kill()
	_hp_tween = create_tween()
	_hp_tween.tween_method(
		func(v: float):
			current_ratio = v
			if shader_mat:
				shader_mat.set_shader_parameter("hp_ratio", v),
		current_ratio,
		target_ratio,
		0.38
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if took_damage:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		shader_mat.set_shader_parameter("flash_amt", 1.0)
		_flash_tween = create_tween()
		_flash_tween.tween_method(
			func(v: float):
				if shader_mat:
					shader_mat.set_shader_parameter("flash_amt", v),
			1.0,
			0.0,
			0.30
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# Gentle HUD hit nudge
		position = _base_pos + Vector2(-4.0, 2.0)
		var pos_tw := create_tween()
		pos_tw.tween_property(self, "position", _base_pos, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
