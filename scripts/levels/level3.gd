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
@onready var moving_block: AnimatableBody2D = get_node_or_null("PLACEHOLDERS/Placeholder_MovingBlock")
@onready var gate1_body: StaticBody2D = get_node_or_null("PLACEHOLDERS/Placeholder_Gate1")
@onready var gate2_body: StaticBody2D = get_node_or_null("PLACEHOLDERS/Placeholder_Gate2")
@onready var mini_boss: Area2D = get_node_or_null("PLACEHOLDERS/Placeholder_MiniBoss")
@onready var main_boss: Area2D = get_node_or_null("PLACEHOLDERS/Placeholder_Boss")

const NababHudBarScript = preload("res://scripts/ui/nabab_hud_bar.gd")
const TypewriterDialogueScript = preload("res://scripts/ui/typewriter_dialogue.gd")

var heart_icons: Array = []
var heart_full_tex: Texture2D = null
var heart_empty_tex: Texture2D = null
var nabab_hud_bar: Control = null
var dialogue_ui: CanvasLayer = null
var boss_music: AudioStreamPlayer = null

var has_key: bool = false
var chest_opened: bool = false
var gate1_opened: bool = false
var mini_boss_intro_done: bool = false
var mini_boss_defeated: bool = false
var gate2_opened: bool = false
var boss_defeated: bool = false
var boss_fight_started: bool = false
var boss_phase2_triggered: bool = false
var teleporter_unlocked: bool = false
var current_checkpoint: Vector2 = Vector2(96, 928)
var spike_cooldown: float = 0.0

var lore_spots: Array = []
var teleporter_spots: Array = []
var interact_prompt: Label = null

var torch_world_positions: Array[Vector2] = []
var chest_sprite: AnimatedSprite2D = null

const GAMEPLAY_ZOOM := Vector2(4.3, 4.3)
const RV_SPRITES := "res://assets/sprites/ruin_valley/"

# Tile atlas coordinates in res://assets/tilesets/dungeon_tileset.tres (source 0)
const TILE_FILL := Vector2i(0, 1)
const TILE_TOP_L := Vector2i(1, 1)
const TILE_TOP_M := Vector2i(3, 0)
const TILE_TOP_R := Vector2i(5, 1)
const TILE_WALL_L := Vector2i(1, 2)
const TILE_WALL_R := Vector2i(5, 2)
const TILE_PLAT_L := Vector2i(4, 12)
const TILE_PLAT_M := Vector2i(5, 12)
const TILE_PLAT_R := Vector2i(6, 12)
const TILE_BRIDGE := Vector2i(8, 6)

const BG_BRICK_A := Vector2i(11, 6)
const BG_BRICK_B := Vector2i(12, 6)
const BG_BRICK_C := Vector2i(2, 2)
const BG_PURPLE_A := Vector2i(8, 10)
const BG_PURPLE_B := Vector2i(9, 10)
const BG_BANNER_TOP := Vector2i(8, 1)
const BG_BANNER_BOT := Vector2i(8, 2)
const BG_CHAIN := Vector2i(7, 2)
const BG_CAGE_TOP := Vector2i(7, 4)
const BG_CAGE_BOT := Vector2i(7, 5)

func _ready() -> void:
	_build_world_tiles()
	_build_castle_props()
	_build_animated_lights()
	_decorate_gameplay_objects()
	if Engine.is_editor_hint():
		return

	print("[Level3] Initializing Ruin-Valley-inspired Castle Dungeon (4.3x zoom, zero-flicker lighting)...")
	if camera:
		camera.zoom = GAMEPLAY_ZOOM
		camera.make_current()
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 8.0
		camera.limit_left = -48
		camera.limit_top = 0
		camera.limit_right = 2784
		camera.limit_bottom = 1040

	_setup_hud_hearts()
	_setup_dialogue_and_audio()
	_setup_dead_cells_features()
	_connect_gameplay()
	_update_objective("FIND THE KEY IN THE TOP-LEFT VAULT  |  HOLD TOWARD WALL + SPACE TO CLIMB")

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
	dialogue_ui.start_dialogue(lines)

func _setup_dead_cells_features() -> void:
	lore_spots.clear()
	teleporter_spots.clear()

	# 1. Lore Examinable Tablets (Undertale-style inscriptions inside Dead Cells alcoves)
	lore_spots.append({
		"pos": Vector2(112, 240),
		"lines": [
			{"speaker": "ROYAL INSCRIPTION I", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'By decree of the Obsidian Court: Vanguard Nabab's arm was shattered at the Spire.'"},
			{"speaker": "ROYAL INSCRIPTION I", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'Cast his body into the Sunken Crypt, and seal the Royal Key behind iron.'"}
		]
	})
	lore_spots.append({
		"pos": Vector2(1728, 352),
		"lines": [
			{"speaker": "ROYAL INSCRIPTION II", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'Lord Vaelen forged the Chrono Seal with stolen blood. The Skeleton Guard holds the Skull Gate.'"},
			{"speaker": "ROYAL INSCRIPTION II", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'Only when the Castle Overlord falls will the upper ramparts open.'"}
		]
	})

	# 2. Teleporter Runes (Dead Cells fast-travel loop between Entry Parapet and East Keep)
	teleporter_spots.append({"pos": Vector2(688, 672), "label": "PARAPET RUNE"})
	teleporter_spots.append({"pos": Vector2(2160, 272), "label": "KEEP RUNE"})

	var tex_bg: Texture2D = load(RV_SPRITES + "ts_dungeon_bg.png") if ResourceLoader.exists(RV_SPRITES + "ts_dungeon_bg.png") else null
	for lr in lore_spots:
		var marker := Node2D.new()
		marker.position = lr["pos"]
		marker.z_index = -1
		if tex_bg:
			var at := AtlasTexture.new()
			at.atlas = tex_bg
			at.region = Rect2(0, 144, 32, 48)
			var sp := Sprite2D.new()
			sp.texture = at
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.modulate = Color(1.1, 0.95, 1.3)
			marker.add_child(sp)
		add_child(marker)

	for tp in teleporter_spots:
		var rune := Node2D.new()
		rune.position = tp["pos"]
		rune.z_index = -1
		var gem := ColorRect.new()
		gem.size = Vector2(14, 24)
		gem.position = Vector2(-7, -12)
		gem.color = Color(0.28, 0.92, 1.0, 0.85)
		rune.add_child(gem)
		var ring := ColorRect.new()
		ring.size = Vector2(22, 4)
		ring.position = Vector2(-11, 12)
		ring.color = Color(0.65, 0.35, 1.0, 0.95)
		rune.add_child(ring)
		add_child(rune)

	interact_prompt = Label.new()
	interact_prompt.visible = false
	interact_prompt.z_index = 45
	interact_prompt.add_theme_font_size_override("font_size", 10)
	interact_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 1.0))
	interact_prompt.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 1.0))
	interact_prompt.add_theme_constant_override("shadow_offset_x", 1)
	interact_prompt.add_theme_constant_override("shadow_offset_y", 1)
	add_child(interact_prompt)

func _update_interact_prompt() -> void:
	if not interact_prompt or not player or not is_instance_valid(player):
		return
	for lr in lore_spots:
		if player.global_position.distance_to(lr["pos"]) < 52.0:
			interact_prompt.text = "[E] EXAMINE LORE"
			interact_prompt.position = lr["pos"] + Vector2(-46, -38)
			interact_prompt.visible = true
			return
	for tp in teleporter_spots:
		if player.global_position.distance_to(tp["pos"]) < 54.0:
			interact_prompt.text = "[F] TELEPORT" if teleporter_unlocked else "RUNE LOCKED (REACH KEEP)"
			interact_prompt.position = tp["pos"] + Vector2(-46, -34)
			interact_prompt.visible = true
			return
	interact_prompt.visible = false

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if spike_cooldown > 0.0:
		spike_cooldown -= delta

	var t := Time.get_ticks_msec() * 0.002
	if key_area and is_instance_valid(key_area) and not has_key:
		key_area.position.y = 224.0 + sin(t) * 3.5

	if player and is_instance_valid(player) and not player.get("is_dead"):
		_check_zone_triggers()

	if boss_vbox and boss_vbox.visible and main_boss and is_instance_valid(main_boss):
		var cur_hp: float = float(main_boss.get("current_health"))
		var max_hp: float = float(main_boss.get("max_health"))
		boss_hp_bar.value = cur_hp
		if not boss_phase2_triggered and cur_hp > 0.0 and cur_hp <= max_hp * 0.5:
			boss_phase2_triggered = true
			main_boss.set("move_speed", 88.0)
			main_boss.set("dash_speed", 275.0)
			_play_sfx("boss_telegraph", -3.0)
			_flash_status("* CASTLE OVERLORD: ENOUGH! WITNESS THE ABYSSAL FURY!")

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

	# 1. Primary Player Lantern (Ruin Valley 3-ring warm radius around Nabab)
	if player and is_instance_valid(player):
		var p_center: Vector2 = player.global_position + Vector2(0.0, -18.0)
		positions.append(Vector4(p_center.x, p_center.y, 175.0, 1.0))
		colors.append(Vector4(1.0, 0.88, 0.68, 0.36))

	# 2. Pick top nearest world torches/landmarks within view (+ padding) to fit 16-light GPU uniform budget cleanly
	var view_center := top_left + view_world * 0.5
	var cand_lights: Array = []

	for tpos in torch_world_positions:
		var d2 := tpos.distance_squared_to(view_center)
		if d2 < 360000.0:
			cand_lights.append({"d2": d2, "pos": tpos, "r2": 118.0, "w": 0.82, "col": Vector4(0.75, 0.52, 1.0, 0.28)})

	if key_area and is_instance_valid(key_area) and not has_key:
		cand_lights.append({"d2": key_area.global_position.distance_squared_to(view_center), "pos": key_area.global_position, "r2": 95.0, "w": 0.90, "col": Vector4(1.0, 0.85, 0.35, 0.32)})
	if moving_block and is_instance_valid(moving_block):
		cand_lights.append({"d2": moving_block.global_position.distance_squared_to(view_center), "pos": moving_block.global_position, "r2": 105.0, "w": 0.85, "col": Vector4(0.78, 0.42, 1.0, 0.30)})
	if gate1_body and is_instance_valid(gate1_body) and not gate1_opened:
		cand_lights.append({"d2": gate1_body.global_position.distance_squared_to(view_center), "pos": gate1_body.global_position, "r2": 90.0, "w": 0.72, "col": Vector4(0.35, 0.95, 0.88, 0.26)})
	if gate2_body and is_instance_valid(gate2_body) and not gate2_opened:
		cand_lights.append({"d2": gate2_body.global_position.distance_squared_to(view_center), "pos": gate2_body.global_position, "r2": 90.0, "w": 0.72, "col": Vector4(0.35, 0.95, 0.88, 0.26)})
	if mini_boss and is_instance_valid(mini_boss) and not mini_boss.get("is_dead"):
		cand_lights.append({"d2": mini_boss.global_position.distance_squared_to(view_center), "pos": mini_boss.global_position, "r2": 120.0, "w": 0.78, "col": Vector4(0.82, 0.45, 1.0, 0.30)})
	if main_boss and is_instance_valid(main_boss) and not main_boss.get("is_dead"):
		cand_lights.append({"d2": main_boss.global_position.distance_squared_to(view_center), "pos": main_boss.global_position, "r2": 150.0, "w": 0.86, "col": Vector4(1.0, 0.35, 0.45, 0.34)})
	for tp in teleporter_spots:
		var t_pos: Vector2 = tp["pos"]
		cand_lights.append({"d2": t_pos.distance_squared_to(view_center), "pos": t_pos, "r2": 85.0, "w": 0.78 if teleporter_unlocked else 0.40, "col": Vector4(0.32, 0.92, 1.0, 0.30)})
	for lr in lore_spots:
		var l_pos: Vector2 = lr["pos"]
		cand_lights.append({"d2": l_pos.distance_squared_to(view_center), "pos": l_pos, "r2": 72.0, "w": 0.65, "col": Vector4(0.95, 0.78, 0.35, 0.25)})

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
					_run_boss_dialogue(lr["lines"], func(): pass)
					get_viewport().set_input_as_handled()
					return
		elif event.keycode == KEY_F and teleporter_unlocked and player and is_instance_valid(player) and not player.get("controls_locked"):
			for i in range(teleporter_spots.size()):
				if player.global_position.distance_to(teleporter_spots[i]["pos"]) < 54.0:
					var dest: Vector2 = teleporter_spots[(i + 1) % teleporter_spots.size()]["pos"]
					player.global_position = dest + Vector2(0, 12)
					player.velocity = Vector2.ZERO
					_play_sfx("key_pickup", -4.0)
					_flash_status("TELEPORTED VIA RUNE!")
					get_viewport().set_input_as_handled()
					return
	if boss_defeated and event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_M and ResourceLoader.exists("res://scenes/ui/main_menu.tscn"):
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _check_zone_triggers() -> void:
	var px: float = player.global_position.x
	var py: float = player.global_position.y

	if px > 620.0 and py < 700.0 and current_checkpoint.x < 600.0:
		current_checkpoint = Vector2(688, 688)
		_flash_status("CHECKPOINT REACHED — RIDE DEMONIC BLOCK OR WALL-CLIMB UP")

	if px < 400.0 and py < 280.0 and current_checkpoint.y > 300.0:
		current_checkpoint = Vector2(144, 256)
		_flash_status("CHECKPOINT — GRAB THE ROYAL KEY!")

	if not gate1_opened and gate1_body and is_instance_valid(gate1_body):
		if player.global_position.distance_to(gate1_body.global_position) < 92.0:
			if has_key:
				_open_gate(gate1_body, "GATE 1 UNLOCKED! DEFEAT SKELETON GUARD ON THE RIGHT KEEP")
				gate1_opened = true
				_update_objective("DEFEAT SKELETON GUARD IN EAST KEEP TO UNLOCK GATE 2")
			else:
				_flash_status("LOCKED — FIND THE ROYAL KEY IN THE TOP-LEFT VAULT!")

	if px > 2120.0 and py < 320.0 and current_checkpoint.x < 2000.0:
		current_checkpoint = Vector2(2160, 288)
		teleporter_unlocked = true
		_flash_status("CHECKPOINT & TELEPORTER RUNE ACTIVATED!  |  SKELETON GUARD AHEAD")

	_update_interact_prompt()

	if not mini_boss_intro_done and not mini_boss_defeated and px > 2360.0 and py < 320.0 and mini_boss and is_instance_valid(mini_boss):
		mini_boss_intro_done = true
		mini_boss.set("active", false)
		_run_boss_dialogue([
			{"speaker": "SKELETON GUARD", "voice": "guard", "color": Color(0.75, 0.58, 1.0), "text": "Halt, wanderer! None pass the East Keep without my bones' permission."},
			{"speaker": "SKELETON GUARD", "voice": "guard", "color": Color(0.75, 0.58, 1.0), "text": "En garde! Show me the blade you carry!"}
		], func():
			if mini_boss and is_instance_valid(mini_boss):
				mini_boss.set("active", true)
		)

	if not gate2_opened and gate2_body and is_instance_valid(gate2_body):
		if player.global_position.distance_to(gate2_body.global_position) < 92.0:
			_flash_status("SEALED BY SKULL GATE — DEFEAT SKELETON GUARD ABOVE!")

	if not boss_fight_started and not boss_defeated and px < 1850.0 and px > 820.0 and py > 720.0:
		boss_fight_started = true
		_crossfade_to_boss_music()
		_run_boss_dialogue([
			{"speaker": "CASTLE OVERLORD", "voice": "overlord", "color": Color(1.0, 0.38, 0.58), "text": "So... the forsaken shadow climbs even into my Sunken Colosseum."},
			{"speaker": "CASTLE OVERLORD", "voice": "overlord", "color": Color(1.0, 0.38, 0.58), "text": "Your timelines, your defiance—they end beneath my crown."},
			{"speaker": "CASTLE OVERLORD", "voice": "overlord", "color": Color(1.0, 0.38, 0.58), "text": "Draw your steel, Nabab. Let us see what your soul is worth!"}
		], func():
			if main_boss and is_instance_valid(main_boss):
				main_boss.set("active", true)
			if boss_vbox and boss_hp_bar and boss_label:
				boss_label.text = "CASTLE OVERLORD [BOSS]"
				boss_hp_bar.max_value = main_boss.get("max_health")
				boss_hp_bar.value = main_boss.get("current_health")
				boss_vbox.visible = true
			_update_objective("DEFEAT THE CASTLE OVERLORD!")
			_flash_status("BOSS FIGHT STARTED! USE TIERS & WALL-JUMPS TO DODGE!")
		)

func _connect_gameplay() -> void:
	if player and player.has_signal("health_changed"):
		player.health_changed.connect(_on_player_health_changed)
	if player and player.has_signal("player_died"):
		player.player_died.connect(_on_player_died)

	if key_area:
		key_area.body_entered.connect(_on_key_body_entered)
	if secret_chest:
		secret_chest.body_entered.connect(_on_chest_body_entered)

	for sp_name in ["Placeholder_Spikes_1", "Placeholder_CeilingSpikes", "Placeholder_Spikes_Trench"]:
		var sp := get_node_or_null("PLACEHOLDERS/" + sp_name) as Area2D
		if sp:
			sp.body_entered.connect(_on_spike_body_entered)

	if mini_boss and mini_boss.has_signal("defeated"):
		mini_boss.defeated.connect(_on_mini_boss_defeated)
	if main_boss:
		main_boss.set("active", false)
		if main_boss.has_signal("defeated"):
			main_boss.defeated.connect(_on_main_boss_defeated)

func _on_key_body_entered(body: Node) -> void:
	if has_key or not body or not body.is_in_group("player"):
		return
	has_key = true
	_play_sfx("key_pickup", -3.0)
	_flash_status("ROYAL KEY COLLECTED! HEAD RIGHT ACROSS THE SKY BRIDGES")
	_update_objective("CROSS THE SKY BRIDGES & UNLOCK PYRAMID GATE 1")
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
		body.bonus_attack_damage = 10.0
	_flash_status("SCROLL OF BRUTALITY! +1 HEART & +10 SWORD DAMAGE (45 DMG)")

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
	if not gate2_opened and gate2_body and is_instance_valid(gate2_body):
		gate2_opened = true
		_open_gate(gate2_body, "SKELETON GUARD DEFEATED! SKULL GATE OPEN BELOW")
	_update_objective("DESCEND THE TRENCH INTO THE SUNKEN BOSS COLOSSEUM")

func _on_main_boss_defeated(_node: Node) -> void:
	boss_defeated = true
	if boss_vbox:
		boss_vbox.visible = false
	if boss_music and boss_music.playing:
		var tw := create_tween()
		tw.tween_property(boss_music, "volume_db", -40.0, 1.2)
		tw.finished.connect(boss_music.stop)
	_run_boss_dialogue([
		{"speaker": "CASTLE OVERLORD", "voice": "overlord", "color": Color(1.0, 0.38, 0.58), "text": "Impossible... a lone shadow broke the throne of obsidian..."},
		{"speaker": "CASTLE OVERLORD", "voice": "overlord", "color": Color(1.0, 0.38, 0.58), "text": "The castle yields to you, Nabab. Claim your dawn."}
	], func():
		_update_objective("VICTORY! CASTLE DUNGEON CLEARED  (PRESS [R] TO REPLAY | [M] MAIN MENU)")
		_flash_status("VICTORY! YOU CONQUERED THE CASTLE OVERLORD!")
	)

func _on_player_died() -> void:
	_flash_status("NABAB FELL... RESPAWNING LEVEL IN 2 SECONDS")
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()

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
	# Replace placeholder nodes with crisp Ruin Valley sprites (safe in both editor preview & runtime)
	var sp1 := get_node_or_null("PLACEHOLDERS/Placeholder_Spikes_1")
	_set_repeating_spike_sprite(sp1, RV_SPRITES + "spike_up.png", 320.0)

	var sp_ceil := get_node_or_null("PLACEHOLDERS/Placeholder_CeilingSpikes")
	_set_repeating_spike_sprite(sp_ceil, RV_SPRITES + "spike_down.png", 128.0)

	var sp_trench := get_node_or_null("PLACEHOLDERS/Placeholder_Spikes_Trench")
	_set_repeating_spike_sprite(sp_trench, RV_SPRITES + "spike_up.png", 64.0)

	if moving_block and ResourceLoader.exists(RV_SPRITES + "sp_demonic_block.png"):
		if not moving_block.get_node_or_null("Sprite2D"):
			var ms := Sprite2D.new()
			ms.name = "Sprite2D"
			ms.texture = load(RV_SPRITES + "sp_demonic_block.png")
			ms.scale = Vector2(0.8, 0.8)
			ms.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			moving_block.add_child(ms)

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
		_set_gate_sprite(gate1_body, RV_SPRITES + "sp_gate.png", Vector2(1.85, 1.12))

	if gate2_body and ResourceLoader.exists(RV_SPRITES + "sp_boss_gate.png"):
		_set_gate_sprite(gate2_body, RV_SPRITES + "sp_boss_gate.png", Vector2(1.6, 1.25))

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

	bg_tiles.clear()
	fg_tiles.clear()

	# === 1. COHESIVE ENCLOSING INTERIOR WALLS (BG_Tiles — Ruin Valley purple-and-black brick palette) ===
	_fill_bg_rect(0, 0, 178, 64, BG_PURPLE_A)

	# Key Vault purple masonry interior
	_fill_bg_rect(5, 6, 43, 15, BG_PURPLE_B)
	_place_gothic_window(11, 7)
	_place_gothic_window(22, 7)
	_place_gothic_window(33, 7)
	_place_banner(17, 7)
	_place_banner(28, 7)

	# Entry Hall windows & banners
	_place_gothic_window(10, 48)
	_place_gothic_window(20, 48)
	_place_banner(15, 49)

	# Outdoor upper-sky parapet windows
	for wx in [52, 66, 80, 112, 142, 156]:
		_place_gothic_window(wx, 7)

	# Monumental Sunken Boss Colosseum interior (purple-and-black royal hall)
	_fill_bg_rect(50, 37, 121, 57, BG_PURPLE_A)
	for wx in [59, 72, 99, 112]:
		_place_gothic_window(wx, 43)
	for cx in [66, 79, 92, 105]:
		_place_hanging_cage(cx, 37)
	for bx in [54, 69, 102, 116]:
		_place_banner(bx, 39)

	# === 2. FOREGROUND SOLID ARCHITECTURE (FG_Tiles, 16x16 grid) ===
	# Sealed perimeter
	_fill_solid_box(-4, -3, -1, 64)
	_fill_solid_box(-4, -3, 178, 0)

	# Zone 1: Entry Hall ground, multi-tier one-way scaffolds & 5-tier staircase
	_fill_solid_box(0, 58, 48, 64)
	_place_platform(7, 54, 6)
	_place_platform(14, 50, 5)
	_fill_solid_box(20, 55, 24, 57)
	_fill_solid_box(25, 52, 29, 57)
	_fill_solid_box(30, 49, 34, 57)
	_fill_solid_box(35, 46, 39, 57)
	_fill_solid_box(40, 43, 48, 57)

	# Zone 2: Recessed Spike Pit & staggered climbing platforms up to Vault
	_fill_solid_box(6, 45, 28, 46)
	_place_platform(2, 37, 6)
	_place_platform(10, 33, 5)
	_place_platform(2, 29, 6)
	_place_platform(10, 25, 5)
	_place_platform(2, 21, 6)
	_place_platform(8, 17, 5)

	# Zone 3: Top-Left Royal Key Vault (entry on left y=11..15)
	_fill_solid_box(4, 5, 44, 5)
	_fill_solid_box(4, 6, 4, 10)
	_fill_solid_box(5, 16, 44, 16)

	# Zone 4: Sky Bridges leading to Central Pyramid
	_place_platform(47, 20, 8)
	_place_bridge(58, 24, 9)

	# Zone 5: Central Stepped Pyramid & SEALED Gate 1 Archway (prevents jumping over Gate 1!)
	_fill_solid_box(50, 34, 120, 36)   # Colosseum roof
	_fill_solid_box(70, 27, 75, 33)
	_fill_solid_box(76, 23, 81, 33)
	_fill_solid_box(82, 19, 87, 33)
	_fill_solid_box(88, 16, 93, 33)
	_fill_solid_box(94, 15, 101, 33)  # Apex plaza
	_fill_solid_box(96, 1, 100, 10)   # Gate 1 stone archway header down to y=176 (Gate 1 sits y=168..240)
	_fill_solid_box(102, 18, 107, 33)
	_fill_solid_box(108, 22, 113, 33)
	_fill_solid_box(114, 26, 119, 33)
	_fill_solid_box(120, 30, 124, 33)
	_place_bridge(125, 22, 9)         # Wood bridge onto Mini-Boss Keep (x=125..133)

	# Zone 6: Elevated Right Fortress & Mini-Boss Keep (x=134..172)
	_fill_solid_box(134, 18, 172, 64)
	_fill_solid_box(173, 0, 176, 64)

	# Zone 7: Wide Open Trench Descent & SEALED Gate 2 Archway (zero tight chimney snags!)
	_place_platform(126, 29, 7)
	_place_platform(125, 39, 7)
	_fill_solid_box(121, 34, 124, 46)  # Gate 2 archway ceiling lintel down to y=752 (Gate 2 sits y=736..816!)
	_fill_solid_box(122, 51, 133, 64)  # Landing platform

	# Zone 8: Monumental Sunken Boss Colosseum (x=49..121, wide gentle descending stairs from Gate 2!)
	_fill_solid_box(48, 36, 49, 57)   # Dividing wall separating Entry Hall & Arena
	_fill_solid_box(49, 58, 122, 64)  # Arena floor
	_fill_solid_box(117, 52, 121, 64) # Gentle Gate 2 entry step 1 (drop 16px)
	_fill_solid_box(112, 54, 116, 64) # Gentle Gate 2 entry step 2 (drop 32px)
	_fill_solid_box(107, 56, 111, 64) # Gentle Gate 2 entry step 3 (drop 32px to y=58 floor!)
	_fill_solid_box(50, 54, 57, 57)   # Left combat tier 1
	_fill_solid_box(50, 50, 53, 53)   # Left combat tier 2
	_place_platform(58, 53, 7)        # Dead Cells jump-through dodge tier L
	_place_platform(96, 53, 7)        # Dead Cells jump-through dodge tier R

func _build_castle_props() -> void:
	if not props_node:
		return
	for c in props_node.get_children():
		c.queue_free()

	var tex_rv_bg: Texture2D = load(RV_SPRITES + "ts_dungeon_bg.png")
	var tex_rv_fg: Texture2D = load(RV_SPRITES + "ts_dungeon_fg.png")

	# Authentic Ruin Valley purple-and-black wall details (no awkward pillars beside Gate 1!)
	if tex_rv_bg:
		# Entry Hall: purple dungeon door, purple banner & iron chain
		_add_prop(tex_rv_bg, Rect2(80, 64, 48, 80), Vector2(72, 888))
		_add_prop(tex_rv_bg, Rect2(112, 144, 64, 96), Vector2(248, 840))
		_add_prop(tex_rv_bg, Rect2(224, 144, 96, 80), Vector2(360, 888))

		# Key Vault: purple banner, prison cell gate, demon stone relief
		_add_prop(tex_rv_bg, Rect2(192, 64, 128, 80), Vector2(176, 216))
		_add_prop(tex_rv_bg, Rect2(64, 144, 48, 80), Vector2(320, 176))
		_add_prop(tex_rv_bg, Rect2(112, 144, 64, 96), Vector2(464, 176))

		# Mini-Boss Keep: prison arch, purple barrels, banners & chains
		_add_prop(tex_rv_bg, Rect2(192, 64, 128, 80), Vector2(2240, 248))
		_add_prop(tex_rv_bg, Rect2(112, 144, 64, 96), Vector2(2420, 210))
		_add_prop(tex_rv_bg, Rect2(224, 144, 96, 80), Vector2(2624, 248))

		# Boss Colosseum: monumental symmetrical demon heads, purple banners & arched prison cells
		_add_prop(tex_rv_bg, Rect2(192, 64, 128, 80), Vector2(1040, 888))
		_add_prop(tex_rv_bg, Rect2(64, 144, 48, 80), Vector2(1376, 760), Vector2(1.35, 1.35))
		_add_prop(tex_rv_bg, Rect2(112, 144, 64, 96), Vector2(1248, 840))
		_add_prop(tex_rv_bg, Rect2(112, 144, 64, 96), Vector2(1504, 840))
		_add_prop(tex_rv_bg, Rect2(192, 64, 128, 80), Vector2(1680, 888))

	if tex_rv_fg:
		# Purple tattered banners flanking the Colosseum upper walls & Keep
		_add_prop(tex_rv_fg, Rect2(0, 64, 32, 64), Vector2(944, 720))
		_add_prop(tex_rv_fg, Rect2(0, 64, 32, 64), Vector2(1808, 720))
		_add_prop(tex_rv_fg, Rect2(32, 64, 32, 64), Vector2(1568, 120))

func _build_animated_lights() -> void:
	if not lights_node:
		return
	for c in lights_node.get_children():
		c.queue_free()
	torch_world_positions.clear()

	if not ResourceLoader.exists(RV_SPRITES + "sp_torch.png"):
		return
	var torch_frames := _make_strip_frames("burn", RV_SPRITES + "sp_torch.png", 8, 9.0, true)

	# Authentic Ruin Valley purple wall torches (no PointLight2D flicker; unified shader illuminates smoothly around each!)
	for pos in [
		Vector2(96, 856), Vector2(256, 856), Vector2(530, 720), Vector2(688, 636),
		Vector2(96, 520), Vector2(192, 360), Vector2(144, 184), Vector2(360, 184),
		Vector2(544, 184), Vector2(1248, 308), Vector2(1536, 178), Vector2(1600, 178),
		Vector2(2160, 226), Vector2(2490, 226), Vector2(1992, 764),
		Vector2(1024, 832), Vector2(1264, 832), Vector2(1488, 832), Vector2(1728, 832)
	]:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = torch_frames
		s.animation = "burn"
		s.play("burn")
		s.position = pos
		s.scale = Vector2(0.85, 0.85)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lights_node.add_child(s)
		torch_world_positions.append(pos + Vector2(0.0, -8.0))

func _add_prop(tex: Texture2D, rect: Rect2, pos: Vector2, prop_scale: Vector2 = Vector2.ONE) -> void:
	if not tex:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = rect
	var sp := Sprite2D.new()
	sp.texture = at
	sp.position = pos
	sp.scale = prop_scale
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	props_node.add_child(sp)

func _fill_solid_box(x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var tile := TILE_FILL
			if y == y0:
				if x == x0:
					tile = TILE_TOP_L
				elif x == x1:
					tile = TILE_TOP_R
				else:
					tile = TILE_TOP_M
			elif x == x0:
				tile = TILE_WALL_L
			elif x == x1:
				tile = TILE_WALL_R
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
		fg_tiles.set_cell(Vector2i(x0 + i, y), 0, TILE_BRIDGE)

func _fill_bg_rect(x0: int, y0: int, x1: int, y1: int, base_tile: Vector2i) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var t := base_tile
			if (x + y) % 3 == 0 and base_tile == BG_BRICK_A:
				t = BG_BRICK_B
			elif (x + y) % 3 == 0 and base_tile == BG_PURPLE_A:
				t = BG_PURPLE_B
			bg_tiles.set_cell(Vector2i(x, y), 0, t)

func _place_gothic_window(x0: int, y0: int) -> void:
	for r in range(6):
		for c in range(3):
			bg_tiles.set_cell(Vector2i(x0 + c, y0 + r), 0, Vector2i(1 + c, 7 + r))

func _place_banner(x: int, y: int) -> void:
	bg_tiles.set_cell(Vector2i(x, y), 0, BG_BANNER_TOP)
	bg_tiles.set_cell(Vector2i(x, y + 1), 0, BG_BANNER_BOT)

func _place_hanging_cage(x: int, y: int) -> void:
	bg_tiles.set_cell(Vector2i(x, y), 0, BG_CHAIN)
	bg_tiles.set_cell(Vector2i(x, y + 1), 0, BG_CHAIN)
	bg_tiles.set_cell(Vector2i(x, y + 2), 0, BG_CAGE_TOP)
	bg_tiles.set_cell(Vector2i(x, y + 3), 0, BG_CAGE_BOT)

func _setup_hud_hearts() -> void:
	var hud_root := get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE") as Control
	if hud_root:
		nabab_hud_bar = NababHudBarScript.attach_to_hud(hud_root, Vector2(22.0, 16.0), Vector2(8.5, 8.0))
		if nabab_hud_bar and player and "current_health" in player and "MAX_HEALTH" in player:
			nabab_hud_bar.set_health(player.current_health, player.MAX_HEALTH)

func _on_player_health_changed(new_hp: float, max_hp: float) -> void:
	if nabab_hud_bar:
		nabab_hud_bar.set_health(new_hp, max_hp)
