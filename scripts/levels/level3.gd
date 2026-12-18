@tool
extends Node2D

@onready var player = get_node_or_null("SETUP/player")
@onready var camera: Camera2D = get_node_or_null("SETUP/player/Camera2D")
@onready var bg_tiles: TileMapLayer = get_node_or_null("ENVIRONMENT/BG_Tiles")
@onready var fg_tiles: TileMapLayer = get_node_or_null("ENVIRONMENT/FG_Tiles")
@onready var props_node: Node2D = get_node_or_null("ENVIRONMENT/PropsBack")
@onready var lights_node: Node2D = get_node_or_null("ENVIRONMENT/AnimatedLights")
@onready var darkness_rect: ColorRect = get_node_or_null("LightingLayer/DarknessShader")
@onready var bg_music = get_node_or_null("MANAGERS/bg_music")
@onready var status_banner: Label = get_node_or_null("CANVASSES/Canvas/status")
@onready var objective_label: Label = get_node_or_null("CANVASSES/Canvas/ObjectiveLabel")
@onready var boss_vbox: Control = get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH")
@onready var boss_label: Label = get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH/BossLabel")
@onready var boss_hp_bar: ProgressBar = get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH/BOSSHEALTH")

@onready var key_area: Area2D = get_node_or_null("PLACEHOLDERS/Placeholder_Key")
@onready var secret_chest: Area2D = get_node_or_null("PLACEHOLDERS/SecretChest")
@onready var gate1_body: StaticBody2D = get_node_or_null("PLACEHOLDERS/Placeholder_Gate1")
@onready var gate2_body: StaticBody2D = get_node_or_null("PLACEHOLDERS/Placeholder_Gate2")
@onready var mini_boss: Area2D = get_node_or_null("PLACEHOLDERS/Placeholder_MiniBoss")
@onready var main_boss: Area2D = get_node_or_null("PLACEHOLDERS/Placeholder_Boss")

const NababHudBarScript = preload("res://scripts/ui/nabab_hud_bar.gd")
const TypewriterDialogueScript = preload("res://scripts/ui/typewriter_dialogue.gd")
const EnemyScript = preload("res://scripts/levels/level3_enemy.gd")
const MovingPlatformScript = preload("res://scripts/levels/moving_platform.gd")

var heart_icons: Array = []
var heart_full_tex: Texture2D = null
var heart_empty_tex: Texture2D = null
var nabab_hud_bar: Control = null
var dialogue_ui: CanvasLayer = null
var boss_music: AudioStreamPlayer = null

var has_key: bool = false
var has_colosseum_key: bool = false
var chest_opened: bool = false
var gate1_opened: bool = false
var mini_boss_intro_done: bool = false
var mini_boss_defeated: bool = false
var keep_hatch_opened: bool = false
var gate2_opened: bool = false
var boss_defeated: bool = false
var boss_fight_started: bool = false
var boss_phase2_triggered: bool = false
var teleporter_unlocked: bool = false
var current_checkpoint: Vector2 = Vector2(96, 936)
var spike_cooldown: float = 0.0

var lore_spots: Array = []
var teleporter_spots: Array = []
var interact_prompt: PanelContainer = null
var interact_key_icon: TextureRect = null
var interact_text_label: Label = null
var key_tex_e: Texture2D = null
var key_tex_f: Texture2D = null

var warm_lights: Array = []
var cool_lights: Array = []
var chest_sprite: AnimatedSprite2D = null
var tutorial_plaques: Array[Control] = []
var world_ui_layer: CanvasLayer = null
var _unshaded_mat: CanvasItemMaterial = null
var keep_floor_hatch: StaticBody2D = null
var colosseum_key_area: Area2D = null
var _parry_assist_used: bool = false
var _parry_assist_active: bool = false
var _first_parry_shown: bool = false
var _tut_step: int = 0
var _tut_panel: PanelContainer = null
var _tut_row: HBoxContainer = null
var _tut_mob: Node2D = null
var _tut_jump_triggered: bool = false
var _tut_hit_landed: bool = false
var _tut_parry_done: bool = false
var _tut_step3_shown: bool = false
var _tut_dash_done: bool = false
var _tut_overdrive_done: bool = false
var _tut_last_injured: bool = false
var _tut_belfry_hint: PanelContainer = null

var _parry_slowmo_active: bool = false
var _parry_slowmo_token: int = 0
var _parry_slowmo_until_ms: int = 0
var _parry_slowmo_cd_mob_until: int = 0
var _parry_slowmo_cd_boss_until: int = 0
var _tut_slowmo_cd_until: int = 0
var _boss_death_slowmo: bool = false
var _slowmo_vignette: ColorRect = null
var _motion_blur_rect: ColorRect = null
var _motion_blur_mat: ShaderMaterial = null
var _cam_zoom_tween: Tween = null
var _target_cam_zoom: Vector2 = GAMEPLAY_ZOOM

const GAMEPLAY_ZOOM := Vector2(4.2, 4.2)
const RV_SPRITES := "res://assets/sprites/ruin_valley/"
const GP_SPRITES := "res://assets/sprites/gothic_pack/"
const CD_SPRITES := "res://assets/sprites/castle_dungeon/"

# Tile atlas coordinates in res://assets/tilesets/gothic_church_tileset.tres (source 0)
const TILE_FILL := Vector2i(1, 5)
const TILE_BG_INDIGO := Vector2i(8, 1)

# 3-row beveled flagstone floor sets (Variant A: cols 0..2, Variant B: cols 4..6)
const TILE_TOP_L := Vector2i(0, 10)
const TILE_TOP_M_A := Vector2i(1, 10)
const TILE_TOP_M_B := Vector2i(5, 10)
const TILE_TOP_R := Vector2i(2, 10)
const TILE_LIP_L := Vector2i(0, 11)
const TILE_LIP_M_A := Vector2i(1, 11)
const TILE_LIP_M_B := Vector2i(5, 11)
const TILE_LIP_R := Vector2i(2, 11)
const TILE_SHAD_L := Vector2i(0, 12)
const TILE_SHAD_M_A := Vector2i(1, 12)
const TILE_SHAD_M_B := Vector2i(5, 12)
const TILE_SHAD_R := Vector2i(2, 12)

# Textured vertical cliff stone & carved purple ceiling soffit blocks
const TILE_WALL_L_TOP := Vector2i(7, 5)
const TILE_WALL_L_A := Vector2i(7, 6)
const TILE_WALL_L_B := Vector2i(7, 7)
const TILE_WALL_R_TOP := Vector2i(8, 5)
const TILE_WALL_R_A := Vector2i(8, 6)
const TILE_WALL_R_B := Vector2i(8, 7)
const TILE_SOFFIT_A := Vector2i(1, 8)
const TILE_SOFFIT_B := Vector2i(2, 8)
const TILE_SOFFIT_C := Vector2i(4, 8)
const TILE_SOFFIT_D := Vector2i(5, 8)

const TILE_PLAT_L := Vector2i(8, 10)
const TILE_PLAT_M := Vector2i(9, 10)
const TILE_PLAT_R := Vector2i(10, 10)
const TILE_BRIDGE := Vector2i(9, 10)

# Exact measured tight bboxes in church_bg_clean.png & church_columns.png
# Note: church_tileset.png row-10 flagstones have an 8 px top transparent margin (surface = tile_y * 16 + 8)!
const FLOOR_VISUAL_OFFSET := 8.0
const RECT_WINDOW := Rect2(4, 22, 151, 175)
const RECT_SCONCE := Rect2(327, 79, 49, 81)
const RECT_TOMBSTONE := Rect2(668, 108, 71, 92)
const RECT_ALTAR := Rect2(909, 76, 129, 117)
const RECT_COL_CAPITAL := Rect2(124, 0, 114, 135)
const RECT_COL_SHAFT := Rect2(124, 135, 114, 35)
const RECT_COL_BASE := Rect2(124, 170, 114, 20)

func _ready() -> void:
	_install_pause_menu.call_deferred()
	_build_world_tiles()
	_build_castle_props()
	_build_animated_lights()
	_decorate_gameplay_objects()
	if Engine.is_editor_hint():
		return

	add_to_group("level_controller")
	print("[Level3] Initializing The Fallen Crown (Ravensfall) Act 1...")
	if camera:
		camera.zoom = GAMEPLAY_ZOOM
		camera.make_current()
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.position_smoothing_enabled = false
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 3840
		camera.limit_bottom = 1120

	_ensure_world_ui_layer()
	_style_hud_banner(status_banner)
	_style_hud_banner(objective_label)
	_setup_hud_hearts()
	_setup_dialogue_and_audio()
	_setup_dead_cells_features()
	_connect_gameplay()
	_update_objective("ASCEND THE BELFRY FOR THE ROYAL KEY")

	if bg_music and not bg_music.playing:
		if bg_music.stream is AudioStreamMP3:
			bg_music.stream.loop = true
		bg_music.play()

func _setup_dialogue_and_audio() -> void:
	dialogue_ui = TypewriterDialogueScript.new()
	add_child(dialogue_ui)

	if ResourceLoader.exists("res://assets/audio/music/Heroic Demise (New).mp3"):
		boss_music = AudioStreamPlayer.new()
		boss_music.name = "BossBattleMusic"
		boss_music.stream = load("res://assets/audio/music/Heroic Demise (New).mp3")
		if boss_music.stream is AudioStreamMP3:
			boss_music.stream.loop = true
		boss_music.volume_db = -30.0
		add_child(boss_music)

func _crossfade_to_boss_music() -> void:
	if bg_music and bg_music.playing:
		var tw_out := create_tween()
		tw_out.tween_property(bg_music, "volume_db", -38.0, 0.8)
		tw_out.finished.connect(func():
			if is_instance_valid(bg_music):
				bg_music.stop()
		)
	if boss_music and not boss_music.playing:
		boss_music.volume_db = -24.0
		boss_music.play()
		var tw_in := create_tween()
		tw_in.tween_property(boss_music, "volume_db", -4.0, 1.0)

func _play_sfx(sfx_name: String, vol: float = -4.0) -> void:
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play(sfx_name, vol)

func _run_boss_dialogue(lines: Array, on_done: Callable) -> void:
	if not dialogue_ui:
		on_done.call()
		return
	if player and player.has_method("lock_controls"):
		player.lock_controls()
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.set("active", false)
	var cb: Array = []
	cb.append(func():
		if player and player.has_method("unlock_controls"):
			player.unlock_controls()
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e != mini_boss:
				e.set("active", true)
		on_done.call()
	)
	dialogue_ui.dialogue_finished.connect(cb[0], CONNECT_ONE_SHOT)
	var cleaned_lines := lines.duplicate(true)
	for line: Dictionary in cleaned_lines:
		var dialogue_text := str(line.get("text", "")).strip_edges()
		while dialogue_text.begins_with("*"):
			dialogue_text = dialogue_text.substr(1).strip_edges()
		line["text"] = dialogue_text
	dialogue_ui.start_dialogue(cleaned_lines)

func _setup_dead_cells_features() -> void:
	lore_spots.clear()
	teleporter_spots.clear()

	# 1. Lore Examinable Spots (pos.y is the exact floor surface so shrines sit 100% flush!)
	lore_spots.append({
		"pos": Vector2(288, 928),
		"lines": [
			{"speaker": "THE RAVEN", "voice": "narrator", "color": Color(0.95, 0.92, 0.55), "text": "Ravensfall remembers the iron that bound you. Parry their steel—feed the blood."}
		]
	})
	lore_spots.append({
		"pos": Vector2(424, 272),
		"lines": [
			{"speaker": "VAULT INSCRIPTION", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "The wardens took to the spires. Turn their fire back to drag them down."}
		]
	})

	# 2. Teleporter Runes (pos.y is exact stone floor surface across all 4 major wings)
	teleporter_spots.append({"pos": Vector2(640, 928), "label": "NAVE RUNE"})
	teleporter_spots.append({"pos": Vector2(1904, 240), "label": "WATCHTOWER RUNE"})
	teleporter_spots.append({"pos": Vector2(2384, 416), "label": "KEEP RUNE"})
	teleporter_spots.append({"pos": Vector2(3136, 928), "label": "COLOSSEUM RUNE"})
	teleporter_spots.append({
		"pos": Vector2(1628, 928),
		"label": "RETURN TO GATE 2",
		"direct_dest": Vector2(2920, 416),
		"always_unlocked": true,
	})

	var make_grounded_prop := func(texture: Texture2D, ground: Vector2) -> Sprite2D:
		var prop := Sprite2D.new()
		prop.texture = texture
		prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		prop.centered = false
		prop.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		prop.position = ground + Vector2(0.0, FLOOR_VISUAL_OFFSET)
		prop.z_index = -1
		add_child(prop)
		return prop

	var shrine_texture := preload("res://assets/sprites/gothic_pack/lore_shrine.png")
	for lore in lore_spots:
		var shrine: Sprite2D = make_grounded_prop.call(shrine_texture, lore["pos"])
		shrine.modulate = Color(1.10, 1.01, 0.91)

	var waystone_texture := preload("res://assets/sprites/gothic_pack/waystone_portal.png")
	for teleporter in teleporter_spots:
		var waystone: Sprite2D = make_grounded_prop.call(waystone_texture, teleporter["pos"])
		var unlocked_now: bool = teleporter_unlocked or bool(teleporter.get("always_unlocked", false))
		waystone.modulate = Color(1.15, 0.95, 1.1) if unlocked_now else Color(0.55, 0.52, 0.62)
		teleporter["sprite"] = waystone

	const KEYS_DIR := "res://assets/sprites/ui/pixel_keys/Tiles Black/"
	key_tex_e = load(KEYS_DIR + "pxkb_e.png") if ResourceLoader.exists(KEYS_DIR + "pxkb_e.png") else null
	key_tex_f = load(KEYS_DIR + "pxkb_f.png") if ResourceLoader.exists(KEYS_DIR + "pxkb_f.png") else null

	_ensure_world_ui_layer()
	interact_prompt = PanelContainer.new()
	interact_prompt.visible = false
	interact_prompt.z_index = 25
	interact_prompt.scale = Vector2(0.25, 0.25)
	interact_prompt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	interact_prompt.material = _unshaded_mat
	var sb := _make_clean_plaque_style()
	interact_prompt.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	interact_prompt.add_child(hbox)

	interact_key_icon = TextureRect.new()
	interact_key_icon.custom_minimum_size = Vector2(36, 36)
	interact_key_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	interact_key_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interact_key_icon.material = _unshaded_mat
	hbox.add_child(interact_key_icon)

	interact_text_label = Label.new()
	interact_text_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	interact_text_label.material = _unshaded_mat
	interact_text_label.add_theme_font_size_override("font_size", 28)
	interact_text_label.add_theme_color_override("font_color", Color(0.98, 0.91, 0.68, 1.0))
	interact_text_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	interact_text_label.add_theme_constant_override("outline_size", 3)
	hbox.add_child(interact_text_label)
	world_ui_layer.add_child(interact_prompt)
	_build_crypt_tutorial_plaques()

func _ensure_world_ui_layer() -> void:
	if _unshaded_mat == null:
		_unshaded_mat = CanvasItemMaterial.new()
		_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if world_ui_layer == null or not is_instance_valid(world_ui_layer):
		world_ui_layer = CanvasLayer.new()
		world_ui_layer.name = "WorldUILayer"
		world_ui_layer.layer = 2
		world_ui_layer.follow_viewport_enabled = true
		world_ui_layer.follow_viewport_scale = 1.0
		add_child(world_ui_layer)
	if _slowmo_vignette == null or not is_instance_valid(_slowmo_vignette):
		var vig_layer := CanvasLayer.new()
		vig_layer.name = "SlowMoVignetteLayer"
		vig_layer.layer = 3
		add_child(vig_layer)
		_slowmo_vignette = ColorRect.new()
		_slowmo_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slowmo_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
		_slowmo_vignette.color = Color(0.28, 0.56, 0.92, 0.0)
		vig_layer.add_child(_slowmo_vignette)
	if _motion_blur_rect == null or not is_instance_valid(_motion_blur_rect):
		var mb_layer := CanvasLayer.new()
		mb_layer.name = "MotionBlurLayer"
		mb_layer.layer = 4
		add_child(mb_layer)
		_motion_blur_rect = ColorRect.new()
		_motion_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_motion_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_motion_blur_rect.visible = false
		_motion_blur_mat = ShaderMaterial.new()
		var mb_shader := Shader.new()
		mb_shader.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 0.04) = 0.0;
uniform vec2 blur_dir = vec2(1.0, 0.35);
void fragment() {
	vec2 dir = normalize(blur_dir + (UV - vec2(0.5)) * 0.65) * blur_amount;
	vec4 col = vec4(0.0);
	for (int i = -3; i <= 3; i++) {
		col += texture(screen_tex, clamp(SCREEN_UV + dir * float(i) * 0.33, vec2(0.001), vec2(0.999)));
	}
	COLOR = col / 7.0;
}
"""
		_motion_blur_mat.shader = mb_shader
		_motion_blur_rect.material = _motion_blur_mat
		mb_layer.add_child(_motion_blur_rect)

func _exit_tree() -> void:
	_clear_parry_slowmo()
	_boss_death_slowmo = false
	Engine.time_scale = 1.0

func _make_clean_plaque_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.09, 0.85)
	style.border_color = Color(0.54, 0.41, 0.27, 0.88)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _style_hud_banner(lbl: Label) -> void:
	if not lbl:
		return
	lbl.remove_theme_font_override("font")
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("outline_size", 1)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.09, 0.85)
	sb.border_color = Color(0.54, 0.41, 0.27, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	lbl.add_theme_stylebox_override("normal", sb)

func _build_crypt_tutorial_plaques() -> void:
	for p in tutorial_plaques:
		if is_instance_valid(p):
			p.queue_free()
	tutorial_plaques.clear()
	_ensure_world_ui_layer()
	_tut_belfry_hint = _make_plaque_panel()
	_add_plaque_parts(_tut_belfry_hint.get_meta("row"), [
		{"badge": "WALL", "label": "CLING +"},
		{"key": "pxkw_spacebar.png", "label": "JUMP"},
	])
	world_ui_layer.add_child(_tut_belfry_hint)
	_tut_belfry_hint.reset_size()
	_tut_belfry_hint.position = Vector2(1464.0, 890.0) - Vector2(_tut_belfry_hint.size.x * _tut_belfry_hint.scale.x * 0.5, 0.0)

	_tut_panel = _make_plaque_panel()
	_tut_row = _tut_panel.get_meta("row")
	world_ui_layer.add_child(_tut_panel)
	tutorial_plaques.append(_tut_panel)
	_render_tut_step(0)

func _make_plaque_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 22
	panel.scale = Vector2(0.25, 0.25)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel.material = _unshaded_mat
	panel.add_theme_stylebox_override("panel", _make_clean_plaque_style())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	panel.set_meta("row", row)
	return panel

func _add_plaque_parts(row: HBoxContainer, parts: Array) -> void:
	const WHITE_KEYS_DIR := "res://assets/sprites/ui/pixel_keys/Tiles White/"
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for item in parts:
		if item.has("sep"):
			var dot := Label.new()
			dot.text = " • "
			dot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			dot.material = _unshaded_mat
			dot.add_theme_font_size_override("font_size", 28)
			dot.add_theme_color_override("font_color", Color(0.72, 0.62, 0.50, 0.9))
			row.add_child(dot)
			continue
		if item.has("key"):
			var kpath: String = WHITE_KEYS_DIR + str(item["key"])
			if ResourceLoader.exists(kpath):
				var icon := TextureRect.new()
				icon.custom_minimum_size = Vector2(36, 36)
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				icon.material = _unshaded_mat
				icon.texture = load(kpath)
				row.add_child(icon)
		elif item.has("badge"):
			var badge := Label.new()
			badge.text = "[" + str(item["badge"]) + "]"
			badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			badge.material = _unshaded_mat
			badge.add_theme_font_size_override("font_size", 28)
			badge.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86, 1.0))
			badge.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
			badge.add_theme_constant_override("outline_size", 3)
			row.add_child(badge)
		var lbl_str: String = str(item.get("label", ""))
		if lbl_str != "":
			var lbl := Label.new()
			lbl.text = lbl_str
			lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			lbl.material = _unshaded_mat
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.84, 0.98))
			lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
			lbl.add_theme_constant_override("outline_size", 3)
			row.add_child(lbl)

func _render_tut_step(step: int) -> void:
	if not is_instance_valid(_tut_panel) or not is_instance_valid(_tut_row):
		return
	var parts: Array = []
	match step:
		0:
			parts = [{"key": "pxkw_a.png", "label": ""}, {"key": "pxkw_d.png", "label": "MOVE"}]
		1:
			parts = [{"key": "pxkw_spacebar.png", "label": "JUMP"}]
		2:
			parts = [{"badge": "LMB", "label": ""}, {"key": "pxkw_j.png", "label": "STRIKE"}]
		3:
			parts = [{"badge": "RMB", "label": ""}, {"key": "pxkw_e.png", "label": "PARRY THE FLASH!"}]
		4:
			parts = [{"key": "pxkw_shift.png", "label": "PHANTOM DASH"}]
		5:
			parts = [{"key": "pxkw_t.png", "label": "BLOOD OVERDRIVE  (100 ROKTO or 1 HP)"}]
			if player and is_instance_valid(player) and "current_health" in player and "MAX_HEALTH" in player and float(player.current_health) < float(player.MAX_HEALTH):
				parts.append({"sep": true})
				parts.append({"key": "pxkw_q.png", "label": "MEND"})
		_:
			_tut_panel.visible = false
			return
	_add_plaque_parts(_tut_row, parts)
	_tut_panel.reset_size()
	_tut_panel.visible = (step != 3 or _tut_step3_shown)

func _advance_tut_step(next_step: int) -> void:
	if _tut_step >= next_step:
		return
	_tut_step = next_step
	_play_sfx("menu_move", -8.0)
	if _tut_step >= 6:
		_finish_tutorial()
		return
	_render_tut_step(_tut_step)

func _finish_tutorial() -> void:
	_tut_step = 6
	if is_instance_valid(_tut_panel) and _tut_panel.visible:
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(_tut_panel, "modulate:a", 0.0, 0.3)
		tw.finished.connect(func():
			if is_instance_valid(_tut_panel):
				_tut_panel.visible = false
		)

func _update_tutorial_state(_delta: float) -> void:
	if _tut_step >= 6 or not is_instance_valid(_tut_panel):
		return
	if not player or not is_instance_valid(player) or player.get("is_dead"):
		_tut_panel.visible = false
		return
	if player.global_position.y < 700.0:
		_finish_tutorial()
		return

	var mob_alive: bool = is_instance_valid(_tut_mob) and not bool(_tut_mob.get("is_dead"))
	match _tut_step:
		0:
			if absf(player.global_position.x - 96.0) >= 55.0:
				_advance_tut_step(1)
		1:
			if _tut_jump_triggered or not player.is_on_floor():
				_advance_tut_step(2)
		2:
			if not mob_alive:
				_advance_tut_step(4)
			elif _tut_hit_landed:
				_advance_tut_step(3)
		3:
			if not mob_alive or _tut_parry_done:
				_advance_tut_step(4)
		4:
			if _tut_dash_done:
				_advance_tut_step(5)
		5:
			if _tut_overdrive_done:
				_finish_tutorial()
			elif "current_health" in player and "MAX_HEALTH" in player:
				var inj: bool = float(player.current_health) < float(player.MAX_HEALTH)
				if inj != _tut_last_injured:
					_tut_last_injured = inj
					_render_tut_step(5)

	var should_show := _tut_step < 6
	if _tut_step == 2:
		should_show = mob_alive and player.global_position.distance_to(_tut_mob.global_position) <= 160.0
	elif _tut_step == 3:
		should_show = _tut_step3_shown and mob_alive
	_tut_panel.visible = should_show
	if should_show:
		_tut_panel.modulate.a = 1.0
		var desired_pos: Vector2 = player.global_position + Vector2(-_tut_panel.size.x * _tut_panel.scale.x * 0.5, -62.0)
		desired_pos.x = maxf(14.0, desired_pos.x)
		_tut_panel.position = desired_pos

func _update_interact_prompt() -> void:
	if not interact_prompt or not player or not is_instance_valid(player):
		return
	for lr in lore_spots:
		if player.global_position.distance_to(lr["pos"]) < 54.0:
			interact_key_icon.texture = key_tex_e
			interact_key_icon.visible = (key_tex_e != null)
			interact_text_label.text = "EXAMINE LORE"
			interact_prompt.reset_size()
			interact_prompt.position = lr["pos"] + Vector2(-interact_prompt.size.x * interact_prompt.scale.x * 0.5, -56)
			interact_prompt.visible = true
			return
	for tp in teleporter_spots:
		if player.global_position.distance_to(tp["pos"]) < 56.0:
			var tp_ready: bool = teleporter_unlocked or bool(tp.get("always_unlocked", false))
			interact_key_icon.texture = key_tex_f if tp_ready else null
			interact_key_icon.visible = (tp_ready and key_tex_f != null)
			interact_text_label.text = str(tp.get("label", "TELEPORT")) if (tp_ready and tp.has("direct_dest")) else ("TELEPORT" if tp_ready else "WAYSTONE LOCKED")
			interact_prompt.reset_size()
			interact_prompt.position = tp["pos"] + Vector2(-interact_prompt.size.x * interact_prompt.scale.x * 0.5, FLOOR_VISUAL_OFFSET - 63.0 - interact_prompt.size.y * interact_prompt.scale.y)
			interact_prompt.visible = true
			return
	interact_prompt.visible = false

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _parry_slowmo_active and Time.get_ticks_msec() >= _parry_slowmo_until_ms:
		_clear_parry_slowmo()
	if spike_cooldown > 0.0:
		spike_cooldown -= delta

	var t := Time.get_ticks_msec() * 0.002
	if key_area and is_instance_valid(key_area) and not has_key:
		key_area.position.y = 224.0 + sin(t) * 3.5
	if colosseum_key_area and is_instance_valid(colosseum_key_area) and not has_colosseum_key:
		colosseum_key_area.position.y = 902.0 + sin(t * 1.15) * 3.5

	if player and is_instance_valid(player) and not player.get("is_dead"):
		_check_zone_triggers()
		_update_tutorial_state(delta)
		if nabab_hud_bar and player.get("is_berserk") and nabab_hud_bar.has_method("set_berserk_time"):
			nabab_hud_bar.call("set_berserk_time", float(player.get("berserk_timer")), 5.0)

	if is_instance_valid(_motion_blur_rect) and is_instance_valid(_motion_blur_mat) and player and is_instance_valid(player):
		var shake_t: float = float(player.get("camera_shake_timer"))
		var shake_s: float = float(player.get("camera_shake_strength"))
		if shake_t > 0.0 and shake_s >= 5.5:
			var shake_d: float = maxf(float(player.get("camera_shake_duration")), 0.01)
			var ratio := clampf(shake_t / shake_d, 0.0, 1.0)
			var amt := clampf((shake_s / 11.0) * ratio * 0.022, 0.0, 0.026)
			_motion_blur_rect.visible = amt > 0.001
			_motion_blur_mat.set_shader_parameter("blur_amount", amt)
			_motion_blur_mat.set_shader_parameter("blur_dir", Vector2(cos(t * 24.0), sin(t * 19.0) * 0.55))
		else:
			_motion_blur_rect.visible = false

	if boss_vbox and boss_vbox.visible and main_boss and is_instance_valid(main_boss):
		var cur_hp: float = float(main_boss.get("current_health"))
		var max_hp: float = float(main_boss.get("max_health"))
		boss_hp_bar.value = cur_hp
		if not boss_phase2_triggered and cur_hp > 0.0 and cur_hp <= max_hp * 0.5:
			boss_phase2_triggered = true
			main_boss.set("move_speed", 88.0)
			main_boss.set("dash_speed", 275.0)
			_play_sfx("boss_telegraph", -3.0)
			_flash_status("UNDEAD EXECUTIONER: RISE, WRAITHS. END HIM.")

	_update_lighting_shader()

func _update_lighting_shader() -> void:
	if not darkness_rect or not darkness_rect.material:
		return
	var mat := darkness_rect.material as ShaderMaterial
	if not mat:
		return

	var canvas_xf := get_viewport().get_canvas_transform()
	var inv_xf := canvas_xf.affine_inverse()
	var vp_size := get_viewport().get_visible_rect().size
	var top_left := inv_xf * Vector2.ZERO
	var bot_right := inv_xf * vp_size
	var view_world := bot_right - top_left

	mat.set_shader_parameter("cam_top_left", top_left)
	mat.set_shader_parameter("cam_view_size", view_world)

	var positions: Array[Vector4] = []
	var colors: Array[Vector4] = []

	# 1. Primary Player Lantern (warm clear visibility around Nabab)
	if player and is_instance_valid(player):
		var p_center: Vector2 = player.global_position + Vector2(0.0, -18.0)
		positions.append(Vector4(p_center.x, p_center.y, 235.0, 0.96))
		colors.append(Vector4(1.0, 0.90, 0.76, 0.45))

	# 2. Pick top nearest warm firelights, cool stained-glass moonlight & landmark glows within view
	var view_center := top_left + view_world * 0.5
	var cand_lights: Array = []
	var flicker_t := Time.get_ticks_msec() * 0.004

	for wl in warm_lights:
		var lpos: Vector2 = wl["pos"]
		var d2 := lpos.distance_squared_to(view_center)
		if d2 < 420000.0:
			var flick := sin(flicker_t + lpos.x * 0.07) * 4.5
			cand_lights.append({
				"d2": d2,
				"pos": lpos,
				"r2": float(wl["rad"]) + flick,
				"w": float(wl["w"]),
				"col": wl.get("col", Vector4(1.0, 0.72, 0.32, 0.38))
			})

	for cl in cool_lights:
		var cpos: Vector2 = cl["pos"]
		var d2 := cpos.distance_squared_to(view_center)
		if d2 < 480000.0:
			cand_lights.append({
				"d2": d2 * 0.65,
				"pos": cpos,
				"r2": float(cl["rad"]),
				"w": float(cl["w"]),
				"col": Vector4(0.55, 0.76, 1.0, 0.44)
			})

	if key_area and is_instance_valid(key_area) and not has_key:
		cand_lights.append({"d2": key_area.global_position.distance_squared_to(view_center), "pos": key_area.global_position, "r2": 100.0, "w": 0.92, "col": Vector4(1.0, 0.86, 0.35, 0.34)})
	if gate1_body and is_instance_valid(gate1_body) and not gate1_opened:
		cand_lights.append({"d2": gate1_body.global_position.distance_squared_to(view_center), "pos": gate1_body.global_position, "r2": 95.0, "w": 0.74, "col": Vector4(0.35, 0.95, 0.88, 0.28)})
	if gate2_body and is_instance_valid(gate2_body) and not gate2_opened:
		cand_lights.append({"d2": gate2_body.global_position.distance_squared_to(view_center), "pos": gate2_body.global_position, "r2": 95.0, "w": 0.74, "col": Vector4(0.35, 0.95, 0.88, 0.28)})
	if mini_boss and is_instance_valid(mini_boss) and not mini_boss.get("is_dead"):
		cand_lights.append({"d2": mini_boss.global_position.distance_squared_to(view_center), "pos": mini_boss.global_position, "r2": 125.0, "w": 0.78, "col": Vector4(0.48, 0.82, 1.0, 0.32)})
	if main_boss and is_instance_valid(main_boss) and not main_boss.get("is_dead"):
		cand_lights.append({"d2": main_boss.global_position.distance_squared_to(view_center), "pos": main_boss.global_position, "r2": 155.0, "w": 0.88, "col": Vector4(1.0, 0.35, 0.45, 0.36)})
	for tp in teleporter_spots:
		var t_pos: Vector2 = tp["pos"] + Vector2(0.0, -16.0)
		cand_lights.append({"d2": t_pos.distance_squared_to(view_center), "pos": t_pos, "r2": 64.0, "w": 0.45 if teleporter_unlocked else 0.0, "col": Vector4(0.78, 0.34, 0.65, 0.22)})
	for lr in lore_spots:
		var l_pos: Vector2 = lr["pos"] + Vector2(0.0, -24.0)
		cand_lights.append({"d2": l_pos.distance_squared_to(view_center), "pos": l_pos, "r2": 76.0, "w": 0.68, "col": Vector4(1.0, 0.80, 0.36, 0.28)})

	cand_lights.sort_custom(func(a, b): return a["d2"] < b["d2"])
	for item in cand_lights:
		if positions.size() >= 16:
			break
		var p: Vector2 = item["pos"]
		positions.append(Vector4(p.x, p.y, float(item["r2"]), float(item["w"])))
		colors.append(item["col"])

	var count := positions.size()
	while positions.size() < 16:
		positions.append(Vector4.ZERO)
		colors.append(Vector4.ZERO)

	mat.set_shader_parameter("light_count", count)
	mat.set_shader_parameter("light_pos_rad", positions)
	mat.set_shader_parameter("light_colors", colors)

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_E and player and is_instance_valid(player) and not player.get("controls_locked"):
			for lr in lore_spots:
				if player.global_position.distance_to(lr["pos"]) < 52.0:
					get_viewport().set_input_as_handled()
					_run_boss_dialogue(lr["lines"], func(): pass)
					return
		elif event.keycode == KEY_F and player and is_instance_valid(player) and not player.get("controls_locked"):
			for i in range(teleporter_spots.size()):
				var tp: Dictionary = teleporter_spots[i]
				var tp_ready: bool = teleporter_unlocked or bool(tp.get("always_unlocked", false))
				if tp_ready and player.global_position.distance_to(tp["pos"]) < 54.0:
					var dest: Vector2 = tp.get("direct_dest", teleporter_spots[(i + 1) % teleporter_spots.size()]["pos"])
					player.global_position = dest + Vector2(0, FLOOR_VISUAL_OFFSET)
					player.velocity = Vector2.ZERO
					_play_sfx("key_pickup", -4.0)
					_flash_status("TELEPORTED.")
					get_viewport().set_input_as_handled()
					return

func _install_pause_menu() -> void:
	if Engine.is_editor_hint() or get_tree().current_scene != self:
		return
	var pause_menu := preload("res://scripts/ui/pause_menu.gd").new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.configure([bg_music, boss_music], darkness_rect, func(): return not boss_defeated)

func _check_zone_triggers() -> void:
	var px: float = player.global_position.x
	var py: float = player.global_position.y

	if px > 620.0 and py < 740.0 and current_checkpoint.x < 600.0:
		current_checkpoint = Vector2(720, 808)
		_flash_status("CHECKPOINT — CLIMB THE BELFRY.")

	if px >= 1296.0 and px <= 1560.0 and py <= 284.0 and (current_checkpoint.x < 1280.0 or current_checkpoint.y > 300.0):
		current_checkpoint = Vector2(1360.0, 256.0)
		_flash_status("CHECKPOINT — BELFRY SUMMIT.")

	if px < 620.0 and py < 290.0 and current_checkpoint.x > 620.0:
		current_checkpoint = Vector2(544, 280)
		_flash_status("CHECKPOINT — ROYAL VAULT.")

	if not gate1_opened and gate1_body and is_instance_valid(gate1_body):
		if player.global_position.distance_to(gate1_body.global_position) < 92.0:
			if has_key:
				_open_gate(gate1_body, "SANCTUM GATE UNSEALED.")
				gate1_opened = true
				_update_objective("SHATTER THE RUSTED COLOSSUS")
			else:
				_flash_status("LOCKED — CLAIM THE ROYAL KEY.")

	if px > 2320.0 and py < 450.0 and current_checkpoint.x < 2200.0:
		current_checkpoint = Vector2(2384, 424)
		teleporter_unlocked = true
		for teleporter in teleporter_spots:
			var waystone: Sprite2D = teleporter["sprite"]
			waystone.modulate = Color(1.15, 0.95, 1.1)
		_flash_status("WAYSTONE ACTIVATED.")

	_update_interact_prompt()

	if not mini_boss_defeated and px > 2440.0 and py < 450.0 and mini_boss and is_instance_valid(mini_boss):
		_set_camera_zoom(Vector2(3.55, 3.55), 0.7)
		if not mini_boss_intro_done and _is_boss_in_camera_frame(mini_boss):
			if not is_instance_valid(_keep_lock_gate):
				_keep_lock_gate = _slam_lock_gate(Vector2(2428.0, 276.0), 296.0)
			mini_boss_intro_done = true
			mini_boss.set("active", false)
			if player.has_method("trigger_camera_shake"):
				player.call("trigger_camera_shake", 10.5, 0.6)
			_play_sfx("boss_roar_colossus", -1.5)
			_play_sfx("boss_entrance_hit", -2.0)
			_run_boss_dialogue([
				{"speaker": "RUSTED COLOSSUS", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "Iron does not bend."},
				{"speaker": "RUSTED COLOSSUS", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "Your blood ends here."}
			], func():
				if mini_boss and is_instance_valid(mini_boss):
					mini_boss.set("active", true)
			)

	if not gate2_opened and gate2_body and is_instance_valid(gate2_body):
		if player.global_position.distance_to(gate2_body.global_position) < 92.0:
			if has_colosseum_key:
				gate2_opened = true
				_open_gate(gate2_body, "COLOSSEUM GATE UNSEALED.")
				_update_objective("DESCEND TO THE COLOSSEUM")
			elif mini_boss_defeated:
				_flash_status("LOCKED — FIND THE COLOSSEUM KEY BELOW")
			else:
				_flash_status("SEALED — SHATTER THE RUSTED COLOSSUS.")

	if mini_boss_defeated and px >= 2190.0 and px <= 2345.0 and py >= 435.0 and py <= 520.0 and current_checkpoint != Vector2(2240.0, 476.0):
		current_checkpoint = Vector2(2240.0, 476.0)
		_flash_status("CHECKPOINT — ABYSS SHAFT.")

	if not boss_defeated and px > 3140.0 and py > 760.0:
		_set_camera_zoom(Vector2(3.05, 3.05), 0.8)
		if not boss_fight_started and main_boss and is_instance_valid(main_boss) and _is_boss_in_camera_frame(main_boss):
			if not is_instance_valid(_colosseum_lock_gate):
				_colosseum_lock_gate = _slam_lock_gate(Vector2(3120.0, 756.0), 360.0)
			boss_fight_started = true
			if player.has_method("trigger_camera_shake"):
				player.call("trigger_camera_shake", 10.5, 0.6)
			_play_sfx("boss_roar_executioner", -1.5)
			_play_sfx("boss_entrance_hit", -2.0)
			_crossfade_to_boss_music()
			_run_boss_dialogue([
				{"speaker": "UNDEAD EXECUTIONER", "voice": "overlord", "color": Color(0.85, 0.35, 0.45), "text": "Another traitor crawls from the crypt."},
				{"speaker": "UNDEAD EXECUTIONER", "voice": "overlord", "color": Color(0.85, 0.35, 0.45), "text": "Kneel."}
			], func():
				if main_boss and is_instance_valid(main_boss):
					main_boss.set("active", true)
				if boss_vbox and boss_hp_bar and boss_label:
					boss_label.text = "UNDEAD EXECUTIONER"
					boss_hp_bar.max_value = main_boss.get("max_health")
					boss_hp_bar.value = main_boss.get("current_health")
					boss_vbox.visible = true
				_update_objective("FELL THE UNDEAD EXECUTIONER")
				_flash_status("THE EXECUTIONER DRAWS STEEL.")
			)

func _is_boss_in_camera_frame(boss: Node2D) -> bool:
	if not is_instance_valid(boss) or not is_instance_valid(camera):
		return false
	var vp := get_viewport().get_visible_rect().size / camera.zoom
	var center := camera.get_screen_center_position()
	var rect := Rect2(center - vp * 0.5, vp).grow(-32.0)
	return rect.has_point(boss.global_position)

func _set_camera_zoom(target_zoom: Vector2, duration: float = 0.65) -> void:
	if not is_instance_valid(camera) or _target_cam_zoom.is_equal_approx(target_zoom):
		return
	_target_cam_zoom = target_zoom
	if _cam_zoom_tween and _cam_zoom_tween.is_valid():
		_cam_zoom_tween.kill()
	_cam_zoom_tween = create_tween()
	_cam_zoom_tween.set_ignore_time_scale(true)
	_cam_zoom_tween.tween_property(camera, "zoom", target_zoom, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

var _berserk_tween: Tween = null
var _keep_lock_gate: StaticBody2D = null
var _colosseum_lock_gate: StaticBody2D = null

func _slam_lock_gate(world_pos: Vector2, height_px: float) -> StaticBody2D:
	var barrier := StaticBody2D.new()
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	barrier.z_index = 2
	barrier.position = world_pos + Vector2(0.0, -height_px)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28.0, height_px)
	col.shape = rect
	barrier.add_child(col)
	var tex_path := RV_SPRITES + "sp_boss_gate.png"
	if ResourceLoader.exists(tex_path):
		var tex := load(tex_path) as Texture2D
		if tex:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(0, 0, tex.get_width() / 2.0, tex.get_height())
			var sp := Sprite2D.new()
			sp.texture = at
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.scale = Vector2(1.5, height_px / maxf(1.0, float(tex.get_height())))
			sp.modulate = Color(1.1, 0.72, 0.65, 1.0)
			barrier.add_child(sp)
	add_child(barrier)
	var tw := barrier.create_tween()
	tw.tween_property(barrier, "position:y", world_pos.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_play_sfx("gate", -2.0)
	if player and is_instance_valid(player) and player.has_method("trigger_camera_shake"):
		player.call("trigger_camera_shake", 6.0, 0.22)
	return barrier

func _release_lock_gate(gate: StaticBody2D) -> void:
	if not is_instance_valid(gate):
		return
	var col := gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	var tw := gate.create_tween()
	tw.tween_property(gate, "position:y", gate.position.y - 96.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gate, "modulate:a", 0.0, 0.4)
	tw.finished.connect(gate.queue_free)

func _on_player_berserk_changed(active: bool) -> void:
	if active:
		_clear_parry_slowmo()
	if active and _tut_step == 5:
		_tut_overdrive_done = true
	if nabab_hud_bar and nabab_hud_bar.has_method("set_berserk"):
		nabab_hud_bar.call("set_berserk", active)
	if not darkness_rect or not darkness_rect.material:
		return
	var mat := darkness_rect.material as ShaderMaterial
	if not mat:
		return
	if _berserk_tween and _berserk_tween.is_valid():
		_berserk_tween.kill()
	var raw_val: Variant = mat.get_shader_parameter("berserk_tint")
	var cur_val: float = float(raw_val) if raw_val != null else 0.0
	var target_val := 1.0 if active else 0.0
	var dur := 0.2 if active else 0.4
	_berserk_tween = create_tween()
	_berserk_tween.set_ignore_time_scale(true)
	_berserk_tween.tween_method(func(v: float):
		if is_instance_valid(mat):
			mat.set_shader_parameter("berserk_tint", v)
	, cur_val, target_val, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _connect_gameplay() -> void:
	if player and "lore_in_range" in player:
		player.lore_in_range = func() -> bool:
			for spot in lore_spots:
				if player.global_position.distance_to(spot["pos"]) < 52.0:
					return true
			return false
	if player and player.has_method("on_enemy_killed"):
		var killed := Callable(player, "on_enemy_killed").unbind(1)
		for enemy in find_children("*", "Node", true, false):
			if enemy.has_signal("defeated") and not enemy.is_connected("defeated", killed):
				enemy.connect("defeated", killed)
	for enemy in find_children("*", "Node", true, false):
		if enemy.has_signal("windup_started") and not enemy.is_connected("windup_started", _on_any_enemy_windup):
			enemy.connect("windup_started", _on_any_enemy_windup)
	if player and player.has_signal("health_changed"):
		player.health_changed.connect(_on_player_health_changed)
	if player and player.has_signal("berserk_state_changed"):
		player.berserk_state_changed.connect(_on_player_berserk_changed)
	if player and player.has_signal("parry_succeeded"):
		player.parry_succeeded.connect(_on_player_parry_succeeded)
	if player and player.has_signal("player_damaged"):
		player.player_damaged.connect(_clear_parry_slowmo)
	if player and player.has_signal("jumped"):
		player.jumped.connect(func(): _tut_jump_triggered = true)
	if player and player.has_signal("sword_hit_landed"):
		player.sword_hit_landed.connect(func(): _tut_hit_landed = true)
	if player and player.has_signal("dashed"):
		player.dashed.connect(func(): _tut_dash_done = true)
	if player and player.has_signal("player_died"):
		player.player_died.connect(_on_player_died)

	var crypt_skel := get_node_or_null("PLACEHOLDERS/Mob_CryptSkeleton") as Node2D
	if crypt_skel:
		_tut_mob = crypt_skel
		_tut_mob.set("max_health", 80.0)
		_tut_mob.set("current_health", 80.0)
		_tut_mob.position = Vector2(340.0, 913.0)
		_tut_mob.set("origin_pos", Vector2(340.0, 913.0))
		_tut_mob.set("patrol_range", 42.0)

	_spawn_phase45_enemies()

	if key_area:
		key_area.body_entered.connect(_on_key_body_entered)
	if secret_chest:
		secret_chest.body_entered.connect(_on_chest_body_entered)

	for sp_name in ["Placeholder_Spikes_1", "Placeholder_CeilingSpikes", "Placeholder_Spikes_Trench"]:
		var sp := get_node_or_null("PLACEHOLDERS/" + sp_name) as Area2D
		if sp:
			sp.add_to_group("hazards_spikes")
			sp.body_entered.connect(_on_spike_body_entered)

	if mini_boss:
		mini_boss.set("active", false)
		if mini_boss.has_signal("defeated"):
			mini_boss.defeated.connect(_on_mini_boss_defeated)
		if mini_boss.has_method("set_arena_perches"):
			var keep_perches: Array[Vector2] = [Vector2(2536.0, 316.0), Vector2(2904.0, 316.0)]
			mini_boss.call("set_arena_perches", keep_perches, 396.0)
	if main_boss:
		main_boss.set("active", false)
		if main_boss.has_signal("defeated"):
			main_boss.defeated.connect(_on_main_boss_defeated)
		if main_boss.has_method("set_arena_perches"):
			var colo_perches: Array[Vector2] = [Vector2(3248.0, 826.0), Vector2(3696.0, 826.0), Vector2(3472.0, 778.0)]
			main_boss.call("set_arena_perches", colo_perches, 906.0)

func _spawn_phase45_enemies() -> void:
	# 3 Upper Sky Ramparts guards along the Belfry Summit -> Gate 1 route
	_spawn_runtime_enemy("Mob_UpperSkeleton", "gothic_skeleton", "RAMPART SKELETON", Vector2(1648.0, 241.0), 85.0, 40.0, 56.0, 15.0)
	_spawn_runtime_enemy("Mob_SkyPyromancer", "wizard", "SKY PYROMANCER", Vector2(2016.0, 245.0), 95.0, 32.0, 42.0, 16.0)
	_spawn_runtime_enemy("Mob_Gate1Knight", "hooded_knight", "GATE WARDEN", Vector2(2124.0, 246.0), 115.0, 24.0, 62.0, 16.0)
	# 3 Downward Key 2 Gauntlet enemies below East Keep
	_spawn_runtime_enemy("Mob_AbyssGhoul", "burning_ghoul", "ABYSS GHOUL", Vector2(2288.0, 912.0), 100.0, 32.0, 62.0, 16.0)
	_spawn_runtime_enemy("Mob_AbyssHound", "hell_hound", "PIT HOUND", Vector2(1912.0, 915.0), 95.0, 22.0, 74.0, 24.0)
	_spawn_runtime_enemy("Mob_AbyssKnight", "hooded_knight", "KEY KEEPER", Vector2(1672.0, 918.0), 120.0, 14.0, 62.0, 16.0)

func _spawn_runtime_enemy(node_name: String, e_type: String, e_name: String, pos: Vector2, hp: float, patrol: float, speed: float, radius: float) -> void:
	var host := get_node_or_null("PLACEHOLDERS")
	if host == null or host.get_node_or_null(node_name):
		return
	var enemy := Area2D.new()
	enemy.name = node_name
	enemy.set_script(EnemyScript)
	enemy.position = pos
	enemy.collision_layer = 0
	enemy.collision_mask = 4
	enemy.set("enemy_name", e_name)
	enemy.set("enemy_type", e_type)
	enemy.set("max_health", hp)
	enemy.set("patrol_range", patrol)
	enemy.set("move_speed", speed)
	enemy.set("hit_radius", radius)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26.0, 34.0)
	cs.shape = rect
	enemy.add_child(cs)
	host.add_child(enemy)
	if player and player.has_method("on_enemy_killed") and enemy.has_signal("defeated"):
		var killed := Callable(player, "on_enemy_killed").unbind(1)
		enemy.connect("defeated", killed)
	if enemy.has_signal("windup_started"):
		enemy.connect("windup_started", _on_any_enemy_windup)

func _on_key_body_entered(body: Node) -> void:
	if has_key or not body or not body.is_in_group("player"):
		return
	has_key = true
	_play_sfx("key_pickup", -3.0)
	_flash_status("ROYAL KEY CLAIMED.")
	_update_objective("UNLOCK THE SANCTUM GATE")
	if key_area:
		var tw := create_tween()
		tw.tween_property(key_area, "scale", Vector2(1.5, 1.5), 0.18)
		tw.parallel().tween_property(key_area, "modulate:a", 0.0, 0.18)
		tw.finished.connect(key_area.queue_free)

func _on_chest_body_entered(body: Node) -> void:
	if chest_opened or not body or not body.is_in_group("player"):
		return
	chest_opened = true
	_play_sfx("chest_open", -3.0)
	if chest_sprite and chest_sprite.sprite_frames.has_animation("open"):
		chest_sprite.play("open")
	if "current_health" in body and "MAX_HEALTH" in body:
		var new_hp: float = minf(float(body.MAX_HEALTH), float(body.current_health) + 1.0)
		body.current_health = new_hp
		if body.has_signal("health_changed"):
			body.health_changed.emit(new_hp, float(body.MAX_HEALTH))
	if "bonus_attack_damage" in body:
		body.bonus_attack_damage = 6.0
	_flash_status("SCROLL OF BRUTALITY! +1 HEART & +6 SWORD DAMAGE (28 DMG)")

func _on_spike_body_entered(body: Node) -> void:
	if spike_cooldown > 0.0 or not body or not body.is_in_group("player"):
		return
	spike_cooldown = 0.65
	if body.has_method("take_damage"):
		body.take_damage(1.0, body.global_position + Vector2(0, 20))
	if not body.get("is_dead"):
		body.global_position = current_checkpoint
		body.velocity = Vector2.ZERO
		_flash_status("IMPALED BY SPIKES — RETURNED TO LAST CHECKPOINT")

func _on_mini_boss_defeated(_node: Node) -> void:
	mini_boss_defeated = true
	_clear_parry_slowmo()
	_release_lock_gate(_keep_lock_gate)
	_keep_lock_gate = null
	_set_camera_zoom(GAMEPLAY_ZOOM, 0.7)
	_run_boss_dialogue([
		{"speaker": "RUSTED COLOSSUS", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "The furnace... goes cold..."},
		{"speaker": "RUSTED COLOSSUS", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "Beneath this keep lies the second key. The Executioner awaits."}
	], func():
		_smash_keep_hatch()
		_flash_status("HATCH SHATTERED — DESCEND FOR THE COLOSSEUM KEY!")
		_update_objective("DESCEND THE ABYSS SHAFT FOR THE COLOSSEUM KEY")
	)

func _smash_keep_hatch() -> void:
	if keep_hatch_opened:
		return
	keep_hatch_opened = true
	_play_sfx("gate", -2.0)
	if player and is_instance_valid(player) and player.has_method("trigger_camera_shake"):
		player.call("trigger_camera_shake", 7.5, 0.25)
	if keep_floor_hatch and is_instance_valid(keep_floor_hatch):
		var col := keep_floor_hatch.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col:
			col.set_deferred("disabled", true)
		var tw := keep_floor_hatch.create_tween()
		tw.tween_property(keep_floor_hatch, "position:y", keep_floor_hatch.position.y + 18.0, 0.22)
		tw.parallel().tween_property(keep_floor_hatch, "modulate:a", 0.0, 0.22)
		tw.finished.connect(keep_floor_hatch.queue_free)

func _on_colosseum_key_body_entered(body: Node) -> void:
	if has_colosseum_key or not body or not body.is_in_group("player"):
		return
	has_colosseum_key = true
	_play_sfx("key_pickup", -3.0)
	_flash_status("COLOSSEUM KEY ACQUIRED — UNLOCK THE FINAL GATE!")
	_update_objective("UNLOCK THE COLOSSEUM GATE")
	if colosseum_key_area and is_instance_valid(colosseum_key_area):
		var tw := create_tween()
		tw.tween_property(colosseum_key_area, "scale", Vector2(1.5, 1.5), 0.18)
		tw.parallel().tween_property(colosseum_key_area, "modulate:a", 0.0, 0.18)
		tw.finished.connect(colosseum_key_area.queue_free)

func _on_any_enemy_windup(enemy: Node2D) -> void:
	if not is_instance_valid(enemy) or not player or not is_instance_valid(player) or player.get("is_dead"):
		return
	var is_boss: bool = (enemy == mini_boss or enemy == main_boss or str(enemy.get("enemy_type")) in ["mecha_golem", "undead_executioner"])
	var max_dist := 120.0 if is_boss else 110.0
	if enemy == _tut_mob and _tut_step == 3:
		if player.global_position.distance_to(enemy.global_position) <= 140.0:
			_tut_step3_shown = true
			_render_tut_step(3)
			var now := Time.get_ticks_msec()
			if now >= _tut_slowmo_cd_until:
				_tut_slowmo_cd_until = now + 1800
				_trigger_parry_slowmo(false, true)
		return
	if player.global_position.distance_to(enemy.global_position) <= max_dist:
		_trigger_parry_slowmo(is_boss, false)

func on_parryable_projectile_near(caster: Node) -> void:
	if not player or not is_instance_valid(player) or player.get("is_dead"):
		return
	var is_boss: bool = (caster == mini_boss or caster == main_boss or (is_instance_valid(caster) and str(caster.get("enemy_type")) in ["mecha_golem", "undead_executioner"]))
	_trigger_parry_slowmo(is_boss, false)

func _trigger_parry_slowmo(is_boss: bool, force_no_cd: bool = false) -> void:
	if _boss_death_slowmo or _parry_slowmo_active or not player or not is_instance_valid(player) or player.get("is_dead"):
		return
	if player.get("_hitstop_timer") != null:
		return
	if player.has_method("is_parrying") and player.call("is_parrying"):
		return
	var now := Time.get_ticks_msec()
	if not force_no_cd:
		if is_boss and now < _parry_slowmo_cd_boss_until:
			return
		if not is_boss and now < _parry_slowmo_cd_mob_until:
			return
		if is_boss:
			_parry_slowmo_cd_boss_until = now + 2400
		else:
			_parry_slowmo_cd_mob_until = now + 2000
	_parry_slowmo_token += 1
	var tok := _parry_slowmo_token
	_parry_slowmo_active = true
	_parry_slowmo_until_ms = now + 380
	Engine.time_scale = 0.42
	if is_instance_valid(_slowmo_vignette):
		_slowmo_vignette.color.a = 0.18
	get_tree().create_timer(0.38, true, false, true).timeout.connect(func():
		if _parry_slowmo_active and _parry_slowmo_token == tok:
			_clear_parry_slowmo()
	)

func _clear_parry_slowmo() -> void:
	_parry_slowmo_token += 1
	_parry_slowmo_active = false
	if not _boss_death_slowmo and (not is_instance_valid(player) or player.get("_hitstop_timer") == null):
		Engine.time_scale = 1.0
	if is_instance_valid(_slowmo_vignette):
		_slowmo_vignette.color.a = 0.0

func on_boss_death_started() -> void:
	_boss_death_slowmo = true
	_clear_parry_slowmo()

func on_boss_death_finished() -> void:
	_boss_death_slowmo = false
	Engine.time_scale = 1.0

func _on_player_parry_succeeded() -> void:
	_clear_parry_slowmo()
	if _tut_step == 3:
		_tut_parry_done = true
	if not _first_parry_shown:
		_first_parry_shown = true
		_flash_status("SHATTERED! STRIKE FOR CRIT — [T] FOR BLOOD OVERDRIVE")

func _on_main_boss_defeated(_node: Node) -> void:
	boss_defeated = true
	_clear_parry_slowmo()
	_release_lock_gate(_colosseum_lock_gate)
	_colosseum_lock_gate = null
	if boss_vbox:
		boss_vbox.visible = false
	_set_camera_zoom(GAMEPLAY_ZOOM, 0.7)
	_run_boss_dialogue([
		{"speaker": "UNDEAD EXECUTIONER", "voice": "overlord", "color": Color(0.85, 0.35, 0.45), "text": "Impossible... rusted iron... shouldn't break..."},
		{"speaker": "UNDEAD EXECUTIONER", "voice": "overlord", "color": Color(0.85, 0.35, 0.45), "text": "Go, traitor... the Spire will consume you anyway."}
	], func():
		var overlay := CanvasLayer.new()
		overlay.layer = 100
		add_child(overlay)
		var cinematic := preload("res://scenes/ui/intro_cinematic.tscn").instantiate()
		cinematic.set("ending_mode", true)
		cinematic.set("combat_music", boss_music)
		overlay.add_child(cinematic)
		get_tree().paused = true
	)

func _on_player_died() -> void:
	_clear_parry_slowmo()
	_boss_death_slowmo = false
	Engine.time_scale = 1.0
	_set_camera_zoom(GAMEPLAY_ZOOM, 0.55)
	_flash_status("NABAB FELL.")
	_release_lock_gate(_keep_lock_gate)
	_keep_lock_gate = null
	_release_lock_gate(_colosseum_lock_gate)
	_colosseum_lock_gate = null
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree() or not is_instance_valid(player):
		return

	if mini_boss_intro_done and not mini_boss_defeated and is_instance_valid(mini_boss):
		mini_boss.call("reset_encounter")
	if boss_fight_started and not boss_defeated and is_instance_valid(main_boss):
		main_boss.call("reset_encounter")
		if boss_hp_bar:
			boss_hp_bar.value = main_boss.get("current_health")
	player.call("respawn_at", current_checkpoint)

func _open_gate(gate: StaticBody2D, msg: String) -> void:
	_flash_status(msg)
	_play_sfx("gate_open", -3.0)
	gate.z_index = -1
	var col := gate.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(gate, "position:y", gate.position.y - 84.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(gate, "modulate:a", 0.0, 0.55)
	tw.finished.connect(func():
		if is_instance_valid(gate):
			gate.visible = false
	)

func _flash_status(msg: String) -> void:
	if status_banner:
		status_banner.text = msg

func _update_objective(msg: String) -> void:
	if objective_label:
		objective_label.text = msg

func _decorate_gameplay_objects() -> void:
	# Exact pit & lintel widths for repeating spikes (zero wall clipping or floating!)
	var sp1 := get_node_or_null("PLACEHOLDERS/Placeholder_Spikes_1")
	_set_repeating_spike_sprite(sp1, RV_SPRITES + "spike_up.png", 176.0)

	var sp_ceil := get_node_or_null("PLACEHOLDERS/Placeholder_CeilingSpikes")
	_set_repeating_spike_sprite(sp_ceil, RV_SPRITES + "spike_down.png", 80.0)

	var sp_trench := get_node_or_null("PLACEHOLDERS/Placeholder_Spikes_Trench")
	_set_repeating_spike_sprite(sp_trench, RV_SPRITES + "spike_up.png", 208.0)

	if key_area and ResourceLoader.exists(RV_SPRITES + "sp_key.png"):
		if not key_area.get_node_or_null("KeySprite"):
			var ks := AnimatedSprite2D.new()
			ks.name = "KeySprite"
			ks.sprite_frames = _make_strip_frames("spin", RV_SPRITES + "sp_key.png", 18, 12.0, true)
			ks.scale = Vector2(1.5, 1.5)
			ks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ks.play("spin")
			key_area.add_child(ks)

	if secret_chest and ResourceLoader.exists(RV_SPRITES + "sp_chest.png"):
		chest_sprite = secret_chest.get_node_or_null("ChestSprite") as AnimatedSprite2D
		if not chest_sprite:
			chest_sprite = AnimatedSprite2D.new()
			chest_sprite.name = "ChestSprite"
			var sf := SpriteFrames.new()
			sf.remove_animation("default")
			var tex := load(RV_SPRITES + "sp_chest.png") as Texture2D
			var fw := tex.get_width() / 12
			var fh := tex.get_height()
			sf.add_animation("closed")
			sf.set_animation_loop("closed", false)
			var f0 := AtlasTexture.new()
			f0.atlas = tex
			f0.region = Rect2(0, 0, fw, fh)
			sf.add_frame("closed", f0)
			sf.add_animation("open")
			sf.set_animation_loop("open", false)
			sf.set_animation_speed("open", 12.0)
			for i in range(12):
				var fi := AtlasTexture.new()
				fi.atlas = tex
				fi.region = Rect2(i * fw, 0, fw, fh)
				sf.add_frame("open", fi)
			chest_sprite.sprite_frames = sf
			chest_sprite.play("closed")
			chest_sprite.position = Vector2(0, -16)
			chest_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			secret_chest.add_child(chest_sprite)

	if gate1_body and ResourceLoader.exists(RV_SPRITES + "sp_gate.png"):
		_set_gate_sprite(gate1_body, RV_SPRITES + "sp_gate.png", Vector2(1.85, 1.85))

	if gate2_body and ResourceLoader.exists(RV_SPRITES + "sp_boss_gate.png"):
		_set_gate_sprite(gate2_body, RV_SPRITES + "sp_boss_gate.png", Vector2(1.65, 2.12))

	_build_parkour_gauntlet_nodes()

func _build_parkour_gauntlet_nodes() -> void:
	var old_gauntlet := get_node_or_null("ParkourGauntlet")
	if old_gauntlet:
		remove_child(old_gauntlet)
		old_gauntlet.queue_free()

	var gauntlet := Node2D.new()
	gauntlet.name = "ParkourGauntlet"
	gauntlet.z_index = 2
	add_child(gauntlet)

	# Alternating wall spike patches inside Belfry chimney & Abyss shaft + 2 chasm spike beds
	for sp_def in [
		{"name": "BelfryWallSpikeLeft", "pos": Vector2(1414.0, 704.0), "rot": PI * 0.5, "w": 48.0},
		{"name": "BelfryWallSpikeRight", "pos": Vector2(1514.0, 448.0), "rot": -PI * 0.5, "w": 48.0},
		{"name": "ChasmSpikesLeft", "pos": Vector2(904.0, 352.0), "rot": 0.0, "w": 208.0},
		{"name": "ChasmSpikesRight", "pos": Vector2(1168.0, 352.0), "rot": 0.0, "w": 256.0},
		{"name": "AbyssWallSpikeRight", "pos": Vector2(2330.0, 540.0), "rot": -PI * 0.5, "w": 48.0},
		{"name": "AbyssWallSpikeLeft", "pos": Vector2(2214.0, 660.0), "rot": PI * 0.5, "w": 48.0},
	]:
		var area := Area2D.new()
		area.name = sp_def["name"]
		area.position = sp_def["pos"]
		area.rotation = sp_def["rot"]
		area.z_index = 4
		area.collision_layer = 0
		area.collision_mask = 4
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(float(sp_def["w"]) - 4.0, 14.0)
		cs.shape = rect
		cs.position = Vector2(0.0, -1.0)
		area.add_child(cs)
		area.add_to_group("hazards_spikes")
		_set_repeating_spike_sprite(area, RV_SPRITES + "spike_up.png", float(sp_def["w"]))
		if not Engine.is_editor_hint():
			area.body_entered.connect(_on_spike_body_entered)
		gauntlet.add_child(area)

	# Three gothic stonework moving platforms: 2 bridging Royal Vault chasm + 1 over Abyss Pit 2
	gauntlet.add_child(_make_gothic_moving_platform(
		"Placeholder_MovingBlock", Vector2(1232.0, 270.0), Vector2(-148.0, 0.0), 55.0, 0.45, 3
	))
	gauntlet.add_child(_make_gothic_moving_platform(
		"VaultLiftPlatform", Vector2(966.0, 276.0), Vector2(-146.0, -14.0), 56.0, 0.55, 3
	))
	gauntlet.add_child(_make_gothic_moving_platform(
		"AbyssTrenchPlatform", Vector2(2112.0, 904.0), Vector2(-128.0, 0.0), 58.0, 0.4, 3
	))

	# Sealed iron floor hatch blocking the Abyss Shaft on the left side of East Keep until Rusted Colossus falls
	if not keep_hatch_opened:
		keep_floor_hatch = StaticBody2D.new()
		keep_floor_hatch.name = "KeepFloorHatch"
		keep_floor_hatch.position = Vector2(2272.0, 428.0)
		keep_floor_hatch.collision_layer = 1
		keep_floor_hatch.collision_mask = 0
		keep_floor_hatch.z_index = 2
		var hcs := CollisionShape2D.new()
		hcs.name = "CollisionShape2D"
		var hrect := RectangleShape2D.new()
		hrect.size = Vector2(128.0, 12.0)
		hcs.shape = hrect
		keep_floor_hatch.add_child(hcs)
		var frame := ColorRect.new()
		frame.color = Color(0.14, 0.11, 0.13, 1.0)
		frame.position = Vector2(-64.0, -5.0)
		frame.size = Vector2(128.0, 10.0)
		keep_floor_hatch.add_child(frame)
		var rim := ColorRect.new()
		rim.color = Color(0.50, 0.30, 0.18, 1.0)
		rim.position = Vector2(-64.0, -5.0)
		rim.size = Vector2(128.0, 2.0)
		keep_floor_hatch.add_child(rim)
		for bx in range(-56, 60, 16):
			var bar := ColorRect.new()
			bar.color = Color(0.32, 0.24, 0.24, 1.0)
			bar.position = Vector2(float(bx), -3.0)
			bar.size = Vector2(4.0, 8.0)
			keep_floor_hatch.add_child(bar)
		gauntlet.add_child(keep_floor_hatch)

	# Key 2 (Colosseum Key) at the end of the Abyss Gauntlet
	if not has_colosseum_key:
		colosseum_key_area = Area2D.new()
		colosseum_key_area.name = "ColosseumKeyArea"
		colosseum_key_area.position = Vector2(1656.0, 902.0)
		colosseum_key_area.collision_layer = 0
		colosseum_key_area.collision_mask = 4
		colosseum_key_area.z_index = 4
		var kcs := CollisionShape2D.new()
		var krect := RectangleShape2D.new()
		krect.size = Vector2(28.0, 28.0)
		kcs.shape = krect
		colosseum_key_area.add_child(kcs)
		if ResourceLoader.exists(RV_SPRITES + "sp_key.png"):
			var cks := AnimatedSprite2D.new()
			cks.name = "KeySprite"
			cks.sprite_frames = _make_strip_frames("spin", RV_SPRITES + "sp_key.png", 18, 12.0, true)
			cks.scale = Vector2(1.5, 1.5)
			cks.modulate = Color(1.4, 0.42, 0.30, 1.0)
			cks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cks.play("spin")
			colosseum_key_area.add_child(cks)
		if not Engine.is_editor_hint():
			colosseum_key_area.body_entered.connect(_on_colosseum_key_body_entered)
		gauntlet.add_child(colosseum_key_area)

func _make_gothic_moving_platform(plat_name: String, start_pos: Vector2, offset: Vector2, speed: float, pause_sec: float, tile_w: int) -> AnimatableBody2D:
	var body := AnimatableBody2D.new()
	body.name = plat_name
	body.set_script(MovingPlatformScript)
	body.position = start_pos
	body.set("move_offset", offset)
	body.set("move_speed", speed)
	body.set("end_pause", pause_sec)
	body.collision_layer = 1
	body.collision_mask = 0

	var half_w := float(tile_w) * 8.0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(float(tile_w) * 16.0, 8.0)
	cs.shape = rect
	cs.position = Vector2(0.0, 4.0)
	body.add_child(cs)

	if fg_tiles and fg_tiles.tile_set:
		var tl := TileMapLayer.new()
		tl.name = "GothicStoneVisual"
		tl.tile_set = fg_tiles.tile_set
		tl.collision_enabled = false
		tl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tl.position = Vector2(-half_w, -FLOOR_VISUAL_OFFSET)
		for i in range(tile_w):
			var coord := TILE_PLAT_L if i == 0 else (TILE_PLAT_R if i == tile_w - 1 else TILE_PLAT_M)
			tl.set_cell(Vector2i(i, 0), 0, coord)
		body.add_child(tl)
	return body

func _set_repeating_spike_sprite(parent_node: Node, tex_path: String, width_px: float) -> void:
	if not parent_node or not ResourceLoader.exists(tex_path) or parent_node.get_node_or_null("SpikeSprite"):
		return
	var s := Sprite2D.new()
	s.name = "SpikeSprite"
	s.texture = load(tex_path)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, width_px, 16)
	s.z_index = 4
	s.modulate = Color(0.72, 0.68, 0.78, 1.0)
	parent_node.add_child(s)

func _set_gate_sprite(gate_node: Node, tex_path: String, gate_scale: Vector2) -> void:
	if gate_node.get_node_or_null("GateSprite"):
		return
	var tex := load(tex_path) as Texture2D
	if not tex:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, tex.get_width() / 2, tex.get_height())
	var s := Sprite2D.new()
	s.name = "GateSprite"
	s.texture = at
	s.scale = gate_scale
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gate_node.add_child(s)

func _make_strip_frames(anim_name: String, tex_path: String, frames: int, fps: float, looping: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var tex := load(tex_path) as Texture2D
	if not tex:
		return sf
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, looping)
	var fw := tex.get_width() / frames
	var fh := tex.get_height()
	for i in range(frames):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame(anim_name, at)
	return sf

func _build_world_tiles() -> void:
	if not bg_tiles or not fg_tiles:
		return

	# Enforce crisp foreground-vs-background depth hierarchy (+4 px BG offset so dado & balustrades rest flush on flagstones!)
	bg_tiles.z_index = -3
	bg_tiles.position = Vector2(0.0, FLOOR_VISUAL_OFFSET)
	bg_tiles.modulate = Color(0.68, 0.64, 0.80, 1.0)
	fg_tiles.z_index = 0
	fg_tiles.modulate = Color(1.0, 0.96, 1.04, 1.0)

	bg_tiles.clear()
	fg_tiles.clear()

	# === 1. COHESIVE GOTHIC CATHEDRAL INTERIOR (BG_Tiles — clean indigo stone + intentional architecture!) ===
	_fill_bg_solid(0, 0, 240, 68, TILE_BG_INDIGO)

	# Zone 1: Entrance Crypt (x=0..38, y=37..57) — x=5..15 clear for stained glass; x=20..22 clear for wall sconce!
	_style_room_bg(0, 37, 38, 58, [2, 17, 27, 37], [30], [24], [])

	# Zone 2: Twin-Tier Combat Nave (x=38..80, y=37..57) — grand vaulted hall + central dais
	_style_room_bg(39, 37, 80, 58, [40, 50, 62, 74, 80], [45, 76], [53, 70], [42, 78])
	# Upper-tier arches framing the rafters & mid combat lanes (y=50 mid, y=45 upper!)
	for ux in [46, 56, 66, 75]:
		_place_gothic_window(ux, 41)
	_place_balustrade_grounded(46, 50)
	_place_balustrade_grounded(68, 50)

	# Zone 3: Wall-Jump Belfry Shaft (x=86..96, y=18..57) — vertical gothic belltower
	_fill_bg_pilaster(87, 18, 57)
	_fill_bg_pilaster(95, 18, 57)
	for by in [22, 32, 42, 51]:
		_place_gothic_window(90, by)
	_fill_bg_wainscot(86, 96, 58)

	# Zone 4: Royal Key Vault (x=22..38, y=8..16) & Sky Ramparts (x=39..145, y=1..15)
	# Leave x=33..36 open for Vault wall sconce (zero overlap!)
	_style_room_bg(22, 8, 38, 17, [22, 30, 38], [25], [22], [])
	# Open Sky Ramparts parapet gallery (leave Watchtower center x=114..117 clear for wall sconce!)
	for rx in [44, 58, 72, 102, 126]:
		_place_gothic_window(rx, 8)
	_fill_bg_wainscot(110, 122, 15)
	_fill_bg_wainscot(133, 145, 16)
	_place_balustrade_grounded(113, 15)
	_place_balustrade_grounded(138, 16)

	# Zone 5: Lower Sunken Spike Gauntlet & East Ascent (x=103..145, y=42..57)
	# Wainscot ONLY over solid ground (mid island 117..121 & east base 135..145 — never floating over spike pits!)
	_fill_bg_pilaster(104, 42, 57)
	_fill_bg_pilaster(118, 42, 57)
	_fill_bg_pilaster(136, 42, 57)
	_fill_bg_pilaster(144, 26, 57)
	_fill_bg_pilaster(135, 26, 42)
	_fill_bg_wainscot(117, 121, 58)
	_fill_bg_wainscot(135, 145, 58)
	_place_candle_niche(119, 52)
	for ay in [30, 38, 46]:
		_place_cross_niche(139, ay)

	# Zone 6: East Keep — Rusted Colossus Sanctum (x=146..189, y=8..25) — symmetrical altar chamber!
	# Leave x=160..178 open around central altar & flanking sconces (zero overlap!)
	_style_room_bg(146, 8, 189, 26, [148, 158, 182, 188], [150, 184], [], [])
	_place_balustrade_grounded(156, 21)
	_place_balustrade_grounded(179, 21)

	# Zone 7: Grand Cathedral Colosseum — Undead Executioner (x=194..239, y=36..57)
	# Leave center x=212..222 clear for the monumental stained-glass cathedral window!
	_style_room_bg(194, 36, 239, 58, [196, 204, 230, 238], [199, 233], [208, 224], [])
	_place_balustrade_grounded(200, 53)
	_place_balustrade_grounded(229, 53)

	# === 2. FOREGROUND SOLID ARCHITECTURE (FG_Tiles, 16x16 GothicVania Church) ===
	# Thick enclosed perimeter
	_fill_solid_box(-6, -4, -1, 70)
	_fill_solid_box(-6, -4, 246, 0)
	_fill_solid_box(240, 0, 246, 70)
	_fill_solid_box(0, 66, 240, 70)

	# ZONE 1: Sunken Entrance Crypt (x=0..38, enclosed ceiling y=20..36 so upper vault is NEVER visible!)
	_fill_solid_box(0, 20, 49, 36)   # Stone ceiling separating Lower Crypt/Nave from Vault & Vault Guard Ledge
	_fill_solid_box(50, 22, 80, 36)  # Sunken base 1 tile below Belfry chasm spikes (y=20..21 open air!)
	_fill_solid_box(0, 58, 38, 65)
	_place_platform(24, 55, 6)
	_place_platform(32, 52, 6)

	# ZONE 2: Twin-Tier Combat Nave (x=38..80 — smooth 4-5 tile single-jump cadence!)
	_fill_solid_box(38, 58, 80, 65)
	_fill_solid_box(56, 54, 68, 57)   # Raised central stone dais (+4 tiles from floor)
	_place_platform(41, 50, 14)        # Mid-left combat lane (+4 from dais, +2 from Crypt y=52!)
	_place_platform(64, 50, 15)        # Mid-right combat lane (+4 from dais)
	_place_platform(46, 45, 16)        # Upper-left rafters (+5 from mid lane)
	_place_platform(68, 45, 12)        # Upper-right rafters (+5 from mid lane)

	# ZONE 3: Twin-Wall Belfry Chimney (x=81..100 — 112px shaft requiring wall-hang & wall-jumps, right ground sealed!)
	_fill_solid_box(81, 18, 87, 48)   # Thick left chimney wall (inner face x=1408, open bottom y=49..57)
	_fill_solid_box(95, 18, 100, 57)  # Sealed ground-floor bypass between Belfry & Key 2 Alcove!
	_fill_solid_box(81, 58, 100, 65)  # Shaft floor
	_place_platform(88, 53, 3)        # Low launch step onto chimney walls
	_place_platform(89, 36, 4)        # Mid-chimney breather ledge
	_fill_solid_box(81, 16, 87, 17)   # Belfry summit west landing (y=16 -> 264 px surface)
	_place_platform(88, 16, 7)        # One-way summit hatch across shaft top (climb up cleanly)
	_fill_solid_box(95, 16, 98, 17)   # Belfry summit east connector to Sky Bridges

	# ZONE 4: Upper Sky Ramparts, Chasm Parkour & Royal Key Vault (x=20..146)
	_fill_solid_box(0, 1, 19, 19)     # Thick far-left enclosing wall
	_fill_solid_box(63, 14, 64, 24)   # Narrow mid-chasm wall-hang stone pillar (x=1008..1040)
	_fill_solid_box(41, 16, 49, 19)   # Vault Guard Ledge (y=16 -> 264 px surface, Mob_RampartHound)
	# Royal Key Vault (x=20..40)
	_fill_solid_box(20, 1, 38, 7)     # Thick vault roof (bottom y=8 -> 128 px)
	_fill_solid_box(20, 8, 21, 16)    # Vault left wall
	_fill_solid_box(20, 17, 40, 19)   # Vault floor (top y=17 -> 280 px surface)
	# East Sky Bridges & Gate 1 Archway
	_place_bridge(99, 16, 10)
	_fill_solid_box(110, 15, 122, 19) # Watchtower (top y=15 -> 248 px surface)
	_place_bridge(123, 16, 10)
	_fill_solid_box(134, 1, 138, 8)   # Gate 1 ceiling lintel (bottom y=9 -> 144 px)
	_fill_solid_box(133, 16, 145, 20) # Gate 1 floor & Keep entry (roomy 5-tile climb headroom below!)
	_fill_solid_box(103, 22, 133, 41) # Thick stone ceiling separating Upper Bridges from Spike Gauntlet below!

	# ZONE 5: Lower Sunken Spike Gauntlet & Abyss Shaft (x=101..145)
	_fill_solid_box(101, 58, 105, 65) # West Key 2 Alcove floor (1616..1696 px)
	_fill_solid_box(106, 62, 116, 65) # Spike Pit 1 floor (11 tiles = 176 px, x=1696..1872, center 1784)
	_fill_solid_box(117, 58, 121, 65) # Safe mid island (x=1872..1952, center 1912)
	_fill_solid_box(122, 62, 134, 65) # Spike Pit 2 floor (13 tiles = 208 px, x=1952..2160, center 2056)
	_fill_solid_box(135, 58, 146, 65) # East Abyss descent landing base
	_place_platform(107, 55, 4)
	_place_platform(112, 53, 4)
	# Abyss Descent Shaft (x=138..145, 128px wide, sealed at East Keep top until KeepFloorHatch shatters!)
	_fill_solid_box(134, 21, 137, 50)
	_place_platform(138, 30, 4)
	_place_platform(142, 37, 4)
	_place_platform(138, 44, 4)
	_place_platform(142, 51, 4)

	# ZONE 6: East Keep — Mini-Boss Sanctum (x=146..190, floor y=26 -> 424 px surface, ceil y=8 -> 128 px)
	_fill_solid_box(146, 26, 190, 65) # Sanctum solid floor
	_fill_solid_box(146, 1, 190, 7)   # Sanctum vaulted roof
	_place_platform(156, 21, 5)       # Left sanctum perch (80 px above floor, center x=2536, surface y=344)
	_place_platform(179, 21, 5)       # Right sanctum perch (80 px above floor, center x=2904, surface y=344)
	_fill_solid_box(186, 8, 193, 17)  # Thick Gate 2 archway lintel (bottom y=18 -> 288 px)

	# ZONE 7: Grand Cathedral Colosseum (x=190..240, floor y=58 -> 936 px surface, vaulted ceiling y=36 -> 576 px)
	_fill_solid_box(188, 32, 193, 65) # Thick left colosseum wall separating Keep from Arena
	_place_platform(190, 30, 4)
	_place_platform(194, 35, 4)
	_place_platform(190, 40, 4)
	_place_platform(194, 45, 4)
	_place_platform(190, 50, 4)
	_place_platform(194, 54, 4)
	_fill_solid_box(194, 58, 240, 65) # Colosseum floor (top y=58 -> 936 px surface)
	_fill_solid_box(194, 1, 197, 25)  # Descent shaft upper ceiling
	_fill_solid_box(198, 1, 240, 35)  # Monumental vaulted Colosseum ceiling (bottom y=36 -> 576 px)
	_place_platform(200, 53, 6)       # Left dodge balcony (80 px above floor, center x=3248, surface y=856)
	_place_platform(228, 53, 6)       # Right dodge balcony (80 px above floor, center x=3696, surface y=856)
	_place_platform(213, 50, 8)       # Center-high perch (128 px above floor, center x=3472, surface y=808)

func _build_castle_props() -> void:
	if not props_node:
		return
	props_node.z_index = -2
	for c in props_node.get_children():
		c.queue_free()
	cool_lights.clear()

	var tex_bg: Texture2D = load(GP_SPRITES + "church_bg_clean.png") if ResourceLoader.exists(GP_SPRITES + "church_bg_clean.png") else null
	var tex_cols: Texture2D = load(GP_SPRITES + "church_columns.png") if ResourceLoader.exists(GP_SPRITES + "church_columns.png") else null

	# Every cathedral prop is strictly grounded flush on its floor using its exact measured bbox!
	if tex_bg:
		# Z1 Crypt: Monumental moonlit stained-glass cathedral window flush on floor 928 px
		_add_prop_grounded(tex_bg, RECT_WINDOW, 160.0, 928.0)
		cool_lights.append({"pos": Vector2(160.0, 928.0 - 96.0), "rad": 190.0, "w": 0.90})

		# Z2 Nave: Gargoyle Tombstone Shrine centered & strictly flush on central stone dais (y=864 px)
		_add_prop_grounded(tex_bg, RECT_TOMBSTONE, 1000.0, 864.0)

		# Z6 East Keep Sanctum: Golden Cathedral Altar centered & strictly flush on sanctum floor (y=416 px)
		_add_prop_grounded(tex_bg, RECT_ALTAR, 2720.0, 416.0)

		# Z7 Grand Colosseum: Monumental centerpiece moonlit stained-glass window flush on arena floor (y=928 px)
		_add_prop_grounded(tex_bg, RECT_WINDOW, 3472.0, 928.0)
		cool_lights.append({"pos": Vector2(3472.0, 928.0 - 96.0), "rad": 220.0, "w": 0.95})

	# Full-height 3-part Vaulted Skull Columns physically spanning from stone ceiling down to visible flagstone surface!
	if tex_cols:
		# Z2 Nave Colonnade (ceiling 592 px -> floor 928+4 px)
		for cx in [704.0, 864.0, 1136.0, 1264.0]:
			_add_vaulted_column(tex_cols, cx, 592.0, 928.0 + FLOOR_VISUAL_OFFSET)
		# Z6 East Keep Sanctum Twin Columns (framed cleanly outside perches & balustrades!)
		for cx in [2456.0, 2944.0]:
			_add_vaulted_column(tex_cols, cx, 128.0, 416.0 + FLOOR_VISUAL_OFFSET)
		# Z7 Grand Colosseum Monumental Twin Columns (framed cleanly between center window & side balconies!)
		for cx in [3312.0, 3632.0]:
			_add_vaulted_column(tex_cols, cx, 576.0, 928.0 + FLOOR_VISUAL_OFFSET)

	# Rusted Colossus Lair Dressing (East Keep Sanctum x=2460..2940): interlocking rusted iron chains & rising orange furnace embers
	for ch_def in [
		Vector2(2504.0, 118.0),
		Vector2(2648.0, 146.0),
		Vector2(2720.0, 102.0),
		Vector2(2792.0, 146.0),
		Vector2(2904.0, 118.0),
	]:
		var chain := RustedIronChain.new()
		chain.position = Vector2(ch_def.x, 128.0)
		chain.length_px = ch_def.y
		props_node.add_child(chain)

	var embers := CPUParticles2D.new()
	embers.name = "KeepFurnaceEmbers"
	embers.position = Vector2(2700.0, 412.0)
	embers.z_index = 1
	embers.amount = 42
	embers.lifetime = 3.2
	embers.preprocess = 1.8
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(230.0, 22.0)
	embers.direction = Vector2(0.08, -1.0)
	embers.spread = 28.0
	embers.gravity = Vector2(0.0, -16.0)
	embers.initial_velocity_min = 14.0
	embers.initial_velocity_max = 36.0
	embers.scale_amount_min = 1.2
	embers.scale_amount_max = 2.6
	var ember_grad := Gradient.new()
	ember_grad.set_color(0, Color(1.0, 0.62, 0.18, 0.0))
	ember_grad.add_point(0.2, Color(1.0, 0.48, 0.14, 0.85))
	ember_grad.add_point(0.75, Color(0.85, 0.28, 0.08, 0.55))
	ember_grad.set_color(ember_grad.get_point_count() - 1, Color(0.45, 0.12, 0.04, 0.0))
	embers.color_ramp = ember_grad
	props_node.add_child(embers)

func _build_animated_lights() -> void:
	if not lights_node:
		return
	lights_node.z_index = -1
	for c in lights_node.get_children():
		c.queue_free()
	warm_lights.clear()

	var tex_bg: Texture2D = load(GP_SPRITES + "church_bg_clean.png") if ResourceLoader.exists(GP_SPRITES + "church_bg_clean.png") else null
	var chandelier_frames: SpriteFrames = _make_strip_frames("burn", CD_SPRITES + "anim_light3.png", 5, 7.0, true) if ResourceLoader.exists(CD_SPRITES + "anim_light3.png") else null
	var brazier_frames: SpriteFrames = _make_strip_frames("burn", CD_SPRITES + "anim_light2.png", 4, 8.0, true) if ResourceLoader.exists(CD_SPRITES + "anim_light2.png") else null
	var lantern_frames: SpriteFrames = _make_strip_frames("burn", CD_SPRITES + "anim_light1.png", 6, 7.0, true) if ResourceLoader.exists(CD_SPRITES + "anim_light1.png") else null

	# 1. Grand Hanging Chandeliers (anchored flush to ceiling underside!)
	if chandelier_frames:
		for ch in [
			Vector2(448.0, 592.0),   # Z1 Crypt
			Vector2(784.0, 592.0),   # Z2 Nave left
			Vector2(1200.0, 592.0),  # Z2 Nave right
			Vector2(2600.0, 128.0),  # Z6 East Keep left
			Vector2(2840.0, 128.0),  # Z6 East Keep right
			Vector2(3360.0, 576.0),  # Z7 Colosseum left
			Vector2(3584.0, 576.0),  # Z7 Colosseum right
		]:
			var sp := AnimatedSprite2D.new()
			sp.sprite_frames = chandelier_frames
			sp.play("burn")
			sp.position = Vector2(ch.x, ch.y + 32.0)
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lights_node.add_child(sp)
			warm_lights.append({"pos": Vector2(ch.x, ch.y + 44.0), "rad": 165.0, "w": 0.90})

	# 2. Burning Iron Floor Braziers (resting strictly flush on visible flagstone surface y + 4!)
	if brazier_frames:
		for br in [
			Vector2(64.0, 928.0), Vector2(248.0, 928.0),       # Z1 Crypt flanking window
			Vector2(932.0, 864.0), Vector2(1068.0, 864.0),     # Z2 Nave flanking Gargoyle Dais
			Vector2(1472.0, 928.0), Vector2(1376.0, 256.0),    # Z3 Belfry base & west summit
			Vector2(372.0, 272.0),                             # Z4 Royal Vault beneath Key (clear of left wall!)
			Vector2(736.0, 256.0),                             # Z4 Vault Guard Ledge (clear of moving platforms!)
			Vector2(1792.0, 240.0), Vector2(1936.0, 240.0), Vector2(2144.0, 256.0), # Watchtower & Gate 1
			Vector2(1912.0, 928.0), Vector2(2200.0, 928.0),    # Z5 Gauntlet mid-island & east base
			Vector2(2424.0, 416.0), Vector2(2968.0, 416.0),    # Z6 East Keep entry & Gate 2
			Vector2(3192.0, 928.0), Vector2(3368.0, 928.0), Vector2(3576.0, 928.0), Vector2(3768.0, 928.0), # Z7 Colosseum
		]:
			var sp := AnimatedSprite2D.new()
			sp.sprite_frames = brazier_frames
			sp.play("burn")
			sp.position = Vector2(br.x, br.y + FLOOR_VISUAL_OFFSET - 8.0)
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lights_node.add_child(sp)
			warm_lights.append({"pos": Vector2(br.x, br.y - 12.0), "rad": 140.0, "w": 0.88})

	# 3. Hanging Chain Lanterns (bolted cleanly beneath shaft ledges & vault ceiling!)
	if lantern_frames:
		for ln in [
			Vector2(424.0, 128.0),   # Z4 Royal Vault ceiling
			Vector2(1456.0, 576.0),  # Z3 Belfry mid breather ledge underside
			Vector2(1464.0, 264.0),  # Z3 Belfry summit hatch underside
			Vector2(3072.0, 496.0),  # Z7 Descent shaft upper (y=30 -> bottom 496)
			Vector2(3136.0, 736.0),  # Z7 Descent shaft lower (y=45 -> bottom 736)
		]:
			var sp := AnimatedSprite2D.new()
			sp.sprite_frames = lantern_frames
			sp.play("burn")
			sp.position = Vector2(ln.x, ln.y + 16.0)
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lights_node.add_child(sp)
			warm_lights.append({"pos": Vector2(ln.x, ln.y + 22.0), "rad": 122.0, "w": 0.82})

	# 4. Gothic Brick-Mounted Warm Wall Sconces (strictly in open bays — ZERO overlap with arches/niches/columns!)
	if tex_bg:
		var at_sconce := AtlasTexture.new()
		at_sconce.atlas = tex_bg
		at_sconce.region = RECT_SCONCE
		for sc in [
			Vector2(336.0, 852.0), Vector2(552.0, 852.0),     # Z1 Crypt open bays
			Vector2(784.0, 856.0), Vector2(1200.0, 856.0), Vector2(1000.0, 704.0), # Z2 Nave open bays
			Vector2(548.0, 208.0), Vector2(1848.0, 168.0),    # Z4 Vault & Watchtower open bays
			Vector2(1784.0, 832.0), Vector2(2056.0, 832.0),   # Z5 Spike pits back wall
			Vector2(2248.0, 760.0), Vector2(2200.0, 600.0), Vector2(2248.0, 456.0), # Z5 East climb
			Vector2(2596.0, 344.0), Vector2(2844.0, 344.0),   # Z6 East Keep flanking golden altar
			Vector2(3184.0, 836.0), Vector2(3768.0, 836.0),   # Z7 Colosseum outer bays
		]:
			var sp := Sprite2D.new()
			sp.texture = at_sconce
			sp.position = sc
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lights_node.add_child(sp)
			warm_lights.append({"pos": sc + Vector2(0.0, -8.0), "rad": 120.0, "w": 0.80})

	# 5. Subtle warm lantern glow from the twin lanterns sculpted onto our Vaulted Skull Columns
	for col_lamp in [
		Vector2(704.0, 704.0), Vector2(864.0, 704.0), Vector2(1136.0, 704.0), Vector2(1264.0, 704.0),
		Vector2(2456.0, 240.0), Vector2(2944.0, 240.0),
		Vector2(3312.0, 688.0), Vector2(3632.0, 688.0),
	]:
		warm_lights.append({"pos": col_lamp, "rad": 92.0, "w": 0.62})

	# 6. Rusted Colossus Lair: 3 warm amber/rust furnace point lights (x=2460..2940, y=200..450)
	var furnace_grad := Gradient.new()
	furnace_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	furnace_grad.colors = PackedColorArray([
		Color(1.0, 0.45, 0.14, 0.22),
		Color(0.95, 0.34, 0.10, 0.09),
		Color(0.65, 0.18, 0.04, 0.0)
	])
	var furnace_tex := GradientTexture2D.new()
	furnace_tex.gradient = furnace_grad
	furnace_tex.width = 160
	furnace_tex.height = 160
	furnace_tex.fill = GradientTexture2D.FILL_RADIAL
	furnace_tex.fill_from = Vector2(0.5, 0.5)
	furnace_tex.fill_to = Vector2(1.0, 0.5)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for fpos in [Vector2(2536.0, 360.0), Vector2(2720.0, 320.0), Vector2(2904.0, 360.0)]:
		warm_lights.append({"pos": fpos, "rad": 185.0, "w": 0.96, "col": Vector4(1.0, 0.45, 0.14, 0.44)})
		var glow := Sprite2D.new()
		glow.texture = furnace_tex
		glow.material = add_mat
		glow.position = fpos
		lights_node.add_child(glow)

func _add_prop_grounded(tex: Texture2D, rect: Rect2, center_x: float, floor_y: float, prop_scale: Vector2 = Vector2.ONE, flip_x: bool = false) -> void:
	if not tex:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = rect
	var sp := Sprite2D.new()
	sp.texture = at
	sp.position = Vector2(center_x, floor_y + FLOOR_VISUAL_OFFSET - rect.size.y * 0.5 * prop_scale.y)
	sp.scale = prop_scale
	sp.flip_h = flip_x
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	props_node.add_child(sp)

func _add_vaulted_column(tex: Texture2D, center_x: float, ceil_y: float, floor_y: float) -> void:
	if not tex:
		return
	# 1. Vaulted gothic arch capital + skull frieze + twin lanterns anchored flush to ceiling
	var cap_at := AtlasTexture.new()
	cap_at.atlas = tex
	cap_at.region = RECT_COL_CAPITAL
	var cap := Sprite2D.new()
	cap.texture = cap_at
	cap.centered = false
	cap.position = Vector2(center_x - RECT_COL_CAPITAL.size.x * 0.5, ceil_y)
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	props_node.add_child(cap)

	# 2. Seamless vertical straight stone shaft segments filling exact gap to pedestal
	var cur_y := ceil_y + RECT_COL_CAPITAL.size.y
	var target_y := floor_y - RECT_COL_BASE.size.y
	while cur_y < target_y:
		var seg_h := minf(RECT_COL_SHAFT.size.y, target_y - cur_y)
		var sh_at := AtlasTexture.new()
		sh_at.atlas = tex
		sh_at.region = Rect2(RECT_COL_SHAFT.position.x, RECT_COL_SHAFT.position.y, RECT_COL_SHAFT.size.x, seg_h)
		var sh := Sprite2D.new()
		sh.texture = sh_at
		sh.centered = false
		sh.position = Vector2(center_x - RECT_COL_SHAFT.size.x * 0.5, cur_y)
		sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		props_node.add_child(sh)
		cur_y += seg_h

	# 3. Flared stone pedestal base anchored strictly flush on floor
	var base_at := AtlasTexture.new()
	base_at.atlas = tex
	base_at.region = RECT_COL_BASE
	var base_sp := Sprite2D.new()
	base_sp.texture = base_at
	base_sp.centered = false
	base_sp.position = Vector2(center_x - RECT_COL_BASE.size.x * 0.5, floor_y - RECT_COL_BASE.size.y)
	base_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	props_node.add_child(base_sp)

func _fill_solid_box(x0: int, y0: int, x1: int, y1: int) -> void:
	var h := y1 - y0 + 1
	for y in range(y0, y1 + 1):
		var dy := y - y0
		for x in range(x0, x1 + 1):
			var tile := TILE_FILL
			var alt := ((x >> 1) & 1) == 1
			if dy == 0:
				if x == x0:
					tile = TILE_TOP_L
				elif x == x1:
					tile = TILE_TOP_R
				else:
					tile = TILE_TOP_M_B if alt else TILE_TOP_M_A
			elif x == x0:
				if dy == 1:
					tile = TILE_WALL_L_TOP
				else:
					tile = TILE_WALL_L_A if ((y & 1) == 0) else TILE_WALL_L_B
			elif x == x1:
				if dy == 1:
					tile = TILE_WALL_R_TOP
				else:
					tile = TILE_WALL_R_A if ((y & 1) == 0) else TILE_WALL_R_B
			elif dy == 1:
				tile = TILE_LIP_M_B if alt else TILE_LIP_M_A
			elif dy == 2:
				tile = TILE_SHAD_M_B if alt else TILE_SHAD_M_A
			elif y == y1 and h >= 4:
				var pat := posmod(x, 4)
				if pat == 0:
					tile = TILE_SOFFIT_A
				elif pat == 1:
					tile = TILE_SOFFIT_B
				elif pat == 2:
					tile = TILE_SOFFIT_C
				else:
					tile = TILE_SOFFIT_D
			fg_tiles.set_cell(Vector2i(x, y), 0, tile)

func _place_platform(x0: int, y: int, width: int) -> void:
	for i in range(width):
		var tile := TILE_PLAT_M
		if i == 0:
			tile = TILE_PLAT_L
		elif i == width - 1:
			tile = TILE_PLAT_R
		fg_tiles.set_cell(Vector2i(x0 + i, y), 0, tile)

func _place_bridge(x0: int, y: int, width: int) -> void:
	for i in range(width):
		var tile := TILE_PLAT_M
		if i == 0:
			tile = TILE_PLAT_L
		elif i == width - 1:
			tile = TILE_PLAT_R
		fg_tiles.set_cell(Vector2i(x0 + i, y), 0, tile)

func _fill_bg_solid(x0: int, y0: int, x1: int, y1: int, base_tile: Vector2i) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			bg_tiles.set_cell(Vector2i(x, y), 0, base_tile)

func _fill_bg_wainscot(x0: int, x1: int, floor_y: int) -> void:
	# 2-row gothic stone dado running flush along the base of cathedral walls
	var y_top := floor_y - 2
	var y_bot := floor_y - 1
	for x in range(x0, x1 + 1):
		if x == x0:
			bg_tiles.set_cell(Vector2i(x, y_top), 0, Vector2i(1, 2))
			bg_tiles.set_cell(Vector2i(x, y_bot), 0, Vector2i(1, 3))
		elif x == x1:
			bg_tiles.set_cell(Vector2i(x, y_top), 0, Vector2i(6, 2))
			bg_tiles.set_cell(Vector2i(x, y_bot), 0, Vector2i(6, 3))
		else:
			var col := 3 if ((x - x0) & 1) == 1 else 4
			bg_tiles.set_cell(Vector2i(x, y_top), 0, Vector2i(col, 2))
			bg_tiles.set_cell(Vector2i(x, y_bot), 0, Vector2i(col, 3))

func _fill_bg_pilaster(x: int, y0: int, y1: int) -> void:
	# Continuous floor-to-ceiling dark gothic stone pilaster (zero floating breaks!)
	for y in range(y0, y1 + 1):
		var row := 1 + posmod(y - y0, 3)
		bg_tiles.set_cell(Vector2i(x, y), 0, Vector2i(10, row))

func _style_room_bg(x0: int, ceil_y: int, x1: int, floor_y: int, pilaster_cols: Array, arch_cols: Array, candle_cols: Array, cross_cols: Array) -> void:
	_fill_bg_wainscot(x0, x1, floor_y)
	for px in pilaster_cols:
		_fill_bg_pilaster(px, ceil_y, floor_y - 1)
	for ax in arch_cols:
		_place_gothic_window(ax, floor_y - 6)
	for cx in candle_cols:
		_place_candle_niche(cx, floor_y - 6)
	for rx in cross_cols:
		_place_cross_niche(rx, floor_y - 5)

func _place_gothic_window(x0: int, y0: int) -> void:
	for r in range(4):
		for c in range(2):
			bg_tiles.set_cell(Vector2i(x0 + c, y0 + r), 0, Vector2i(18 + c, 1 + r))

func _place_candle_niche(x0: int, y0: int) -> void:
	for r in range(4):
		for c in range(2):
			bg_tiles.set_cell(Vector2i(x0 + c, y0 + r), 0, Vector2i(12 + c, 1 + r))

func _place_cross_niche(x0: int, y0: int) -> void:
	for r in range(3):
		for c in range(2):
			bg_tiles.set_cell(Vector2i(x0 + c, y0 + r), 0, Vector2i(15 + c, 2 + r))

func _place_balustrade_grounded(x0: int, floor_y: int) -> void:
	# 5x3 stone balustrade with lit candle — bottom plinth rests strictly flush on floor_y!
	var y0 := floor_y - 3
	for r in range(3):
		for c in range(5):
			bg_tiles.set_cell(Vector2i(x0 + c, y0 + r), 0, Vector2i(12 + c, 6 + r))

func _setup_hud_hearts() -> void:
	var hud_root := get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE") as Control
	if hud_root:
		nabab_hud_bar = NababHudBarScript.attach_to_hud(hud_root, Vector2(22.0, 16.0), Vector2(8.5, 8.0))
		if nabab_hud_bar and player and player.has_signal("rokto_changed"):
			if not player.rokto_changed.is_connected(nabab_hud_bar.set_rokto):
				player.rokto_changed.connect(nabab_hud_bar.set_rokto)
			nabab_hud_bar.set_rokto(player.rokto, player.MAX_ROKTO)
		if nabab_hud_bar and player and "current_health" in player and "MAX_HEALTH" in player:
			nabab_hud_bar.set_health(player.current_health, player.MAX_HEALTH)

func _on_player_health_changed(new_hp: float, max_hp: float) -> void:
	if nabab_hud_bar:
		nabab_hud_bar.set_health(new_hp, max_hp)

class RustedIronChain extends Node2D:
	var length_px: float = 120.0

	func _draw() -> void:
		var dark_iron := Color(0.18, 0.14, 0.14, 0.96)
		var rust_edge := Color(0.56, 0.31, 0.19, 0.95)
		var rivet_hi := Color(0.74, 0.48, 0.30, 0.90)
		var y := 0.0
		var idx := 0
		# Ceiling anchor bracket
		draw_rect(Rect2(-4.0, 0.0, 8.0, 4.0), dark_iron)
		draw_rect(Rect2(-3.0, 1.0, 6.0, 2.0), rust_edge)
		y = 4.0
		while y < length_px:
			var lh := 7.0
			if idx % 2 == 0:
				# Hollow front-facing iron oval link
				draw_rect(Rect2(-2.5, y, 1.5, lh), dark_iron)
				draw_rect(Rect2(1.0, y, 1.5, lh), dark_iron)
				draw_rect(Rect2(-2.5, y, 1.0, lh), rust_edge)
				draw_rect(Rect2(-1.5, y, 3.0, 1.5), rivet_hi)
				draw_rect(Rect2(-1.5, y + lh - 1.5, 3.0, 1.5), dark_iron)
			else:
				# Edge-on interlocking link
				draw_rect(Rect2(-1.0, y - 1.5, 2.0, lh + 1.0), dark_iron)
				draw_rect(Rect2(-1.0, y, 1.0, lh - 1.0), rust_edge)
			y += 5.5
			idx += 1
