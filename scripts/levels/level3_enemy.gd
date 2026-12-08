extends Area2D

signal defeated(enemy_node)

@export var enemy_name: String = "ABYSSAL DEMON"
@export_enum("skeleton_guard", "boss_overlord", "skeleton", "bat", "slime", "ceiling_slime", "gothic_skeleton", "burning_ghoul", "hell_hound", "ghost", "wizard", "flying_demon", "nightmare_boss", "undead_executioner", "mecha_golem", "hooded_knight", "wisp") var enemy_type: String = "gothic_skeleton"
@export var max_health: float = 105.0
@export var is_main_boss: bool = false
@export var patrol_range: float = 90.0
@export var move_speed: float = 55.0
@export var dash_speed: float = 185.0
@export var hit_radius: float = 34.0
@export var active: bool = true

var current_health: float = 105.0
var is_dead: bool = false
var origin_pos: Vector2 = Vector2.ZERO
var patrol_dir: float = 1.0
var attack_cooldown: float = 1.8
var is_telegraphing: bool = false
var is_dashing: bool = false
var dash_dir: float = -1.0
var dash_timer: float = 0.0
var hover_phase: float = 0.0

var anim_sprite: AnimatedSprite2D = null
var hp_bar_fill: ColorRect = null
var hp_bar_bg: ColorRect = null

@onready var box_rect: ColorRect = get_node_or_null("ColorRect")
@onready var label_node: Label = get_node_or_null("Label")

const RV_DIR := "res://assets/sprites/ruin_valley/"
const GP_DIR := "res://assets/sprites/gothic_pack/"
const KRONOVI_DIR := "res://assets/sprites/kronovi/"

func _ready() -> void:
	origin_pos = position
	hover_phase = fmod(position.x * 0.037, TAU)
	current_health = max_health
	if is_main_boss:
		add_to_group("boss")
	else:
		add_to_group("enemies")
	body_entered.connect(_on_body_entered)
	_setup_visuals()

func _setup_visuals() -> void:
	if box_rect:
		box_rect.visible = false

	anim_sprite = get_node_or_null("VisualSprite") as AnimatedSprite2D
	if not anim_sprite:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.name = "VisualSprite"
		add_child(anim_sprite)

	anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sf := SpriteFrames.new()
	sf.remove_animation("default")

	match enemy_type:
		"skeleton_guard", "boss_overlord":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_skeleton_guard.png", 9, 8.0, true)
			_add_strip_anim(sf, "attack", RV_DIR + "sp_skeleton_guard.png", 9, 13.0, true)
			if is_main_boss or enemy_type == "boss_overlord":
				anim_sprite.scale = Vector2(1.12, 1.12)
				anim_sprite.position = Vector2(0, 6)
				anim_sprite.modulate = Color(1.12, 0.72, 0.78, 1.0)
				hit_radius = maxf(hit_radius, 48.0)
			else:
				anim_sprite.scale = Vector2(0.84, 0.84)
				anim_sprite.position = Vector2(0, 4)
				anim_sprite.modulate = Color(0.92, 0.85, 1.15, 1.0)
				hit_radius = maxf(hit_radius, 34.0)
		"skeleton":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_skeleton_walking.png", 10, 10.0, true)
			_add_strip_anim(sf, "attack", RV_DIR + "sp_skeleton_attack.png", 17, 16.0, false)
			anim_sprite.scale = Vector2(1.0, 1.0)
			anim_sprite.position = Vector2(0, -1)
			hit_radius = maxf(hit_radius, 22.0)
		"bat":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_bat.png", 8, 12.0, true)
			anim_sprite.scale = Vector2(0.82, 0.82)
			anim_sprite.position = Vector2(0, 2)
			hit_radius = maxf(hit_radius, 20.0)
		"slime":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_slime.png", 7, 9.0, true)
			anim_sprite.scale = Vector2(1.05, 1.05)
			anim_sprite.position = Vector2(0, 1)
			hit_radius = maxf(hit_radius, 18.0)
		"ceiling_slime":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_slime_ceiling.png", 7, 9.0, true)
			anim_sprite.scale = Vector2(1.05, 1.05)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = maxf(hit_radius, 18.0)
		"gothic_skeleton":
			_add_strip_anim(sf, "idle", GP_DIR + "skeleton_walk.png", 8, 9.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "skeleton_rise.png", 6, 11.0, false)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 15.0
		"burning_ghoul":
			_add_strip_anim(sf, "idle", GP_DIR + "burning_ghoul.png", 16, 13.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "burning_ghoul.png", 16, 18.0, true)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = 16.0
		"hell_hound":
			_add_strip_anim(sf, "idle", GP_DIR + "hell_hound_idle.png", 6, 8.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "hell_hound_run.png", 5, 14.0, true)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, 6)
			hit_radius = 16.0
		"ghost":
			_add_strip_anim(sf, "idle", GP_DIR + "ghost_idle.png", 7, 8.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "ghost_attack.png", 4, 11.0, true)
			anim_sprite.scale = Vector2(0.85, 0.85)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 15.0
		"wizard":
			_add_strip_anim(sf, "idle", GP_DIR + "wizard.png", 15, 10.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "wizard.png", 15, 16.0, true)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = 16.0
		"flying_demon":
			_add_strip_anim(sf, "idle", GP_DIR + "flying_demon_idle.png", 6, 9.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "flying_demon_attack.png", 11, 13.0, true)
			anim_sprite.scale = Vector2(1.15, 1.15)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = 26.0
		"nightmare_boss":
			_add_strip_anim(sf, "idle", GP_DIR + "boss_nightmare_idle.png", 4, 8.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "boss_nightmare_gallop.png", 4, 12.0, true)
			anim_sprite.scale = Vector2(1.15, 1.15)
			anim_sprite.position = Vector2(0, -10)
			hit_radius = 30.0
		"undead_executioner":
			_add_grid_anim(sf, "idle", KRONOVI_DIR + "undead_executioner/Undead executioner puppet/png/idle2.png", 4, 2, 8, 9.0, true, 0)
			_add_grid_anim(sf, "telegraph", KRONOVI_DIR + "undead_executioner/Undead executioner puppet/png/skill1.png", 6, 2, 12, 16.0, true, 0)
			_add_grid_anim(sf, "attack", KRONOVI_DIR + "undead_executioner/Undead executioner puppet/png/attacking.png", 6, 3, 13, 18.0, true, 0)
			anim_sprite.scale = Vector2(1.20, 1.20)
			anim_sprite.position = Vector2(0, -18)
			hit_radius = 30.0
		"mecha_golem":
			_add_grid_anim(sf, "idle", KRONOVI_DIR + "mecha_golem/Mecha-stone Golem 0.1/PNG sheet/Character_sheet.png", 10, 10, 4, 7.0, true, 0)
			_add_grid_anim(sf, "telegraph", KRONOVI_DIR + "mecha_golem/Mecha-stone Golem 0.1/PNG sheet/Character_sheet.png", 10, 10, 8, 12.0, true, 1)
			_add_grid_anim(sf, "attack", KRONOVI_DIR + "mecha_golem/Mecha-stone Golem 0.1/PNG sheet/Character_sheet.png", 10, 10, 9, 14.0, true, 6)
			anim_sprite.scale = Vector2(1.18, 1.18)
			anim_sprite.position = Vector2(0, -10)
			hit_radius = 26.0
		"hooded_knight":
			_add_strip_anim(sf, "idle", KRONOVI_DIR + "hooded_knight/hooded_knight_idle.png", 3, 7.0, true)
			_add_strip_anim(sf, "attack", KRONOVI_DIR + "hooded_knight/hooded_knight_idle.png", 3, 14.0, true)
			anim_sprite.scale = Vector2(1.15, 1.15)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 16.0
		"wisp":
			_add_strip_anim(sf, "idle", KRONOVI_DIR + "undead_executioner/Undead executioner puppet/png/summonIdle.png", 4, 10.0, true)
			anim_sprite.scale = Vector2(1.0, 1.0)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = 13.0

	anim_sprite.sprite_frames = sf
	anim_sprite.play("idle")

	if label_node:
		if enemy_type in ["bat", "slime", "ceiling_slime", "skeleton", "gothic_skeleton", "burning_ghoul", "hell_hound", "ghost", "wizard", "hooded_knight", "wisp"]:
			label_node.visible = false
		else:
			label_node.position = Vector2(-84, -84 if is_main_boss else -58)
			label_node.size = Vector2(168, 18)
			label_node.text = "%s (%d)" % [enemy_name, int(ceil(current_health))]
			label_node.add_theme_font_size_override("font_size", 9 if is_main_boss else 8)

	_ensure_hp_bar()

func _add_grid_anim(sf: SpriteFrames, anim_name: String, path: String, cols: int, rows: int, max_frames: int, fps: float, looping: bool, start_row: int = 0) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if not tex:
		return
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, looping)
	var fw := tex.get_width() / cols
	var fh := tex.get_height() / rows
	var added := 0
	for r in range(start_row, rows):
		for c in range(cols):
			if added >= max_frames:
				return
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(c * fw, r * fh, fw, fh)
			sf.add_frame(anim_name, at)
			added += 1

func _add_strip_anim(sf: SpriteFrames, anim_name: String, path: String, frames: int, fps: float, looping: bool) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if not tex:
		return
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

func _ensure_hp_bar() -> void:
	if is_main_boss:
		return # Main boss uses bottom HUD bar
	hp_bar_bg = ColorRect.new()
	hp_bar_bg.color = Color(0.08, 0.06, 0.12, 0.85)
	hp_bar_bg.size = Vector2(36, 4)
	var is_miniboss := enemy_type in ["skeleton_guard", "flying_demon", "mecha_golem"]
	hp_bar_bg.position = Vector2(-18, -36 if is_miniboss else -22)
	add_child(hp_bar_bg)

	hp_bar_fill = ColorRect.new()
	hp_bar_fill.color = Color(0.9, 0.25, 0.45, 1.0) if is_miniboss else Color(0.45, 0.9, 0.35, 1.0)
	hp_bar_fill.size = Vector2(34, 2)
	hp_bar_fill.position = Vector2(1, 1)
	hp_bar_bg.add_child(hp_bar_fill)
	hp_bar_bg.visible = is_miniboss

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not active:
		return

	if enemy_type == "bat":
		hover_phase += delta * 4.2
		position.y = origin_pos.y + sin(hover_phase) * 9.0

	var player := get_tree().get_first_node_in_group("player")
	if is_dashing:
		position.x += dash_dir * dash_speed * delta
		position.x = clampf(position.x, origin_pos.x - patrol_range * 1.4, origin_pos.x + patrol_range * 1.4)
		_set_facing(dash_dir)
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
			attack_cooldown = 1.65 if is_main_boss else 2.2
			_restore_tint()
			if anim_sprite and anim_sprite.sprite_frames.has_animation("idle"):
				anim_sprite.play("idle")
		return

	if is_telegraphing:
		return

	# Patrol within range
	position.x += patrol_dir * move_speed * delta
	if position.x >= origin_pos.x + patrol_range:
		position.x = origin_pos.x + patrol_range
		patrol_dir = -1.0
	elif position.x <= origin_pos.x - patrol_range:
		position.x = origin_pos.x - patrol_range
		patrol_dir = 1.0
	_set_facing(patrol_dir)

	# Dash attack trigger for elites, bosses & aggressive gothic mobs (requires clear Line of Sight!)
	if enemy_type in ["skeleton_guard", "boss_overlord", "skeleton", "gothic_skeleton", "burning_ghoul", "hell_hound", "ghost", "wizard", "flying_demon", "nightmare_boss", "undead_executioner", "mecha_golem", "hooded_knight"]:
		if player and is_instance_valid(player) and not player.get("is_dead"):
			attack_cooldown -= delta
			var dist := global_position.distance_to(player.global_position)
			var aggro_range := 260.0 if is_main_boss else (190.0 if enemy_type in ["skeleton_guard", "flying_demon", "mecha_golem"] else 135.0)
			if attack_cooldown <= 0.0 and dist < aggro_range and _has_line_of_sight(player):
				_start_telegraph_dash(player.global_position.x)

func _has_line_of_sight(target: Node2D) -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -14.0), target.global_position + Vector2(0.0, -14.0), 1)
	var hit := space.intersect_ray(q)
	return hit.is_empty()

func _set_facing(dir_x: float) -> void:
	if anim_sprite and absf(dir_x) > 0.05:
		var faces_left_by_default := enemy_type in ["gothic_skeleton", "burning_ghoul", "hell_hound", "flying_demon", "nightmare_boss"]
		anim_sprite.flip_h = (dir_x > 0.0) if faces_left_by_default else (dir_x < 0.0)

func _restore_tint() -> void:
	if not anim_sprite:
		return
	if is_main_boss or enemy_type == "boss_overlord":
		anim_sprite.modulate = Color(1.12, 0.72, 0.78, 1.0)
	elif enemy_type == "skeleton_guard":
		anim_sprite.modulate = Color(0.92, 0.85, 1.15, 1.0)
	else:
		anim_sprite.modulate = Color.WHITE

func _start_telegraph_dash(target_x: float) -> void:
	is_telegraphing = true
	dash_dir = 1.0 if target_x >= global_position.x else -1.0
	_set_facing(dash_dir)
	if enemy_type in ["skeleton_guard", "boss_overlord"]:
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("boss_telegraph", -6.0)
	if anim_sprite:
		anim_sprite.modulate = Color(1.75, 1.35, 0.65, 1.0)
		if anim_sprite.sprite_frames.has_animation("telegraph"):
			anim_sprite.play("telegraph")
		elif anim_sprite.sprite_frames.has_animation("attack"):
			anim_sprite.play("attack")
	await get_tree().create_timer(0.45).timeout
	if is_dead or not is_inside_tree():
		return
	is_telegraphing = false
	is_dashing = true
	dash_timer = 0.44 if is_main_boss else 0.32
	if anim_sprite:
		anim_sprite.modulate = Color(1.4, 0.6, 0.6, 1.0)
		if anim_sprite.sprite_frames.has_animation("attack"):
			anim_sprite.play("attack")

func _on_body_entered(body: Node) -> void:
	if is_dead or not active:
		return
	if body and body.is_in_group("player") and body.has_method("take_damage") and _has_line_of_sight(body):
		body.take_damage(1.0, global_position)

func take_damage(amount: float = 35.0) -> void:
	if is_dead or not active:
		return
	current_health = maxf(0.0, current_health - amount)
	if label_node and label_node.visible:
		label_node.text = "%s (%d)" % [enemy_name, int(ceil(current_health))]
	if hp_bar_bg and hp_bar_fill:
		hp_bar_bg.visible = true
		hp_bar_fill.size.x = 34.0 * clampf(current_health / maxf(1.0, max_health), 0.0, 1.0)

	_spawn_damage_popup(amount)

	if anim_sprite:
		var tw := create_tween()
		anim_sprite.modulate = Color(2.6, 2.6, 2.6, 1.0)
		var target_col := Color(1.12, 0.72, 0.78, 1.0) if (is_main_boss or enemy_type == "boss_overlord") else (Color(0.92, 0.85, 1.15, 1.0) if enemy_type == "skeleton_guard" else Color.WHITE)
		tw.tween_property(anim_sprite, "modulate", target_col, 0.16)

	if current_health <= 0.0:
		_die()

func _spawn_damage_popup(amount: float) -> void:
	var pop := Label.new()
	pop.text = "-%d" % int(round(amount)) + ("!" if amount >= 50.0 else "")
	pop.z_index = 40
	pop.position = global_position + Vector2(randf_range(-10.0, 10.0) - 18.0, -34.0 if is_main_boss else -22.0)
	pop.add_theme_font_size_override("font_size", 14 if amount >= 50.0 else 11)
	pop.add_theme_color_override("font_color", Color(1.0, 0.35, 0.78, 1.0) if amount >= 50.0 else Color(1.0, 0.92, 0.45, 1.0))
	pop.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.95))
	pop.add_theme_constant_override("shadow_offset_x", 1)
	pop.add_theme_constant_override("shadow_offset_y", 1)
	get_parent().add_child(pop)
	var tw := pop.create_tween()
	tw.tween_property(pop, "position:y", pop.position.y - 24.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pop, "modulate:a", 0.0, 0.48).set_delay(0.18)
	tw.finished.connect(pop.queue_free)

func _die() -> void:
	is_dead = true
	monitoring = false
	set_deferred("monitorable", false)
	if is_main_boss:
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("boss_defeat", -2.0)
	emit_signal("defeated", self)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.25, 0.2), 0.25)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tw.finished.connect(queue_free)
