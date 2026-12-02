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
var current_checkpoint: Vector2 = Vector2(96, 900)
var spike_cooldown: float = 0.0

var lore_spots: Array = []
var teleporter_spots: Array = []
var interact_prompt: Label = null

var torch_world_positions: Array[Vector2] = []
var chest_sprite: AnimatedSprite2D = null

const GAMEPLAY_ZOOM := Vector2(4.5, 4.5)
const RV_SPRITES := "res://assets/sprites/ruin_valley/"
const GP_SPRITES := "res://assets/sprites/gothic_pack/"
const FC_SPRITES := "res://assets/sprites/fallen_crown/"

# Tile atlas coordinates in res://assets/tilesets/fallen_crown_tileset.tres (source 0)
const TILE_FILL := Vector2i(3, 0)
const TILE_TOP_L := Vector2i(0, 0)
const TILE_TOP_M := Vector2i(1, 0)
const TILE_TOP_R := Vector2i(2, 0)
const TILE_WALL_L := Vector2i(4, 0)
const TILE_WALL_R := Vector2i(6, 0)
const TILE_PLAT_L := Vector2i(7, 0)
const TILE_PLAT_M := Vector2i(7, 0)
const TILE_PLAT_R := Vector2i(7, 0)
const TILE_BRIDGE := Vector2i(7, 0)

const BG_BATTLEMENT_L := Vector2i(0, 1)
const BG_BATTLEMENT_R := Vector2i(1, 1)
const BG_BANNER := Vector2i(2, 1)
const BG_RUNE_STONE := Vector2i(3, 1)

func _ready() -> void:
	_build_world_tiles()
	_build_castle_props()
	_build_animated_lights()
	_decorate_gameplay_objects()
	if Engine.is_editor_hint():
		return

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

	# 1. Lore Examinable Spots (Direct from The Fallen Crown!)
	lore_spots.append({
		"pos": Vector2(208, 904),
		"lines": [
			{"speaker": "THE RAVEN", "voice": "narrator", "color": Color(0.95, 0.92, 0.55), "text": "The raven tilts its head as its gaze turns to you."},
			{"speaker": "THE RAVEN", "voice": "narrator", "color": Color(0.95, 0.92, 0.55), "text": "Almost as if it has something to say..."},
			{"speaker": "THE RAVEN", "voice": "narrator", "color": Color(0.95, 0.92, 0.55), "text": "('In the distant land of Ravensfall, some say death itself guards the tower.')"}
		]
	})
	lore_spots.append({
		"pos": Vector2(416, 248),
		"lines": [
			{"speaker": "ROYAL VAULT INSCRIPTION II", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'The Royal Key unlocks the East Keep Ramparts. Within waits the Abyssal Winged Demon.'"},
			{"speaker": "ROYAL VAULT INSCRIPTION II", "voice": "narrator", "color": Color(1.0, 0.85, 0.45), "text": "'Beyond the Keep lies the Grand Colosseum... and the Dread Nightmare itself.'"}
		]
	})

	# 2. Teleporter Runes (Dead Cells fast-travel loop across the 4 major wings)
	teleporter_spots.append({"pos": Vector2(640, 904), "label": "NAVE RUNE"})
	teleporter_spots.append({"pos": Vector2(2048, 232), "label": "RAMPARTS RUNE"})
	teleporter_spots.append({"pos": Vector2(2368, 392), "label": "KEEP RUNE"})
	teleporter_spots.append({"pos": Vector2(3088, 904), "label": "COLOSSEUM RUNE"})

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

	# 1. Primary Player Lantern (clear radius around Nabab)
	if player and is_instance_valid(player):
		var p_center: Vector2 = player.global_position + Vector2(0.0, -18.0)
		positions.append(Vector4(p_center.x, p_center.y, 240.0, 1.0))
		colors.append(Vector4(1.0, 0.92, 0.78, 0.48))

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

	if px < 620.0 and py < 280.0 and current_checkpoint.y > 300.0:
		current_checkpoint = Vector2(544, 240)
		_flash_status("CHECKPOINT — ROYAL VAULT REACHED!")

	if not gate1_opened and gate1_body and is_instance_valid(gate1_body):
		if player.global_position.distance_to(gate1_body.global_position) < 92.0:
			if has_key:
				_open_gate(gate1_body, "GATE 1 UNLOCKED! ENTER THE EAST KEEP SANCTUM")
				gate1_opened = true
				_update_objective("DEFEAT THE ABYSSAL DEMON IN EAST KEEP TO UNLOCK GATE 2")
			else:
				_flash_status("LOCKED — FIND THE ROYAL KEY IN THE TOP-LEFT VAULT!")

	if px > 2320.0 and py < 450.0 and current_checkpoint.x < 2200.0:
		current_checkpoint = Vector2(2368, 392)
		teleporter_unlocked = true
		_flash_status("CHECKPOINT & TELEPORTER RUNES ACTIVATED!  |  ABYSSAL DEMON AHEAD")

	_update_interact_prompt()

	if not mini_boss_intro_done and not mini_boss_defeated and px > 2480.0 and py < 450.0 and mini_boss and is_instance_valid(mini_boss):
		mini_boss_intro_done = true
		mini_boss.set("active", false)
		_run_boss_dialogue([
			{"speaker": "ABYSSAL DEMON", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "Mortal shadow... you dare climb the Belfry into my Sanctum?"},
			{"speaker": "ABYSSAL DEMON", "voice": "guard", "color": Color(0.45, 0.85, 1.0), "text": "Taste blue hellfire! None reach the Nightmare's Colosseum!"}
		], func():
			if mini_boss and is_instance_valid(mini_boss):
				mini_boss.set("active", true)
		)

	if not gate2_opened and gate2_body and is_instance_valid(gate2_body):
		if player.global_position.distance_to(gate2_body.global_position) < 92.0:
			_flash_status("SEALED BY SKULL GATE — DEFEAT THE ABYSSAL DEMON!")

	if not boss_fight_started and not boss_defeated and px > 3160.0 and py > 760.0:
		boss_fight_started = true
		_crossfade_to_boss_music()
		_run_boss_dialogue([
			{"speaker": "THE DREAD NIGHTMARE", "voice": "overlord", "color": Color(0.35, 0.85, 1.0), "text": "So... the forsaken blade enters the Grand Cathedral Colosseum."},
			{"speaker": "THE DREAD NIGHTMARE", "voice": "overlord", "color": Color(0.35, 0.85, 1.0), "text": "My blue flames have burned a thousand knights to ash."},
			{"speaker": "THE DREAD NIGHTMARE", "voice": "overlord", "color": Color(0.35, 0.85, 1.0), "text": "Draw your steel, Nabab. Outrun the Nightmare if you can!"}
		], func():
			if main_boss and is_instance_valid(main_boss):
				main_boss.set("active", true)
			if boss_vbox and boss_hp_bar and boss_label:
				boss_label.text = "THE DREAD NIGHTMARE [BOSS]"
				boss_hp_bar.max_value = main_boss.get("max_health")
				boss_hp_bar.value = main_boss.get("current_health")
				boss_vbox.visible = true
			_update_objective("DEFEAT THE DREAD NIGHTMARE!")
			_flash_status("BOSS FIGHT STARTED! USE BALCONIES & DASH TO DODGE!")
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
		_open_gate(gate2_body, "ABYSSAL DEMON SLAIN! COLOSSEUM GATE OPEN!")
	_update_objective("DESCEND THE GRAND STAIRS INTO THE BOSS COLOSSEUM")

func _on_main_boss_defeated(_node: Node) -> void:
	boss_defeated = true
	if boss_vbox:
		boss_vbox.visible = false
	if boss_music and boss_music.playing:
		var tw := create_tween()
		tw.tween_property(boss_music, "volume_db", -40.0, 1.2)
		tw.finished.connect(boss_music.stop)
	_run_boss_dialogue([
		{"speaker": "THE DREAD NIGHTMARE", "voice": "overlord", "color": Color(0.35, 0.85, 1.0), "text": "Impossible... the blue flames extinguished by a lone shadow..."},
		{"speaker": "THE DREAD NIGHTMARE", "voice": "overlord", "color": Color(0.35, 0.85, 1.0), "text": "The Cathedral yields to you, Nabab. Ride toward the dawn."}
	], func():
		_update_objective("VICTORY! ACT 1 CATHEDRAL CLEARED  (PRESS [R] TO REPLAY | [M] MAIN MENU)")
		_flash_status("VICTORY! YOU CONQUERED THE DREAD NIGHTMARE!")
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

	# === 1. RAVENSFALL BROKEN BATTLEMENTS & BANNERS (BG_Tiles, transparent over sky!) ===
	# Zone 1 & 2: Ravensfall Moonlit Bridge battlements along y=57
	for bx in [4, 8, 12, 16, 22, 26, 30, 40, 44, 50, 58, 62, 70, 74, 80]:
		_place_battlement(bx, 57)
	for flx in [2, 20, 36, 48, 68]:
		_place_banner(flx, 57)
	# Rune stone pedestal for The Raven at x=13 (pos 208, 904)
	bg_tiles.set_cell(Vector2i(13, 57), 0, BG_RUNE_STONE)

	# Upper Sky Ramparts & Vault battlements
	for bx in [22, 26, 30, 34, 44, 58, 72, 76, 112, 116, 136, 140]:
		_place_battlement(bx, 15 if bx in [58, 112, 116] else 16)
	_place_banner(24, 16)
	_place_banner(114, 14)

	# East Keep Sanctum battlements
	for bx in [150, 156, 164, 172, 180]:
		_place_battlement(bx, 25)
	_place_banner(154, 25)
	_place_banner(176, 25)

	# Boss Colosseum battlements
	for bx in [198, 204, 212, 220, 228, 234]:
		_place_battlement(bx, 57)
	for flx in [196, 216, 232]:
		_place_banner(flx, 57)

	# === 2. FOREGROUND SOLID ARCHITECTURE (FG_Tiles, 16x16 Fallen Crown stones) ===
	# Sealed perimeter
	_fill_solid_box(-4, -3, -1, 70)
	_fill_solid_box(-4, -3, 244, 0)
	_fill_solid_box(240, 0, 244, 70)
	_fill_solid_box(0, 66, 240, 70)

	# ZONE 1: Sunken Entrance Crypt (x=0..38)
	_fill_solid_box(0, 58, 38, 65)
	_place_platform(24, 55, 6)
	_place_platform(32, 52, 6)

	# ZONE 2: Twin-Tier Combat Nave (x=38..84, modeled on Dead Cells CastleCombat5)
	_fill_solid_box(38, 58, 84, 65)
	_fill_solid_box(56, 54, 68, 57)   # Raised central dais
	_place_platform(42, 48, 14)        # Mid-left combat lane (drop-through)
	_place_platform(64, 48, 18)        # Mid-right combat lane (drop-through)
	_place_platform(46, 41, 16)        # Upper-left rafters
	_place_platform(68, 41, 14)        # Upper-right rafters
	# Supporting stone columns
	_fill_solid_box(42, 49, 43, 57)
	_fill_solid_box(80, 49, 81, 57)

	# ZONE 3: Wall-Jump Belfry Shaft (x=84..98, modeled on Dead Cells NeedWallJump1)
	_fill_solid_box(84, 18, 85, 48)   # Left shaft wall (open bottom y=49..57 & top y=10..17)
	_fill_solid_box(97, 18, 98, 49)   # Right shaft wall (open bottom y=50..57 to Spike Gauntlet)
	_fill_solid_box(84, 58, 98, 65)   # Shaft floor
	_place_platform(86, 50, 4)
	_place_platform(92, 44, 4)
	_place_platform(86, 38, 4)
	_place_platform(92, 32, 4)
	_place_platform(86, 26, 4)
	_place_platform(92, 20, 4)
	_fill_solid_box(86, 15, 92, 17)   # Belfry summit landing

	# ZONE 4: Upper Sky Ramparts & Royal Key Vault (x=20..146, modeled on Outside1)
	_fill_solid_box(70, 16, 80, 18)   # Parapet 1
	_fill_solid_box(56, 15, 64, 18)   # Parapet 2
	_fill_solid_box(42, 16, 50, 18)   # Parapet 3
	# Royal Key Vault (x=20..38)
	_fill_solid_box(20, 6, 38, 7)     # Vault roof
	_fill_solid_box(20, 8, 21, 16)    # Vault left wall
	_fill_solid_box(20, 17, 38, 19)   # Vault floor
	# East Sky Bridges & Gate 1 Archway
	_place_bridge(99, 16, 10)
	_fill_solid_box(110, 15, 122, 19) # Watchtower
	_place_bridge(123, 16, 10)
	_fill_solid_box(134, 1, 138, 8)   # Gate 1 ceiling lintel (Gate 1 sits y=128..256)
	_fill_solid_box(133, 16, 146, 22) # Gate 1 floor & Keep entry

	# ZONE 5: Lower Sunken Spike Gauntlet (x=98..146, alternate lower route)
	_fill_solid_box(98, 58, 103, 65)
	_fill_solid_box(104, 62, 116, 65) # Spike Pit 1 floor
	_fill_solid_box(117, 58, 121, 65) # Mid island
	_fill_solid_box(122, 62, 134, 65) # Spike Pit 2 floor
	_fill_solid_box(135, 58, 146, 65) # East ascent base
	_place_platform(106, 55, 4)
	_place_platform(112, 53, 4)
	_place_platform(124, 55, 4)
	_place_platform(130, 53, 4)
	# Stepped climb up to East Keep (x=138..146)
	_place_platform(139, 53, 5)
	_place_platform(134, 48, 5)
	_place_platform(139, 43, 5)
	_place_platform(134, 38, 5)
	_place_platform(139, 33, 5)
	_place_platform(134, 28, 5)

	# ZONE 6: East Keep — Mini-Boss Sanctum (x=146..190, modeled on CastleCombat12)
	_fill_solid_box(146, 26, 190, 65) # Sanctum solid floor
	_fill_solid_box(146, 1, 190, 7)   # Sanctum vaulted roof
	_place_platform(152, 20, 8)       # Left sanctum perch
	_place_platform(176, 20, 8)       # Right sanctum perch
	_fill_solid_box(186, 8, 190, 17)  # Gate 2 archway lintel (Gate 2 sits y=272..416)

	# ZONE 7: Grand Cathedral Colosseum (x=190..240, modeled on BossBeholder)
	# Grand descent stairs from Keep (y=26) down to Colosseum floor (y=58)
	_fill_solid_box(190, 32, 193, 65)
	_place_platform(190, 30, 4)
	_place_platform(194, 36, 4)
	_place_platform(190, 42, 4)
	_place_platform(194, 48, 4)
	_place_platform(190, 54, 4)
	# Colosseum floor & dodge balconies
	_fill_solid_box(194, 58, 240, 65)
	_fill_solid_box(194, 20, 240, 26) # High vaulted ceiling
	_place_platform(198, 51, 8)       # Left dodge balcony
	_place_platform(226, 51, 8)       # Right dodge balcony
	_place_platform(211, 46, 10)      # Center aerial bridge

func _build_castle_props() -> void:
	if not props_node:
		return
	for c in props_node.get_children():
		c.queue_free()

	var tex_bridge_sky: Texture2D = load(FC_SPRITES + "fc_sky_bridge.png") if ResourceLoader.exists(FC_SPRITES + "fc_sky_bridge.png") else null
	var tex_castle_sky: Texture2D = load(FC_SPRITES + "fc_sky_castle.png") if ResourceLoader.exists(FC_SPRITES + "fc_sky_castle.png") else null

	# Tile the authentic Ravensfall moonlit sky, mist, distant ruins, and backlit Gothic Castle across the ENTIRE 3840x1120 map (zero gaps!)
	if tex_bridge_sky:
		var x_cols := [340, 1020, 1700, 2380, 3060, 3740]
		for i in range(x_cols.size()):
			var bx: int = x_cols[i]
			var flip: bool = (i % 2 == 1)
			# Upper Sky Ramparts horizon (y = 32..256)
			_add_prop(tex_bridge_sky, Rect2(0, 0, 340, 112), Vector2(bx, 144), Vector2(2.0, 2.0), flip)
			# Seamless middle sky/cloud bands filling y = 256..704 with zero gap
			for my in [328, 472, 616]:
				_add_prop(tex_bridge_sky, Rect2(0, 0, 340, 72), Vector2(bx, my), Vector2(2.0, 2.0), flip)
			# Lower Ravensfall Bridge & Boss Colosseum horizon (y = 704..928)
			_add_prop(tex_bridge_sky, Rect2(0, 0, 340, 112), Vector2(bx, 816), Vector2(2.0, 2.0), flip)

	if tex_castle_sky:
		# Giant backlit Gothic Castle silhouettes at Castle Approach, East Keep, and Boss Colosseum
		_add_prop(tex_castle_sky, Rect2(0, 0, 160, 112), Vector2(880, 816), Vector2(2.0, 2.0))
		_add_prop(tex_castle_sky, Rect2(0, 0, 160, 112), Vector2(2720, 304), Vector2(2.0, 2.0))
		_add_prop(tex_castle_sky, Rect2(0, 0, 160, 112), Vector2(3440, 816), Vector2(2.2, 2.2))

func _build_animated_lights() -> void:
	if not lights_node:
		return
	for c in lights_node.get_children():
		c.queue_free()
	torch_world_positions.clear()

	if not ResourceLoader.exists(RV_SPRITES + "sp_torch.png"):
		return
	var torch_frames := _make_strip_frames("burn", RV_SPRITES + "sp_torch.png", 8, 9.0, true)

	for pos in [
		Vector2(96, 872), Vector2(288, 872), Vector2(544, 872), Vector2(768, 872),
		Vector2(992, 800), Vector2(1184, 712), Vector2(896, 592),
		Vector2(1456, 720), Vector2(1456, 480), Vector2(1440, 216),
		Vector2(448, 224), Vector2(960, 200), Vector2(1856, 200), Vector2(2112, 200),
		Vector2(1824, 840), Vector2(2144, 840),
		Vector2(2464, 360), Vector2(2720, 360), Vector2(2928, 360),
		Vector2(3168, 872), Vector2(3392, 872), Vector2(3584, 872), Vector2(3760, 872)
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

func _add_prop(tex: Texture2D, rect: Rect2, pos: Vector2, prop_scale: Vector2 = Vector2.ONE, flip_x: bool = false) -> void:
	if not tex:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = rect
	var sp := Sprite2D.new()
	sp.texture = at
	sp.position = pos
	sp.scale = prop_scale
	sp.flip_h = flip_x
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

func _fill_bg_rect(_x0: int, _y0: int, _x1: int, _y1: int, _base_tile: Vector2i) -> void:
	pass

func _place_battlement(x0: int, y0: int) -> void:
	bg_tiles.set_cell(Vector2i(x0, y0), 0, BG_BATTLEMENT_L)
	bg_tiles.set_cell(Vector2i(x0 + 1, y0), 0, BG_BATTLEMENT_R)

func _place_banner(x: int, y: int) -> void:
	bg_tiles.set_cell(Vector2i(x, y), 0, BG_BANNER)

func _setup_hud_hearts() -> void:
	var hud_root := get_node_or_null("CANVASSES/Canvas/HUDSYSTEMPROTOTYPE") as Control
	if hud_root:
		nabab_hud_bar = NababHudBarScript.attach_to_hud(hud_root, Vector2(22.0, 16.0), Vector2(8.5, 8.0))
		if nabab_hud_bar and player and "current_health" in player and "MAX_HEALTH" in player:
			nabab_hud_bar.set_health(player.current_health, player.MAX_HEALTH)

func _on_player_health_changed(new_hp: float, max_hp: float) -> void:
	if nabab_hud_bar:
		nabab_hud_bar.set_health(new_hp, max_hp)
