extends Control

signal play_game

@export var standalone_menu: bool = false
@export_file("*.tscn") var launch_target_scene: String = "res://scenes/levels/level3.tscn"

@onready var backdrop = get_node_or_null("Backdrop")
@onready var menu_music: AudioStreamPlayer = get_node_or_null("MainMenuMusic")

const LOADING_DURATION: float = 1.8

var current_view: String = "main" # "main", "char_select", "options"

# Views containers
var main_view_container: Control = null
var char_select_container: Control = null
var options_container: Control = null

# Character Selection nodes
var nobab_idle_sprite: AnimatedSprite2D = null
var moveset_preview_sprite: AnimatedSprite2D = null
var moveset_status_label: Label = null
var moveset_anim_index: int = 0
var moveset_timer: float = 0.0
const MOVESET_CYCLE = ["sword", "mech arm_1", "dodge"]
const MOVESET_NAMES = [
	"▶ PREVIEW: [LMB / J] VOID BLADE SLICE",
	"▶ PREVIEW: [T / K] MECH ARM OVERDRIVE",
	"▶ PREVIEW: [M / C / SHIFT] SHADOW PHASE DODGE"
]

# Options nodes
var volume_label: Label = null
var volume_bar: ProgressBar = null
var resolution_label: Label = null
var fullscreen_btn: Button = null
var graphics_desc_label: Label = null
var low_btn: Button = null
var normal_btn: Button = null
var high_btn: Button = null

# Level 3 Live Animated Background nodes
var l3_bg_container: Control = null
var l3_subviewport: SubViewport = null
var l3_pan_camera: Camera2D = null
var l3_pan_time: float = 0.0

# Flowing Flames nodes
var flame_layer: Control = null
var flame_particles: CPUParticles2D = null
var ember_particles: CPUParticles2D = null

# Loading Screen nodes & state
var loading_container: Control = null
var loading_nobab_sprite: AnimatedSprite2D = null
var loading_progress_bar: ProgressBar = null
var loading_percent_label: Label = null
var loading_subtitle: Label = null
var loading_tip_label: Label = null
var loading_runner_line: ColorRect = null
var loading_dust_particles: CPUParticles2D = null

var is_loading: bool = false
var loading_progress: float = 0.0
var loading_timer: float = 0.0
var loading_callback: Callable = Callable()
var loading_dots_timer: float = 0.0
var loading_tips: Array = [
	"TIP: Time a steel parry [RMB / E] against a strike or fireball to gain 40 Rokto.",
	"TIP: Spend 50 Rokto on Blood Mend [Q] to restore 1 HP, or save 100 for Berserk [T / K].",
	"TIP: A successful parry resets Phantom Dash [SHIFT / C] and staggers melee attackers for a critical hit.",
	"TIP: Watch the Rusted Colossus wind up, then dodge its fist or deflect the projectile.",
	"TIP: At half health, the Undead Executioner summons wraiths and attacks faster."
]

var pop_font: Font = null
var pulse_time: float = 0.0
var sel_sword_sprite: Sprite2D = null
var sel_sword_target: Vector2 = Vector2.ZERO
var opt_sword_sprite: Sprite2D = null
var opt_sword_target: Vector2 = Vector2.ZERO
var opt_status_label: Label = null
var opt_fs_btn: Button = null
var opt_vol_btn: Button = null
var opt_max_btn: Button = null
var opt_low_btn: Button = null

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	pop_font = load("res://assets/fonts/CinzelDecorative-Bold.ttf")

	if menu_music and menu_music.stream is AudioStreamMP3:
		menu_music.stream.loop = true

	build_metroidvania_ui()
	switch_view("main")

	# Connect with SettingsManager
	if is_inside_tree() and has_node("/root/SettingsManager"):
		var sm = get_node("/root/SettingsManager")
		sm.volume_changed.connect(_on_settings_volume_changed)
		sm.resolution_changed.connect(_on_settings_res_changed)
		sm.graphics_changed.connect(_on_settings_graphics_changed)

	update_options_ui()

func _process(delta: float):
	pulse_time += delta * 3.5

	# Slowly pan camera across Level 3 animated dungeon background
	if l3_bg_container and l3_bg_container.visible and l3_pan_camera:
		l3_pan_time += delta
		var x_t := 0.5 - 0.5 * cos(l3_pan_time * 0.045)
		var y_t := 0.5 + 0.5 * sin(l3_pan_time * 0.07)
		l3_pan_camera.position = Vector2(
			lerpf(420.0, 2200.0, x_t),
			lerpf(320.0, 540.0, y_t)
		)

	if is_loading:
		loading_timer += delta
		var p_ratio = clampf(loading_timer / LOADING_DURATION, 0.0, 1.0)
		var curved_p = ease(p_ratio, -1.5) * 100.0
		loading_progress = clampf(curved_p, 0.0, 100.0)

		if loading_progress_bar:
			loading_progress_bar.value = loading_progress
		if loading_percent_label:
			loading_percent_label.text = str(int(loading_progress)) + " %"

		loading_dots_timer += delta * 6.0
		var dot_count = (int(loading_dots_timer) % 4) + 1
		var dots = ""
		for i in range(dot_count):
			dots += " ."
		if loading_subtitle:
			loading_subtitle.text = "SYNCHRONIZING TIMELINE" + dots

		if loading_progress >= 100.0 and loading_timer >= LOADING_DURATION:
			finish_loading_sequence()
		return

	# Keep the baked-in button labels readable while the menus pulse.
	if current_view == "main":
		var breath := 0.12 + 0.88 * (0.5 + 0.5 * sin(pulse_time * 0.75))
		var logo_anim = find_child("LogoAnim", true, false)
		if logo_anim:
			logo_anim.modulate.a = breath
		var sel_anim = find_child("SelectionMenuAnim", true, false)
		if sel_anim:
			sel_anim.modulate.a = lerpf(0.85, 1.0, breath)
		if sel_sword_sprite and sel_sword_target != Vector2.ZERO:
			var hover_bob := sin(pulse_time * 1.1) * 4.0
			var desired_pos := sel_sword_target + Vector2(hover_bob, 0.0)
			sel_sword_sprite.position = sel_sword_sprite.position.lerp(desired_pos, minf(1.0, delta * 14.0))
			sel_sword_sprite.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(pulse_time * 0.75))
	elif current_view == "options":
		var breath := 0.5 + 0.5 * sin(pulse_time * 0.75)
		var opt_spr = find_child("OptionsMenuSprite", true, false)
		if opt_spr:
			opt_spr.modulate.a = lerpf(0.90, 1.0, breath)
		if opt_sword_sprite and opt_sword_target != Vector2.ZERO:
			var hover_bob := sin(pulse_time * 1.1) * 4.0
			var desired_pos := opt_sword_target + Vector2(hover_bob, 0.0)
			opt_sword_sprite.position = opt_sword_sprite.position.lerp(desired_pos, minf(1.0, delta * 14.0))
			opt_sword_sprite.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(pulse_time * 0.75))
	elif current_view == "char_select":
		# Cycle moveset preview animation
		moveset_timer += delta
		if moveset_timer >= 1.8:
			moveset_timer = 0.0
			cycle_moveset_animation()

# ================= UI STYLING HELPERS =================
const GOTHIC_PANEL := preload("res://assets/sprites/ui/gothic_panel_9slice.png")
const GOTHIC_PATCH_MARGIN := 19.0

func create_stylebox(bg_col: Color, border_col: Color, _corner: int = 6, _border_w: int = 2) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = GOTHIC_PANEL
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, GOTHIC_PATCH_MARGIN)
		style.set_content_margin(side, 14.0 if side in [SIDE_LEFT, SIDE_RIGHT] else 8.0)
	var tint := Color(0.93, 0.91, 0.96).lerp(border_col, 0.20)
	var brightness := lerpf(0.90, 1.18, clampf(bg_col.get_luminance() * 3.0, 0.0, 1.0))
	style.modulate_color = Color(tint.r * brightness, tint.g * brightness, tint.b * brightness, bg_col.a)
	return style

func style_metroidvania_button(btn: Button, text: String, font_size: int = 18, is_primary: bool = false):
	btn.text = text
	if pop_font:
		btn.add_theme_font_override("font", pop_font)
	btn.add_theme_font_size_override("font_size", font_size)
	
	var norm_bg = Color(0.12, 0.08, 0.20, 0.92) if not is_primary else Color(0.24, 0.12, 0.16, 0.95)
	var norm_border = Color(0.65, 0.48, 0.28, 0.8) if not is_primary else Color(0.95, 0.65, 0.25, 0.95)
	
	var hov_bg = Color(0.25, 0.15, 0.38, 1.0) if not is_primary else Color(0.40, 0.15, 0.22, 1.0)
	var hov_border = Color(1.0, 0.85, 0.45, 1.0)

	btn.add_theme_stylebox_override("normal", create_stylebox(norm_bg, norm_border, 6, 2))
	btn.add_theme_stylebox_override("hover", create_stylebox(hov_bg, hov_border, 6, 2))
	btn.add_theme_stylebox_override("pressed", create_stylebox(hov_bg.lightened(0.1), hov_border, 6, 2))
	btn.add_theme_stylebox_override("focus", create_stylebox(hov_bg, hov_border, 6, 2))

	btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.9, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 0.9, 1.0))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

# ================= UI CONSTRUCTION =================
func build_metroidvania_ui():
	# Backdrop: semi-transparent dark overlay so world BG shows through behind menu
	if not backdrop:
		backdrop = ColorRect.new()
		backdrop.name = "Backdrop"
		backdrop.color = Color(0.0, 0.0, 0.0, 0.0)  # fully transparent — world BG visible
		backdrop.set_anchors_preset(PRESET_FULL_RECT)
		add_child(backdrop)
	else:
		if backdrop is ColorRect:
			backdrop.color = Color(0.0, 0.0, 0.0, 0.0)
		var old_part = backdrop.get_node_or_null("CPUParticles2D")
		if old_part:
			old_part.visible = false

	# 0. Level 3 Slow-Moving Animated Background Layer
	build_level3_background()
	# 1. Main View (Home)
	build_main_view()
	# 2. Character / Skill Showcase View
	build_char_select_view()
	# 3. Options View
	build_options_view()
	# 4. Loading Screen View (Running Nobab)
	build_loading_screen_view()

# ================= LEVEL 3 SLOW-MOVING ANIMATED BACKGROUND =================
func build_level3_background():
	l3_bg_container = Control.new()
	l3_bg_container.name = "Level3Background"
	l3_bg_container.set_anchors_preset(PRESET_FULL_RECT)
	l3_bg_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l3_bg_container)

	var svc = SubViewportContainer.new()
	svc.name = "Level3ViewportContainer"
	svc.set_anchors_preset(PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l3_bg_container.add_child(svc)

	l3_subviewport = SubViewport.new()
	l3_subviewport.name = "Level3Viewport"
	l3_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	l3_subviewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	l3_subviewport.handle_input_locally = false
	svc.add_child(l3_subviewport)

	if ResourceLoader.exists("res://scenes/levels/level3.tscn"):
		var l3_packed = load("res://scenes/levels/level3.tscn") as PackedScene
		if l3_packed:
			var l3_inst = l3_packed.instantiate()
			l3_subviewport.add_child(l3_inst)

			# Hide player, HUD, and level music so only the animated dungeon world runs
			var l3_player = l3_inst.get_node_or_null("SETUP/player")
			if l3_player:
				l3_player.visible = false
				l3_player.process_mode = Node.PROCESS_MODE_DISABLED
			var l3_player_cam = l3_inst.get_node_or_null("SETUP/player/Camera2D")
			if l3_player_cam and l3_player_cam is Camera2D:
				l3_player_cam.enabled = false
			var l3_canvas = l3_inst.get_node_or_null("CANVASSES")
			if l3_canvas:
				for child in l3_canvas.get_children():
					if child is CanvasLayer:
						child.visible = false
			var l3_music = l3_inst.get_node_or_null("MANAGERS/bg_music")
			if l3_music and l3_music is AudioStreamPlayer:
				l3_music.stop()

			l3_pan_camera = Camera2D.new()
			l3_pan_camera.name = "MenuPanCamera"
			l3_pan_camera.zoom = Vector2(2.6, 2.6)
			l3_pan_camera.limit_left = -48
			l3_pan_camera.limit_top = 0
			l3_pan_camera.limit_right = 2784
			l3_pan_camera.limit_bottom = 1040
			l3_pan_camera.position = Vector2(420.0, 430.0)
			l3_pan_camera.enabled = true
			l3_subviewport.add_child(l3_pan_camera)
			l3_pan_camera.make_current()

	# Soft dark vignette so logo & minimal buttons read cleanly
	var vig_grad = Gradient.new()
	vig_grad.offsets = PackedFloat32Array([0.35, 0.85, 1.0])
	vig_grad.colors = PackedColorArray([
		Color(0.02, 0.01, 0.05, 0.25),
		Color(0.02, 0.01, 0.05, 0.55),
		Color(0.01, 0.01, 0.03, 0.78)
	])
	var vig_tex = GradientTexture2D.new()
	vig_tex.gradient = vig_grad
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(1.0, 1.0)

	var l3_vignette = TextureRect.new()
	l3_vignette.name = "DungeonVignette"
	l3_vignette.texture = vig_tex
	l3_vignette.set_anchors_preset(PRESET_FULL_RECT)
	l3_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l3_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l3_bg_container.add_child(l3_vignette)

# ================= FLOWING FLAMES BACKGROUND =================
func build_flames_fx():
	flame_layer = Control.new()
	flame_layer.name = "FlameLayer"
	flame_layer.set_anchors_preset(PRESET_FULL_RECT)
	flame_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flame_layer)

	# (no background glow rect — just pure particles)

	# Flowing ground flames particle emitter across full bottom width
	flame_particles = CPUParticles2D.new()
	flame_particles.name = "FlameParticles"
	flame_particles.position = Vector2(960, 1080)
	flame_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flame_particles.emission_rect_extents = Vector2(1000, 24)
	flame_particles.direction = Vector2(0, -1)
	flame_particles.spread = 24.0
	flame_particles.gravity = Vector2(0, -110)
	flame_particles.initial_velocity_min = 140.0
	flame_particles.initial_velocity_max = 260.0
	flame_particles.tangential_accel_min = -50.0
	flame_particles.tangential_accel_max = 50.0
	flame_particles.lifetime = 1.6
	flame_particles.amount = 130
	flame_particles.scale_amount_min = 8.0
	flame_particles.scale_amount_max = 20.0
	
	var flame_grad = Gradient.new()
	flame_grad.set_color(0, Color(1.0, 0.95, 0.65, 0.95))
	flame_grad.add_point(0.24, Color(1.0, 0.55, 0.12, 0.9))
	flame_grad.add_point(0.58, Color(0.85, 0.18, 0.1, 0.65))
	flame_grad.add_point(0.84, Color(0.35, 0.06, 0.06, 0.3))
	flame_grad.set_color(flame_grad.get_point_count() - 1, Color(0.08, 0.02, 0.02, 0.0))
	flame_particles.color_ramp = flame_grad
	flame_layer.add_child(flame_particles)

	# Ambient rising embers emitter drifting across the full menu screen
	ember_particles = CPUParticles2D.new()
	ember_particles.name = "EmberParticles"
	ember_particles.position = Vector2(960, 1080)
	ember_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ember_particles.emission_rect_extents = Vector2(980, 50)
	ember_particles.direction = Vector2(0, -1)
	ember_particles.spread = 38.0
	ember_particles.gravity = Vector2(0, -55)
	ember_particles.initial_velocity_min = 70.0
	ember_particles.initial_velocity_max = 160.0
	ember_particles.tangential_accel_min = -30.0
	ember_particles.tangential_accel_max = 30.0
	ember_particles.lifetime = 3.6
	ember_particles.amount = 75
	ember_particles.scale_amount_min = 2.0
	ember_particles.scale_amount_max = 4.5
	
	var ember_grad = Gradient.new()
	ember_grad.set_color(0, Color(1.0, 0.82, 0.35, 0.95))
	ember_grad.add_point(0.65, Color(0.95, 0.4, 0.12, 0.75))
	ember_grad.set_color(ember_grad.get_point_count() - 1, Color(0.6, 0.1, 0.1, 0.0))
	ember_particles.color_ramp = ember_grad
	flame_layer.add_child(ember_particles)

# ================= LOADING SCREEN VIEW =================
func build_loading_screen_view():
	loading_container = Control.new()
	loading_container.name = "LoadingScreen"
	loading_container.set_anchors_preset(PRESET_FULL_RECT)
	loading_container.visible = false
	loading_container.modulate.a = 0.0
	loading_container.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(loading_container)

	# 1. Dark Atmospheric Background
	var bg = ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.01, 0.03, 0.98)
	loading_container.add_child(bg)

	# Ambient embers inside loading screen
	var load_embers = CPUParticles2D.new()
	load_embers.position = Vector2(960, 1080)
	load_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	load_embers.emission_rect_extents = Vector2(980, 40)
	load_embers.direction = Vector2(0, -1)
	load_embers.spread = 35.0
	load_embers.gravity = Vector2(0, -60)
	load_embers.initial_velocity_min = 60.0
	load_embers.initial_velocity_max = 140.0
	load_embers.lifetime = 3.0
	load_embers.amount = 45
	load_embers.scale_amount_min = 2.0
	load_embers.scale_amount_max = 4.0
	load_embers.color = Color(1.0, 0.7, 0.25, 0.8)
	loading_container.add_child(load_embers)

	# 2. Top Header: ENTERING THE ABYSS...
	var header = Label.new()
	header.text = "ENTERING THE ABYSS..."
	if pop_font:
		header.add_theme_font_override("font", pop_font)
	header.add_theme_font_size_override("font_size", 38)
	header.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	header.add_theme_color_override("font_shadow_color", Color(0.65, 0.15, 0.1, 0.95))
	header.add_theme_constant_override("shadow_offset_x", 3)
	header.add_theme_constant_override("shadow_offset_y", 3)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.set_anchors_preset(PRESET_CENTER)
	header.offset_left = -500
	header.offset_top = -280
	header.offset_right = 500
	header.offset_bottom = -220
	loading_container.add_child(header)

	# Subtitle: SYNCHRONIZING TIMELINE . . .
	loading_subtitle = Label.new()
	loading_subtitle.name = "LoadingSubtitle"
	loading_subtitle.text = "SYNCHRONIZING TIMELINE . . ."
	loading_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_subtitle.set_anchors_preset(PRESET_CENTER)
	loading_subtitle.offset_left = -400
	loading_subtitle.offset_top = -220
	loading_subtitle.offset_right = 400
	loading_subtitle.offset_bottom = -190
	loading_subtitle.add_theme_font_size_override("font_size", 16)
	loading_subtitle.add_theme_color_override("font_color", Color(0.85, 0.78, 0.92, 0.85))
	loading_container.add_child(loading_subtitle)

	# 3. Center Stage: Running Nobab!
	var stage = Control.new()
	stage.name = "NobabRunningStage"
	stage.set_anchors_preset(PRESET_CENTER)
	stage.custom_minimum_size = Vector2(700, 200)
	stage.offset_left = -350
	stage.offset_top = -140
	stage.offset_right = 350
	stage.offset_bottom = 60
	loading_container.add_child(stage)

	# Ground runner line
	loading_runner_line = ColorRect.new()
	loading_runner_line.custom_minimum_size = Vector2(650, 4)
	loading_runner_line.set_anchors_preset(PRESET_CENTER)
	loading_runner_line.offset_left = -325
	loading_runner_line.offset_top = 70
	loading_runner_line.offset_right = 325
	loading_runner_line.offset_bottom = 74
	loading_runner_line.color = Color(0.85, 0.65, 0.28, 0.9)
	stage.add_child(loading_runner_line)

	var runner_glow = ColorRect.new()
	runner_glow.custom_minimum_size = Vector2(650, 2)
	runner_glow.set_anchors_preset(PRESET_CENTER)
	runner_glow.offset_left = -325
	runner_glow.offset_top = 74
	runner_glow.offset_right = 325
	runner_glow.offset_bottom = 76
	runner_glow.color = Color(0.85, 0.25, 0.15, 0.6)
	stage.add_child(runner_glow)

	# Speed dust particles shooting backwards behind Nobab's sprint
	loading_dust_particles = CPUParticles2D.new()
	loading_dust_particles.name = "RunningDust"
	loading_dust_particles.position = Vector2(330, 168)
	loading_dust_particles.direction = Vector2(-1, -0.3)
	loading_dust_particles.spread = 20.0
	loading_dust_particles.gravity = Vector2(0, 80)
	loading_dust_particles.initial_velocity_min = 120.0
	loading_dust_particles.initial_velocity_max = 240.0
	loading_dust_particles.lifetime = 0.4
	loading_dust_particles.amount = 26
	loading_dust_particles.scale_amount_min = 2.0
	loading_dust_particles.scale_amount_max = 4.5
	loading_dust_particles.color = Color(0.9, 0.78, 0.45, 0.7)
	stage.add_child(loading_dust_particles)

	# Nobab Running Sprite!
	loading_nobab_sprite = AnimatedSprite2D.new()
	loading_nobab_sprite.name = "LoadingNobabSprite"
	loading_nobab_sprite.position = Vector2(350, 85)
	loading_nobab_sprite.scale = Vector2(4.5, 4.5)
	loading_nobab_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(loading_nobab_sprite)

	var frames = get_nobab_sprite_frames()
	if frames:
		loading_nobab_sprite.sprite_frames = frames
		if frames.has_animation("sprint"):
			loading_nobab_sprite.play("sprint")

	# 4. Progress Bar Section
	var bar_box = Control.new()
	bar_box.set_anchors_preset(PRESET_CENTER)
	bar_box.custom_minimum_size = Vector2(650, 50)
	bar_box.offset_left = -325
	bar_box.offset_top = 90
	bar_box.offset_right = 325
	bar_box.offset_bottom = 140
	loading_container.add_child(bar_box)

	loading_progress_bar = ProgressBar.new()
	loading_progress_bar.custom_minimum_size = Vector2(650, 22)
	loading_progress_bar.set_anchors_preset(PRESET_CENTER)
	loading_progress_bar.offset_left = -325
	loading_progress_bar.offset_top = -11
	loading_progress_bar.offset_right = 325
	loading_progress_bar.offset_bottom = 11
	loading_progress_bar.min_value = 0.0
	loading_progress_bar.max_value = 100.0
	loading_progress_bar.value = 0.0
	loading_progress_bar.show_percentage = false

	var bar_bg = create_stylebox(Color(0.06, 0.04, 0.10, 0.95), Color(0.7, 0.52, 0.25, 0.85), 6, 2)
	var bar_fill = create_stylebox(Color(0.85, 0.28, 0.15, 0.95), Color(1.0, 0.82, 0.35, 1.0), 5, 1)
	loading_progress_bar.add_theme_stylebox_override("background", bar_bg)
	loading_progress_bar.add_theme_stylebox_override("fill", bar_fill)
	bar_box.add_child(loading_progress_bar)

	# Percentage Label
	loading_percent_label = Label.new()
	loading_percent_label.text = "0 %"
	if pop_font:
		loading_percent_label.add_theme_font_override("font", pop_font)
	loading_percent_label.add_theme_font_size_override("font_size", 16)
	loading_percent_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5, 1.0))
	loading_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_percent_label.set_anchors_preset(PRESET_CENTER)
	loading_percent_label.offset_left = -100
	loading_percent_label.offset_top = 22
	loading_percent_label.offset_right = 100
	loading_percent_label.offset_bottom = 48
	bar_box.add_child(loading_percent_label)

	# 5. Tips Box
	var tips_box = VBoxContainer.new()
	tips_box.set_anchors_preset(PRESET_CENTER)
	tips_box.custom_minimum_size = Vector2(800, 100)
	tips_box.offset_left = -400
	tips_box.offset_top = 180
	tips_box.offset_right = 400
	tips_box.offset_bottom = 280
	tips_box.add_theme_constant_override("separation", 10)
	tips_box.alignment = BoxContainer.ALIGNMENT_CENTER
	loading_container.add_child(tips_box)

	var dec_tips = Label.new()
	dec_tips.text = "✦  ━━━━━━━━━━━━━ ⚔ ━━━━━━━━━━━━━  ✦"
	dec_tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dec_tips.add_theme_color_override("font_color", Color(0.75, 0.55, 0.3, 0.65))
	tips_box.add_child(dec_tips)

	loading_tip_label = Label.new()
	loading_tip_label.text = loading_tips[0]
	loading_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	loading_tip_label.add_theme_font_size_override("font_size", 15)
	loading_tip_label.add_theme_color_override("font_color", Color(0.9, 0.86, 0.95, 0.9))
	tips_box.add_child(loading_tip_label)

# ================= LOADING CONTROL HELPERS =================
func start_loading_sequence(on_complete: Callable = Callable()):
	if is_loading:
		return
	is_loading = true
	loading_callback = on_complete
	loading_progress = 0.0
	loading_timer = 0.0
	loading_dots_timer = 0.0

	# Hide menu views & flames
	if main_view_container:
		main_view_container.visible = false
	if char_select_container:
		char_select_container.visible = false
	if options_container:
		options_container.visible = false
	if flame_layer:
		flame_layer.visible = false

	# Pick random gameplay tip
	if loading_tip_label and loading_tips.size() > 0:
		loading_tip_label.text = loading_tips[randi() % loading_tips.size()]

	# Show and fade in loading screen
	if loading_container:
		loading_container.visible = true
		loading_container.modulate.a = 0.0
		var in_tween = create_tween()
		in_tween.tween_property(loading_container, "modulate:a", 1.0, 0.25)

	if menu_music and menu_music.playing:
		var m_tw = create_tween()
		m_tw.tween_property(menu_music, "volume_db", -36.0, LOADING_DURATION * 0.85)

	if loading_nobab_sprite and loading_nobab_sprite.sprite_frames:
		if loading_nobab_sprite.sprite_frames.has_animation("sprint"):
			loading_nobab_sprite.play("sprint")

func finish_loading_sequence():
	if not is_loading:
		return
	is_loading = false

	var out_tween = create_tween()
	if loading_container:
		out_tween.tween_property(loading_container, "modulate:a", 0.0, 0.2)
	out_tween.finished.connect(func():
		if standalone_menu or not play_game.has_connections():
			if menu_music and menu_music.playing:
				menu_music.stop()
			if ResourceLoader.exists(launch_target_scene):
				get_tree().change_scene_to_file(launch_target_scene)
				return
		if loading_container:
			loading_container.visible = false
		visible = false
		emit_signal("play_game")
		if loading_callback.is_valid():
			loading_callback.call()
	)

func _unhandled_input(event: InputEvent) -> void:
	if not standalone_menu or is_loading:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if current_view == "main" and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			start_loading_sequence()
			get_viewport().set_input_as_handled()
		elif current_view != "main" and event.keycode == KEY_ESCAPE:
			switch_view("main")
			get_viewport().set_input_as_handled()

func build_main_view():
	# Hide or reuse existing CenterBox if present
	var old_center = get_node_or_null("CenterBox")
	if old_center:
		old_center.visible = false

	main_view_container = Control.new()
	main_view_container.name = "MainView"
	main_view_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main_view_container.set_anchors_preset(PRESET_FULL_RECT)
	add_child(main_view_container)

	var center_vbox = VBoxContainer.new()
	center_vbox.set_anchors_preset(PRESET_CENTER)
	center_vbox.custom_minimum_size = Vector2(620, 620)
	center_vbox.offset_left = -310
	center_vbox.offset_top = -310
	center_vbox.offset_right = 310
	center_vbox.offset_bottom = 310
	center_vbox.add_theme_constant_override("separation", 12)
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_view_container.add_child(center_vbox)

	# Big Animated Starting Logo (from Sprite-0001.ase)
	var title_holder = Control.new()
	title_holder.name = "Title"
	title_holder.custom_minimum_size = Vector2(560, 290)
	title_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var logo_tex_path := "res://assets/sprites/ui/rokto_rust_logo_sheet.png"
	if ResourceLoader.exists(logo_tex_path):
		var logo_tex := load(logo_tex_path) as Texture2D
		if logo_tex:
			var sf := SpriteFrames.new()
			sf.remove_animation("default")
			sf.add_animation("starting_menu")
			sf.set_animation_loop("starting_menu", true)
			sf.set_animation_speed("starting_menu", 10.5)
			for i in range(11):
				var at := AtlasTexture.new()
				at.atlas = logo_tex
				at.region = Rect2(i * 128, 0, 128, 128)
				sf.add_frame("starting_menu", at)
			var logo_anim := AnimatedSprite2D.new()
			logo_anim.name = "LogoAnim"
			logo_anim.sprite_frames = sf
			logo_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			logo_anim.position = Vector2(280, 155)
			logo_anim.scale = Vector2(5.2, 5.2)
			logo_anim.animation = &"starting_menu"
			logo_anim.frame = 0
			title_holder.add_child(logo_anim)
	else:
		var fallback_title = Label.new()
		fallback_title.text = "Rokto & Rust"
		if pop_font:
			fallback_title.add_theme_font_override("font", pop_font)
		fallback_title.add_theme_font_size_override("font_size", 56)
		fallback_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_holder.add_child(fallback_title)
	center_vbox.add_child(title_holder)

	# Animated Selection Menu Sprite (from selection menu.ase)
	var sel_holder = Control.new()
	sel_holder.name = "SelectionMenu"
	sel_holder.custom_minimum_size = Vector2(360, 265)
	sel_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_vbox.add_child(sel_holder)

	var sel_tex_path := "res://assets/sprites/ui/selection_menu_sheet.png"
	if ResourceLoader.exists(sel_tex_path):
		var sel_tex := load(sel_tex_path) as Texture2D
		if sel_tex:
			var sel_sf := SpriteFrames.new()
			sel_sf.remove_animation("default")
			sel_sf.add_animation("selection_menu")
			sel_sf.set_animation_loop("selection_menu", true)
			sel_sf.set_animation_speed("selection_menu", 10.5)
			for i in range(11):
				var at := AtlasTexture.new()
				at.atlas = sel_tex
				at.region = Rect2(i * 128, 0, 128, 128)
				sel_sf.add_frame("selection_menu", at)
			var sel_anim := AnimatedSprite2D.new()
			sel_anim.name = "SelectionMenuAnim"
			sel_anim.sprite_frames = sel_sf
			sel_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sel_anim.position = Vector2(174.8, 163.2)
			sel_anim.scale = Vector2(5.2, 5.2)
			sel_anim.animation = &"selection_menu"
			sel_anim.frame = 0
			sel_holder.add_child(sel_anim)

	var hit_empty := StyleBoxEmpty.new()
	var hit_hover := create_stylebox(Color(0.02, 0.01, 0.05, 0.16), Color(0.05, 0.02, 0.08, 0.95), 0, 3)
	var hit_press := create_stylebox(Color(0.02, 0.01, 0.05, 0.30), Color(0.02, 0.01, 0.04, 1.0), 0, 4)

	var set_sword_for_btn := func(b: Button):
		# Tip of 64x64 sword is at x=24, vertical center at y=27.5 -> at 3.8x scale: offset (+30.4, +17.1)
		sel_sword_target = Vector2(b.position.x + b.size.x + 14.0 + 30.4, b.position.y + b.size.y * 0.5 + 17.1)

	var make_sprite_hitbox := func(btn_name: String, rect_pos: Vector2, rect_size: Vector2, action: Callable) -> Button:
		var b := Button.new()
		b.name = btn_name
		b.text = ""
		b.flat = true
		b.position = rect_pos
		b.size = rect_size
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", hit_empty)
		b.add_theme_stylebox_override("hover", hit_hover)
		b.add_theme_stylebox_override("pressed", hit_press)
		b.add_theme_stylebox_override("focus", hit_hover)
		b.pressed.connect(func():
			var sfx := get_node_or_null("/root/SfxSynth")
			if sfx and sfx.has_method("play"):
				sfx.play("menu_confirm", -4.0)
			action.call()
		)
		b.mouse_entered.connect(func():
			set_sword_for_btn.call(b)
			var sfx := get_node_or_null("/root/SfxSynth")
			if sfx and sfx.has_method("play"):
				sfx.play("menu_move", -7.0)
		)
		b.focus_entered.connect(func(): set_sword_for_btn.call(b))
		sel_holder.add_child(b)
		return b

	# 1. PLAY (Exact StartButton name for backward compatibility with world.gd!)
	var play_btn: Button = make_sprite_hitbox.call("StartButton", Vector2(50.0, 7.2), Vector2(260.0, 62.4), func():
		start_loading_sequence()
	)
	# 2. SKILLS (Nabab Skill Showcase)
	make_sprite_hitbox.call("CharSelectButton", Vector2(76.0, 80.0), Vector2(213.2, 52.0), func():
		switch_view("char_select")
	)
	# 3. OPTIONS
	make_sprite_hitbox.call("OptionsButton", Vector2(86.4, 147.6), Vector2(197.6, 52.0), func():
		switch_view("options")
	)
	# 4. EXIT
	make_sprite_hitbox.call("QuitButton", Vector2(133.2, 215.2), Vector2(104.0, 41.6), func():
		get_tree().quit()
	)

	# Selection Sword Sprite pointing to the right of the currently selected box
	var sword_tex_path := "res://assets/sprites/ui/selection_sword.png"
	if ResourceLoader.exists(sword_tex_path):
		var sword_tex := load(sword_tex_path) as Texture2D
		if sword_tex:
			sel_sword_sprite = Sprite2D.new()
			sel_sword_sprite.name = "SelectionSword"
			sel_sword_sprite.texture = sword_tex
			sel_sword_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sel_sword_sprite.scale = Vector2(3.8, 3.8)
			set_sword_for_btn.call(play_btn)
			sel_sword_sprite.position = sel_sword_target
			sel_holder.add_child(sel_sword_sprite)

# ================= CHARACTER SELECTION VIEW =================
func build_char_select_view():
	char_select_container = Control.new()
	char_select_container.name = "CharSelectView"
	char_select_container.set_anchors_preset(PRESET_FULL_RECT)
	char_select_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	char_select_container.visible = false
	add_child(char_select_container)

	var scroller := ScrollContainer.new()
	scroller.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroller.offset_left = 24.0
	scroller.offset_right = -24.0
	scroller.offset_top = 24.0
	scroller.offset_bottom = -24.0
	scroller.follow_focus = true
	char_select_container.add_child(scroller)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.add_child(center)

	var codex := VBoxContainer.new()
	codex.name = "CombatCodex"
	codex.custom_minimum_size.x = 960.0
	codex.add_theme_constant_override("separation", 22)
	center.add_child(codex)

	var header := Label.new()
	header.text = "NABAB — COMBAT CODEX"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pop_font:
		header.add_theme_font_override("font", pop_font)
	header.add_theme_font_size_override("font_size", 36)
	header.add_theme_color_override("font_color", Color("ebcb98"))
	codex.add_child(header)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	codex.add_child(columns)

	var showcase := VBoxContainer.new()
	showcase.custom_minimum_size.x = 360.0
	showcase.add_theme_constant_override("separation", 16)
	columns.add_child(showcase)

	var stage := PanelContainer.new()
	stage.name = "ShowcaseStage"
	stage.add_theme_stylebox_override("panel", create_stylebox(Color(0.09, 0.06, 0.11), Color("a58361")))
	showcase.add_child(stage)

	var stage_layout := VBoxContainer.new()
	stage_layout.add_theme_constant_override("separation", 4)
	stage.add_child(stage_layout)

	var stage_space := Control.new()
	stage_space.custom_minimum_size.y = 294.0
	stage_space.clip_contents = true
	stage_layout.add_child(stage_space)

	moveset_preview_sprite = AnimatedSprite2D.new()
	moveset_preview_sprite.name = "MovesetPreviewSprite"
	moveset_preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage_space.add_child(moveset_preview_sprite)
	var frames: SpriteFrames = get_nobab_sprite_frames()
	if frames:
		moveset_preview_sprite.sprite_frames = frames
		if frames.has_animation(&"idle"):
			moveset_preview_sprite.play(&"idle")
		var largest_frame := Vector2.ONE
		for animation in frames.get_animation_names():
			for frame_index in range(frames.get_frame_count(animation)):
				var texture := frames.get_frame_texture(animation, frame_index)
				if texture:
					largest_frame = largest_frame.max(texture.get_size())
		var fit_preview := func():
			var available := stage_space.size - Vector2(36, 28)
			var factor := maxf(1.0, floorf(minf(available.x / largest_frame.x, available.y / largest_frame.y)))
			moveset_preview_sprite.position = (stage_space.size * 0.5).round()
			moveset_preview_sprite.scale = Vector2(factor, factor)
		stage_space.resized.connect(fit_preview)
		fit_preview.call_deferred()

	moveset_status_label = Label.new()
	moveset_status_label.text = "IDLE"
	moveset_anim_index = -1
	moveset_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moveset_status_label.add_theme_font_size_override("font_size", 13)
	moveset_status_label.add_theme_color_override("font_color", Color("bba6be"))
	stage_layout.add_child(moveset_status_label)

	var lore := Label.new()
	lore.text = "Betrayed in blood.\nForged in rust."
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore.add_theme_font_size_override("font_size", 19)
	lore.add_theme_color_override("font_color", Color("dfc9bc"))
	showcase.add_child(lore)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	showcase.add_child(actions)

	var play_act := Button.new()
	play_act.name = "PlayActButton"
	play_act.custom_minimum_size.y = 48.0
	play_act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_metroidvania_button(play_act, "PLAY ACT I", 16, true)
	play_act.pressed.connect(func(): start_loading_sequence())
	actions.add_child(play_act)

	var back := Button.new()
	back.name = "BackButton"
	back.custom_minimum_size = Vector2(104.0, 48.0)
	style_metroidvania_button(back, "BACK", 15)
	back.pressed.connect(func(): switch_view("main"))
	actions.add_child(back)

	var moves := VBoxContainer.new()
	moves.name = "AbilityCards"
	moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moves.add_theme_constant_override("separation", 10)
	columns.add_child(moves)
	moves.add_child(create_move_card("VOID BLADE", "[LMB / J]", "Strike enemies to build Rokto.", Color("e9bb87")))
	moves.add_child(create_move_card("STEEL PARRY", "[RMB / E]", "Deflect attack flashes and fireballs for +40 Rokto, a stagger, and a 1.75× critical hit.", Color("f3d399")))
	moves.add_child(create_move_card("PHANTOM DASH", "[SHIFT / C]", "Blink through danger. A successful parry instantly resets the cooldown.", Color("c6b4df")))
	moves.add_child(create_move_card("BLOOD MEND", "[Q]", "Spend 50 Rokto to restore 1 HP.", Color("d8a6a7")))
	moves.add_child(create_move_card("BERSERK MODE", "[T / K]", "Spend 100 Rokto for 1.5× damage and zero dash cooldown. Each kill adds 1.5 seconds.", Color("f1a0a5")))

func create_move_card(move_title: String, keys: String, desc: String, accent_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 84.0
	var style := create_stylebox(Color(0.09, 0.06, 0.13), accent_col)
	style.modulate_color *= Color(0.82, 0.79, 0.86)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	card.add_theme_stylebox_override("panel", style)

	var text_layout := VBoxContainer.new()
	text_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	text_layout.add_theme_constant_override("separation", 4)
	card.add_child(text_layout)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	text_layout.add_child(title_row)

	var title := Label.new()
	title.text = move_title
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", accent_col)
	title_row.add_child(title)

	var controls := Label.new()
	controls.text = keys
	controls.add_theme_font_size_override("font_size", 14)
	controls.add_theme_color_override("font_color", Color("dfcbb0"))
	title_row.add_child(controls)

	var description := Label.new()
	description.text = desc
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", Color("d7cddc"))
	text_layout.add_child(description)
	return card

func cycle_moveset_animation():
	if not moveset_preview_sprite or not moveset_preview_sprite.sprite_frames:
		return
	var animations: Array[StringName] = [&"sword", &"parry", &"dodge", &"heal", &"berserk_activate"]
	var names := ["VOID BLADE", "STEEL PARRY", "PHANTOM DASH", "BLOOD MEND", "BERSERK MODE"]
	var frames := moveset_preview_sprite.sprite_frames
	for i in range(animations.size()):
		moveset_anim_index = (moveset_anim_index + 1) % animations.size()
		var animation := animations[moveset_anim_index]
		if animation == &"berserk_activate" and not frames.has_animation(animation):
			animation = &"mech arm 1"
		if frames.has_animation(animation):
			moveset_preview_sprite.stop()
			moveset_preview_sprite.play(animation)
			if moveset_status_label:
				moveset_status_label.text = names[moveset_anim_index]
			return


func show_character_status(char_name: String, lore_text: String):
	var name_lbl = find_child("SelectedCharName", true, false)
	if name_lbl:
		name_lbl.text = char_name
	var lore_lbl = find_child("SelectedCharLore", true, false)
	if lore_lbl:
		lore_lbl.text = lore_text

# ================= OPTIONS VIEW (SPRITE MENU) =================
func build_options_view():
	options_container = Control.new()
	options_container.name = "OptionsView"
	options_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	options_container.set_anchors_preset(PRESET_FULL_RECT)
	options_container.visible = false
	add_child(options_container)

	var opt_holder = Control.new()
	opt_holder.name = "OptionsMenuHolder"
	opt_holder.custom_minimum_size = Vector2(480, 480)
	opt_holder.set_anchors_preset(PRESET_CENTER)
	opt_holder.offset_left = -240
	opt_holder.offset_top = -255
	opt_holder.offset_right = 240
	opt_holder.offset_bottom = 225
	options_container.add_child(opt_holder)

	var opt_tex_path := "res://assets/sprites/ui/options_menu_sheet.png"
	if ResourceLoader.exists(opt_tex_path):
		var opt_tex := load(opt_tex_path) as Texture2D
		if opt_tex:
			var opt_spr := Sprite2D.new()
			opt_spr.name = "OptionsMenuSprite"
			opt_spr.texture = opt_tex
			opt_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			opt_spr.position = Vector2(240.0, 240.0)
			opt_spr.scale = Vector2(7.5, 7.5)
			opt_holder.add_child(opt_spr)

	var hit_empty := StyleBoxEmpty.new()
	var hit_hover := create_stylebox(Color(0.02, 0.01, 0.05, 0.16), Color(0.05, 0.02, 0.08, 0.95), 0, 3)
	var hit_press := create_stylebox(Color(0.02, 0.01, 0.05, 0.30), Color(0.02, 0.01, 0.04, 1.0), 0, 4)

	var set_opt_sword := func(b: Button):
		opt_sword_target = Vector2(b.position.x + b.size.x + 14.0 + 30.4, b.position.y + b.size.y * 0.5 + 17.1)

	var make_opt_hitbox := func(btn_name: String, rect_pos: Vector2, rect_size: Vector2, action: Callable) -> Button:
		var b := Button.new()
		b.name = btn_name
		b.text = ""
		b.flat = true
		b.position = rect_pos
		b.size = rect_size
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", hit_empty)
		b.add_theme_stylebox_override("hover", hit_hover)
		b.add_theme_stylebox_override("pressed", hit_press)
		b.add_theme_stylebox_override("focus", hit_hover)
		b.pressed.connect(action)
		b.mouse_entered.connect(func(): set_opt_sword.call(b))
		b.focus_entered.connect(func(): set_opt_sword.call(b))
		opt_holder.add_child(b)
		return b

	# 1. FULLSCREEN (Auto-detect monitor resolution vs half resolution window)
	opt_fs_btn = make_opt_hitbox.call("FullscreenButton", Vector2(67.5, 45.0), Vector2(352.5, 75.0), func():
		if has_node("/root/SettingsManager"):
			get_node("/root/SettingsManager").toggle_fullscreen()
	)
	# 2. VOLUME (Toggle sound ON / OFF completely)
	opt_vol_btn = make_opt_hitbox.call("VolumeButton", Vector2(82.5, 135.0), Vector2(307.5, 90.0), func():
		if has_node("/root/SettingsManager"):
			get_node("/root/SettingsManager").toggle_sound()
	)
	# 3. GRAPHICS MAX
	opt_max_btn = make_opt_hitbox.call("GraphicsMaxButton", Vector2(37.5, 300.0), Vector2(202.5, 75.0), func():
		if has_node("/root/SettingsManager"):
			get_node("/root/SettingsManager").set_graphics_quality("high")
	)
	# 4. GRAPHICS LOW
	opt_low_btn = make_opt_hitbox.call("GraphicsLowButton", Vector2(240.0, 300.0), Vector2(210.0, 75.0), func():
		if has_node("/root/SettingsManager"):
			get_node("/root/SettingsManager").set_graphics_quality("low")
	)
	# 5. EXIT (Back to Main Menu)
	make_opt_hitbox.call("OptionsExitButton", Vector2(112.5, 382.5), Vector2(270.0, 75.0), func():
		switch_view("main")
	)

	# Selection Sword pointing to the right of the currently selected options box
	var sword_tex_path := "res://assets/sprites/ui/selection_sword.png"
	if ResourceLoader.exists(sword_tex_path):
		var sword_tex := load(sword_tex_path) as Texture2D
		if sword_tex:
			opt_sword_sprite = Sprite2D.new()
			opt_sword_sprite.name = "OptionsSelectionSword"
			opt_sword_sprite.texture = sword_tex
			opt_sword_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			opt_sword_sprite.scale = Vector2(3.8, 3.8)
			set_opt_sword.call(opt_fs_btn)
			opt_sword_sprite.position = opt_sword_target
			opt_holder.add_child(opt_sword_sprite)

	var state_panel := PanelContainer.new()
	state_panel.position = Vector2(-60.0, 488.0)
	state_panel.size = Vector2(600.0, 44.0)
	state_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_panel.add_theme_stylebox_override("panel", create_stylebox(Color(0.07, 0.05, 0.10), Color(0.62, 0.48, 0.35)))
	opt_holder.add_child(state_panel)

	opt_status_label = Label.new()
	opt_status_label.name = "OptionsStatusLabel"
	opt_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	opt_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pop_font:
		opt_status_label.add_theme_font_override("font", pop_font)
	opt_status_label.add_theme_font_size_override("font_size", 15)
	opt_status_label.add_theme_color_override("font_color", Color(0.95, 0.91, 1.0))
	opt_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	opt_status_label.text = "FULLSCREEN: OFF   |   SOUND: ON   |   GRAPHICS: MAX"
	state_panel.add_child(opt_status_label)

# ================= VIEW SWITCHER =================
func switch_view(view_name: String):
	if is_loading:
		return
	current_view = view_name
	if flame_layer:
		flame_layer.visible = true
	if main_view_container:
		main_view_container.visible = (view_name == "main")
	if char_select_container:
		char_select_container.visible = (view_name == "char_select")
	if options_container:
		options_container.visible = (view_name == "options")
	if loading_container:
		loading_container.visible = false

	if view_name == "char_select":
		moveset_timer = 0.0
		moveset_anim_index = 0
		if nobab_idle_sprite and nobab_idle_sprite.sprite_frames:
			nobab_idle_sprite.play("idle")
		if moveset_preview_sprite and moveset_preview_sprite.sprite_frames:
			moveset_preview_sprite.play("sword")
		if moveset_status_label:
			moveset_status_label.text = MOVESET_NAMES[0]
	elif view_name == "options":
		update_options_ui()

# ================= OPTIONS EVENT HANDLERS =================
func _on_settings_volume_changed(_val: float):
	_refresh_options_status()

func _on_settings_res_changed(_res: Vector2i, _is_fs: bool):
	_refresh_options_status()

func _on_settings_graphics_changed(q: String):
	update_graphics_buttons_ui(q)
	_refresh_options_status()

func _refresh_options_status():
	if not is_inside_tree() or not has_node("/root/SettingsManager"):
		return
	var sm = get_node("/root/SettingsManager")
	var fs_txt := "ON" if sm.is_fullscreen else "OFF"
	var snd_txt := "ON" if sm.master_volume > 0.0 else "OFF"
	var gfx_txt := "MAX" if sm.graphics_quality != "low" else "LOW"
	if opt_status_label:
		opt_status_label.text = "FULLSCREEN: %s   |   SOUND: %s   |   GRAPHICS: %s" % [fs_txt, snd_txt, gfx_txt]

	var active_box := create_stylebox(Color(0.02, 0.01, 0.05, 0.05), Color(0.80, 0.63, 0.36, 0.90), 0, 3)
	var inactive_box := StyleBoxEmpty.new()
	if opt_max_btn:
		opt_max_btn.add_theme_stylebox_override("normal", active_box if sm.graphics_quality != "low" else inactive_box)
	if opt_low_btn:
		opt_low_btn.add_theme_stylebox_override("normal", active_box if sm.graphics_quality == "low" else inactive_box)

func update_options_ui():
	if not is_inside_tree() or not has_node("/root/SettingsManager"):
		return
	var sm = get_node("/root/SettingsManager")
	update_graphics_buttons_ui(sm.graphics_quality)
	_refresh_options_status()

func update_graphics_buttons_ui(quality: String):
	if low_btn:
		low_btn.modulate = Color(1.4, 1.4, 0.4, 1.0) if quality == "low" else Color(1.0, 1.0, 1.0)
	if normal_btn:
		normal_btn.modulate = Color(1.4, 1.4, 0.4, 1.0) if quality == "normal" else Color(1.0, 1.0, 1.0)
	if high_btn:
		high_btn.modulate = Color(1.4, 1.4, 0.4, 1.0) if quality == "high" else Color(1.0, 1.0, 1.0)

	if flame_particles:
		if quality == "high":
			flame_particles.amount = 130
			flame_particles.visible = true
		elif quality == "normal":
			flame_particles.amount = 60
			flame_particles.visible = true
		else: # low
			flame_particles.amount = 20
			flame_particles.visible = true

	if ember_particles:
		if quality == "high":
			ember_particles.amount = 75
			ember_particles.visible = true
		elif quality == "normal":
			ember_particles.amount = 30
			ember_particles.visible = true
		else: # low
			ember_particles.amount = 8
			ember_particles.visible = false

	if graphics_desc_label:
		if quality == "high":
			graphics_desc_label.text = "Full effects — flames, embers, glow. Maximum polish."
			graphics_desc_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7, 0.95))
		elif quality == "normal":
			graphics_desc_label.text = "Balanced — moderate particles, soft ambient lighting."
			graphics_desc_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.95))
		else: # low
			graphics_desc_label.text = "Performance — minimal effects, crisp pixel look."
			graphics_desc_label.add_theme_color_override("font_color", Color(0.8, 1.0, 0.85, 0.95))

# ================= HELPERS =================
var cached_nobab_frames: SpriteFrames = null
func get_nobab_sprite_frames() -> SpriteFrames:
	if cached_nobab_frames:
		return cached_nobab_frames
	var player_scene = load("res://scenes/player/character_body_2d.tscn")
	if player_scene:
		var temp_node = player_scene.instantiate()
		var anim_sprite = temp_node.get_node_or_null("AnimatedSprite2D")
		if anim_sprite and anim_sprite.sprite_frames:
			cached_nobab_frames = anim_sprite.sprite_frames
			temp_node.queue_free()
			return cached_nobab_frames
		temp_node.queue_free()
	return null
