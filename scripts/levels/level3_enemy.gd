extends Area2D

signal defeated(enemy_node)
signal windup_started(enemy: Node2D)

@export var enemy_name: String = "THE RUSTED COLOSSUS"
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
enum State { PATROL, WINDUP, ATTACK, RECOVERY, STAGGERED, TELEPORT_OUT, PERCH_ATTACK, PLUNGE_RETURN }
enum Attack { SLASH, SWEEP, SLAM, SHOT, SUMMON }

var is_telegraphing: bool:
	get:
		return _state == State.WINDUP
var is_dashing: bool:
	get:
		return _state == State.ATTACK and (_attack in [Attack.SWEEP, Attack.SLAM] or enemy_type == "hooded_knight")
var hover_phase: float = 0.0

var anim_sprite: AnimatedSprite2D = null
var hp_bar_fill: ColorRect = null
var hp_bar_bg: ColorRect = null

@onready var box_rect: ColorRect = get_node_or_null("ColorRect")
@onready var label_node: Label = get_node_or_null("Label")

const RV_DIR := "res://assets/sprites/ruin_valley/"
const GP_DIR := "res://assets/sprites/gothic_pack/"
const MELEE_CHASE_LEASH := 260.0
const MELEE_CHASERS := ["skeleton", "gothic_skeleton", "hell_hound", "burning_ghoul", "hooded_knight"]
const CLAW_WINDOWS := {
	"gothic_skeleton": Vector2(0.30, 0.62),
	"hell_hound": Vector2(0.18, 0.78),
	"burning_ghoul": Vector2(0.32, 0.68),
}
const HOUND_FOOT_OFFSET := 21.0
const HOUND_GRAVITY := 780.0
const HOUND_LEAP_VY := -185.0
const KRONOVI_DIR := "res://assets/sprites/kronovi/"
const EXECUTIONER_DIR := KRONOVI_DIR + "undead_executioner/Undead executioner puppet/png/"
const GOLEM_DIR := KRONOVI_DIR + "mecha_golem/Mecha-stone Golem 0.1/"

func _ready() -> void:
	origin_pos = position
	hover_phase = fmod(position.x * 0.037, TAU)
	match enemy_type:
		"mecha_golem":
			enemy_name = "THE RUSTED COLOSSUS"
			max_health = 700.0
		"undead_executioner":
			max_health = 1050.0
	current_health = max_health
	if is_main_boss:
		add_to_group("boss")
	else:
		add_to_group("enemies")
	_setup_visuals()
	_base_visual_scale = anim_sprite.scale
	_base_visual_y = anim_sprite.position.y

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
			_add_strip_anim(sf, "attack", RV_DIR + "sp_bat.png", 8, 18.0, false)
			anim_sprite.scale = Vector2(0.82, 0.82)
			anim_sprite.position = Vector2(0, 2)
			hit_radius = maxf(hit_radius, 20.0)
		"slime":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_slime.png", 7, 9.0, true)
			_add_strip_anim(sf, "attack", RV_DIR + "sp_slime.png", 7, 16.0, false)
			anim_sprite.scale = Vector2(1.05, 1.05)
			anim_sprite.position = Vector2(0, 1)
			hit_radius = maxf(hit_radius, 18.0)
		"ceiling_slime":
			_add_strip_anim(sf, "idle", RV_DIR + "sp_slime_ceiling.png", 7, 9.0, true)
			_add_strip_anim(sf, "attack", RV_DIR + "sp_slime_ceiling.png", 7, 16.0, false)
			anim_sprite.scale = Vector2(1.05, 1.05)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = maxf(hit_radius, 18.0)
		"gothic_skeleton":
			_add_strip_anim(sf, "idle", GP_DIR + "skeleton_walk.png", 8, 9.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "skeleton_walk.png", 8, 20.0, false)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 15.0
		"burning_ghoul":
			_add_strip_anim(sf, "idle", GP_DIR + "burning_ghoul.png", 16, 13.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "burning_ghoul.png", 16, 26.0, false)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, -4)
			hit_radius = 16.0
		"hell_hound":
			_add_strip_anim(sf, "idle", GP_DIR + "hell_hound_idle.png", 6, 8.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "hell_hound_run.png", 5, 14.0, false)
			anim_sprite.scale = Vector2(0.95, 0.95)
			anim_sprite.position = Vector2(0, 6)
			hit_radius = maxf(hit_radius, 22.0)
		"ghost":
			_add_strip_anim(sf, "idle", GP_DIR + "ghost_idle.png", 7, 8.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "ghost_attack.png", 4, 11.0, false)
			anim_sprite.scale = Vector2(0.85, 0.85)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 15.0
		"wizard":
			_add_strip_anim(sf, "idle", GP_DIR + "wizard.png", 15, 10.0, true)
			_add_strip_anim(sf, "attack", GP_DIR + "wizard.png", 15, 20.0, false)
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
			_add_grid_anim(sf, "idle", EXECUTIONER_DIR + "idle2.png", 4, 2, 8, 9.0, true, 0)
			_add_grid_anim(sf, "sweep", EXECUTIONER_DIR + "skill1.png", 6, 2, 12, 16.0, false)
			_add_grid_anim(sf, "attack", EXECUTIONER_DIR + "attacking.png", 6, 3, 13, 18.0, false)
			_add_grid_anim(sf, "summon", EXECUTIONER_DIR + "summon.png", 4, 2, 8, 11.0, false)
			_add_grid_anim(sf, "death", EXECUTIONER_DIR + "death.png", 10, 2, 20, 15.0, false)
			anim_sprite.scale = Vector2(1.20, 1.20)
			anim_sprite.position = Vector2(0, -18)
			hit_radius = 30.0
		"mecha_golem":
			_add_grid_anim(sf, "idle", GOLEM_DIR + "PNG sheet/Character_sheet.png", 10, 10, 4, 7.0, true, 0)
			_add_grid_anim(sf, "telegraph", GOLEM_DIR + "PNG sheet/Character_sheet.png", 10, 10, 8, 12.0, true, 1)
			_add_grid_anim(sf, "attack", GOLEM_DIR + "PNG sheet/Character_sheet.png", 10, 10, 9, 14.0, false, 6)
			_add_grid_anim(sf, "shoot", GOLEM_DIR + "PNG sheet/Character_sheet.png", 10, 10, 8, 14.0, false, 1)
			_add_grid_anim(sf, "death", GOLEM_DIR + "PNG sheet/Character_sheet.png", 10, 10, 14, 10.0, false, 7)
			anim_sprite.scale = Vector2(1.18, 1.18)
			anim_sprite.position = Vector2(0, -10)
			hit_radius = 26.0
		"hooded_knight":
			_add_strip_anim(sf, "idle", KRONOVI_DIR + "hooded_knight/hooded_knight_idle.png", 3, 7.0, true)
			_add_strip_anim(sf, "attack", KRONOVI_DIR + "hooded_knight/hooded_knight_attack.png", 1, 14.0, false)
			anim_sprite.scale = Vector2(1.15, 1.15)
			anim_sprite.position = Vector2(0, -2)
			hit_radius = 16.0
		"wisp":
			_add_strip_anim(sf, "idle", EXECUTIONER_DIR + "summonIdle.png", 4, 10.0, true)
			_add_strip_anim(sf, "attack", EXECUTIONER_DIR + "summonIdle.png", 4, 13.0, false)
			anim_sprite.scale = Vector2(1.0, 1.0)
			anim_sprite.position = Vector2(0, -4)
			_add_strip_anim(sf, "death", GP_DIR + "enemy_death.png", 9, 16.0, false)
			hit_radius = 13.0

	anim_sprite.sprite_frames = sf
	anim_sprite.play("idle")

	if label_node:
		if enemy_type in ["bat", "slime", "ceiling_slime", "skeleton", "gothic_skeleton", "burning_ghoul", "hell_hound", "ghost", "wizard", "hooded_knight", "wisp", "mecha_golem", "undead_executioner"]:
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

var is_staggered: bool = false
var stagger_timer: float = 0.0
var _hit_flash: Tween
var _state := State.PATROL
var _state_time := 0.0
var _attack_duration := 0.0
var _windup_duration := 0.5
var _attack_dir := 1.0
var _attack := Attack.SLASH
var _next_alternate := false
var _phase_two := false
var _summoned := false
var _cleaves := 0
var _strike_spent := false
var _attack_frames := 1
var _base_visual_scale := Vector2.ONE
var _base_visual_y := 0.0
var _encounter_spawns: Array[Node2D] = []

var arena_perches: Array[Vector2] = []
var arena_ground_y: float = 0.0
var _ground_attack_count := 0
var _target_perch := Vector2.ZERO
var _last_perch_idx := -1
var _perch_shots_fired := 0
var _perch_shot_timer := 0.0
var _perch_hits_taken := 0
var _perch_wraiths_summoned := false
var _phase2_teleport_triggered := false
var _plunge_target_x := 0.0
var _vy: float = 0.0
var _is_airborne: bool = false
var _death_slowmo_active: bool = false

func _exit_tree() -> void:
	if _death_slowmo_active:
		_death_slowmo_active = false
		Engine.time_scale = 1.0

func set_arena_perches(perches: Array[Vector2], ground_y: float) -> void:
	arena_perches = perches.duplicate()
	arena_ground_y = ground_y

func apply_stagger(duration: float = 1.5) -> void:
	if is_dead or not active or duration <= 0.0:
		return
	if _state == State.PERCH_ATTACK:
		_knockdown_from_perch()
		return
	if _state == State.ATTACK and _attack == Attack.SUMMON and not _summoned:
		_summoned = true
		_spawn_wraiths()
	_state = State.STAGGERED
	_state_time = 0.0
	is_staggered = true
	stagger_timer = duration
	if anim_sprite:
		anim_sprite.scale = _base_visual_scale
	_play_idle()
	_set_tint(Color(2.0, 1.65, 0.82))
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_dead or not active:
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and player.get("is_dead"):
		player = null
	_state_time += delta

	match _state:
		State.PATROL:
			_update_patrol(delta, player)
		State.WINDUP:
			if _state_time >= _windup_duration:
				_begin_attack()
			else:
				_update_telegraph()
		State.ATTACK:
			_update_attack(delta, player)
		State.RECOVERY:
			if _state_time >= (0.25 if _phase_two else 0.5):
				if enemy_type in ["mecha_golem", "undead_executioner"] and not arena_perches.is_empty() and _ground_attack_count >= 2:
					_ground_attack_count = 0
					_begin_teleport_out()
				else:
					_resume_patrol()
		State.STAGGERED:
			stagger_timer = maxf(0.0, stagger_timer - delta)
			if stagger_timer <= 0.0:
				is_staggered = false
				_resume_patrol()
		State.TELEPORT_OUT:
			_update_teleport_out()
		State.PERCH_ATTACK:
			_update_perch_attack(delta, player)
		State.PLUNGE_RETURN:
			_update_plunge_return(player)

	if not is_dead and enemy_type == "hell_hound":
		_update_hound_physics(delta)

func _update_patrol(delta: float, player: Node2D) -> void:
	if enemy_type in ["bat", "wisp"]:
		hover_phase += delta * 4.2
		position.y = origin_pos.y + sin(hover_phase) * 9.0

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if enemy_type == "undead_executioner" and _phase_two and not _summoned:
		var target_x := player.global_position.x if player else global_position.x + patrol_dir
		_begin_windup(Attack.SUMMON, target_x)
		return

	var aggro_range := 135.0
	if enemy_type in ["skeleton_guard", "flying_demon"]:
		aggro_range = 190.0
	elif enemy_type in MELEE_CHASERS:
		aggro_range = MELEE_CHASE_LEASH
	elif is_main_boss or enemy_type in ["undead_executioner", "mecha_golem", "wizard"]:
		aggro_range = 260.0

	if not player:
		_patrol(delta)
		return
	var offset := player.global_position - global_position
	var target_beyond_leash := enemy_type in MELEE_CHASERS and absf(position.x + offset.x - origin_pos.x) > MELEE_CHASE_LEASH
	if offset.length() > aggro_range or target_beyond_leash or not _has_line_of_sight(player):
		_patrol(delta)
		return

	var attack := Attack.SLASH
	match enemy_type:
		"wizard":
			attack = Attack.SHOT
		"mecha_golem":
			attack = Attack.SHOT if _next_alternate else Attack.SLAM
		"undead_executioner":
			if _cleaves >= (2 if _phase_two else 1):
				attack = Attack.SWEEP

	var direction := -1.0 if offset.x < 0.0 else 1.0
	_set_facing(direction)
	if attack == Attack.SHOT:
		var min_distance := 75.0 if enemy_type == "wizard" else 65.0
		var max_distance := 205.0 if enemy_type == "wizard" else 225.0
		var retreat_limit := origin_pos.x - direction * patrol_range * 1.4
		var can_retreat := (position.x - retreat_limit) * direction > 0.5
		if absf(offset.x) < min_distance and can_retreat:
			_move_horizontal(-direction * move_speed * delta)
		elif absf(offset.x) > max_distance:
			_move_horizontal(direction * move_speed * delta)
		elif attack_cooldown <= 0.0:
			_begin_windup(attack, player.global_position.x)
	elif absf(offset.x) > _attack_start_range(attack) or absf(offset.y) > _strike_height():
		_move_horizontal(direction * move_speed * delta)
	elif attack_cooldown <= 0.0:
		_begin_windup(attack, player.global_position.x)

func _patrol(delta: float) -> void:
	var patrol_limit := origin_pos.x + patrol_dir * patrol_range
	if absf(position.x - origin_pos.x) > patrol_range:
		patrol_dir = -signf(position.x - origin_pos.x)
		patrol_limit = origin_pos.x + patrol_dir * patrol_range
	_set_facing(patrol_dir)
	position.x = move_toward(position.x, patrol_limit, move_speed * delta)
	if is_equal_approx(position.x, patrol_limit):
		patrol_dir = -patrol_dir

func _move_horizontal(distance: float) -> void:
	var leash := MELEE_CHASE_LEASH if enemy_type in MELEE_CHASERS else patrol_range * 1.4
	position.x = clampf(position.x + distance, origin_pos.x - leash, origin_pos.x + leash)

func _begin_windup(attack: Attack, target_x: float) -> void:
	_state = State.WINDUP
	_state_time = 0.0
	_attack = attack
	_attack_dir = -1.0 if target_x < global_position.x else 1.0
	_windup_duration = 0.55 if attack in [Attack.SLAM, Attack.SUMMON] else 0.5
	if enemy_type == "hell_hound":
		_windup_duration = 0.38
	elif enemy_type == "mecha_golem":
		_windup_duration *= 1.5
	elif _phase_two and attack != Attack.SUMMON:
		_windup_duration *= 0.82
	_set_facing(_attack_dir)
	_play_idle()
	windup_started.emit(self)
	if anim_sprite.sprite_frames.has_animation("telegraph"):
		anim_sprite.play("telegraph")
	anim_sprite.pause()
	if enemy_type in ["skeleton_guard", "boss_overlord"]:
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("boss_telegraph", -6.0)
	if _hit_flash and _hit_flash.is_valid():
		_hit_flash.kill()
	_update_telegraph()

func _update_telegraph() -> void:
	var charge := clampf(_state_time / _windup_duration, 0.0, 1.0)
	if enemy_type == "hell_hound":
		anim_sprite.scale = _base_visual_scale * Vector2(1.0 + 0.18 * charge, 1.0 - 0.28 * charge)
		anim_sprite.position.y = _base_visual_y + 3.0 * charge
		anim_sprite.modulate = Color.WHITE.lerp(Color(1.35, 0.60, 0.65), charge)
	elif enemy_type == "burning_ghoul":
		anim_sprite.modulate = Color.WHITE.lerp(Color(1.7, 0.72, 0.32), charge)
	else:
		var flash := 0.5 + 0.5 * cos(_state_time * TAU * 5.0)
		anim_sprite.modulate = Color(1.8, 0.52, 0.43).lerp(Color(2.1, 1.65, 0.67), flash)
	queue_redraw()

func _draw() -> void:
	if is_dead or not active:
		return
	if _state == State.TELEPORT_OUT:
		var sigil := to_local(_target_perch)
		var pulse := 0.5 + 0.5 * sin(_state_time * TAU * 8.0)
		var col := Color(1.0, 0.45, 0.14) if enemy_type == "mecha_golem" else Color(1.0, 0.16, 0.28)
		var r := lerpf(16.0, 26.0, pulse)
		draw_arc(sigil, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.85), 2.5)
		draw_arc(sigil, r * 0.58, 0.0, TAU, 20, Color(1.0, 0.88, 0.45, 0.90), 1.6)
		draw_line(sigil + Vector2(-r * 0.7, 0.0), sigil + Vector2(r * 0.7, 0.0), Color(col.r, col.g, col.b, 0.75), 1.4)
		draw_line(sigil + Vector2(0.0, -r * 0.7), sigil + Vector2(0.0, r * 0.7), Color(col.r, col.g, col.b, 0.75), 1.4)
		return
	if _state == State.PLUNGE_RETURN:
		var gy := arena_ground_y if arena_ground_y > 0.0 else origin_pos.y
		var land := to_local(Vector2(_plunge_target_x, gy))
		var pulse := 0.5 + 0.5 * sin(_state_time * TAU * 9.0)
		var col := Color(1.0, 0.52, 0.18) if enemy_type == "mecha_golem" else Color(1.0, 0.18, 0.30)
		draw_arc(land, lerpf(18.0, 28.0, pulse), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.85), 2.5)
		draw_line(Vector2.ZERO, land, Color(col.r, col.g, col.b, 0.35), 2.0)
		return
	if _state == State.ATTACK and enemy_type in CLAW_WINDOWS:
		_draw_claw_slash(_state_time / _attack_duration)
		return
	if _state != State.WINDUP:
		return
	if enemy_type == "hell_hound":
		return
	if enemy_type == "burning_ghoul":
		var charge := _state_time / _windup_duration
		var palm := Vector2(_attack_dir * 13.0, -12.0)
		var size := lerpf(2.0, 11.0, charge)
		draw_colored_polygon(PackedVector2Array([
			palm + Vector2(-size * 0.60, 2), palm + Vector2(-size * 0.25, -size * 0.65),
			palm + Vector2(_attack_dir * size * 0.25, -size), palm + Vector2(size * 0.67, 1),
			palm + Vector2(0, size * 0.35),
		]), Color("db512b"))
		draw_rect(Rect2(palm - Vector2(1, size * 0.40), Vector2(2, size * 0.55)), Color("ffc078"))
		return
	var spark := Vector2(_attack_dir * (hit_radius + 6.0), -24.0)
	var size_px := 6.0 + 4.0 * _state_time / _windup_duration
	draw_colored_polygon(PackedVector2Array([
		spark + Vector2(0.0, -size_px), spark + Vector2(size_px, 0.0),
		spark + Vector2(0.0, size_px), spark + Vector2(-size_px, 0.0),
	]), Color("ed493f"))
	draw_line(spark - Vector2(0.0, size_px * 0.75), spark + Vector2(0.0, size_px * 0.75), Color("ffdf78"), 2.0)
	draw_line(spark - Vector2(size_px * 0.58, 0.0), spark + Vector2(size_px * 0.58, 0.0), Color("fff1a9"), 2.0)

func _draw_claw_slash(progress: float) -> void:
	var window: Vector2 = CLAW_WINDOWS[enemy_type]
	if progress < window.x or progress > window.y:
		return
	var sweep := inverse_lerp(window.x, window.y, progress)
	var is_fiery := enemy_type == "burning_ghoul"
	var center := Vector2(_attack_dir * 8.0, -7.0 if enemy_type == "hell_hound" else -13.0)
	var points := PackedVector2Array()
	for i in range(10):
		var angle := lerpf(-1.15, 0.70, sweep) - i * 0.12
		points.append(center + Vector2(_attack_dir * cos(angle), sin(angle)) * 23.0)
	var opacity := 1.0 - sweep * 0.65
	var shade := Color("b53621") if is_fiery else Color("950517")
	var edge := Color("ffbd68") if is_fiery else Color("ff455e")
	draw_polyline(points, Color(shade, opacity), 4.0)
	draw_polyline(points, Color(edge, opacity), 1.5)
	if is_fiery:
		for i in range(5):
			var angle := i * TAU / 5.0 + 0.3
			var ember := points[0] + Vector2.from_angle(angle) * (2.0 + 10.0 * sweep)
			draw_rect(Rect2(ember.round(), Vector2(2, 2)), Color(edge, opacity))

func _begin_attack() -> void:
	_state = State.ATTACK
	_state_time = 0.0
	_strike_spent = false
	_reset_hound_pose()
	if enemy_type == "hell_hound" and not _is_airborne:
		_vy = HOUND_LEAP_VY
		_is_airborne = true
	if enemy_type == "mecha_golem":
		_next_alternate = not _next_alternate
	elif enemy_type == "undead_executioner":
		if _attack == Attack.SWEEP:
			_cleaves = 0
		elif _attack == Attack.SLASH:
			_cleaves += 1
	queue_redraw()
	_restore_tint()

	var animation := &"attack"
	match _attack:
		Attack.SWEEP:
			animation = &"sweep"
		Attack.SUMMON:
			animation = &"summon"
		Attack.SHOT:
			if enemy_type == "mecha_golem":
				animation = &"shoot"
	_attack_duration = 0.36
	_attack_frames = 1
	var frames := anim_sprite.sprite_frames
	if frames.has_animation(animation):
		_attack_frames = frames.get_frame_count(animation)
		if _attack_frames > 1:
			var fps := frames.get_animation_speed(animation)
			if _phase_two and _attack in [Attack.SLASH, Attack.SWEEP]:
				fps *= 1.28
			_attack_duration = _attack_frames / fps
		anim_sprite.play(animation)
		anim_sprite.pause()
		anim_sprite.set_frame_and_progress(0, 0.0)
	_set_facing(_attack_dir)
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		if enemy_type == "mecha_golem" and _attack == Attack.SLAM:
			sfx.play("golem_slam", -2.0)
		elif enemy_type == "undead_executioner" and _attack in [Attack.SLASH, Attack.SWEEP]:
			sfx.play("executioner_scythe", -2.5)
		elif enemy_type in MELEE_CHASERS:
			sfx.play("mob_slash", -6.0)

func _update_attack(delta: float, player: Node2D) -> void:
	var progress := minf(_state_time / _attack_duration, 1.0)
	var frame := mini(floori(progress * _attack_frames), _attack_frames - 1)
	if enemy_type in CLAW_WINDOWS:
		queue_redraw()
		var lunge_speed := 0.65
		var lunge_window := Vector2(0.20, 0.53)
		if enemy_type == "hell_hound":
			lunge_speed = 1.35
			lunge_window = Vector2(0.10, 0.73)
		elif enemy_type == "burning_ghoul":
			lunge_speed = 1.05
			lunge_window = Vector2(0.18, 0.58)
		if progress >= lunge_window.x and progress <= lunge_window.y:
			var lunge := dash_speed * lunge_speed * delta
			if player:
				var gap := (player.global_position.x - global_position.x) * _attack_dir
				var min_gap := 2.0 if enemy_type == "hell_hound" else 6.0
				lunge = minf(lunge, maxf(0.0, gap - min_gap))
			_move_horizontal(_attack_dir * lunge)
	if anim_sprite.animation != &"idle":
		anim_sprite.frame = frame
	match _attack:
		Attack.SHOT:
			var release_frame := 4 if enemy_type == "mecha_golem" else 6
			if not _strike_spent and frame >= mini(release_frame, _attack_frames - 1) and player:
				_strike_spent = true
				_fire_projectile(player)
		Attack.SUMMON:
			if not _strike_spent and progress >= 0.75:
				_strike_spent = true
				_summoned = true
				_spawn_wraiths()
		_:
			if _attack == Attack.SWEEP and frame >= 3 and frame <= 7:
				_move_horizontal(_attack_dir * dash_speed * 1.35 * delta)
			elif _attack == Attack.SLAM and frame >= 2 and frame <= 5:
				_move_horizontal(_attack_dir * dash_speed * 0.85 * delta)
			elif enemy_type == "hooded_knight" and progress >= 0.18 and progress < 0.52:
				_move_horizontal(_attack_dir * dash_speed * 0.70 * delta)
			if not _strike_spent and _is_strike_frame(frame, progress):
				_try_strike(player)

	# Player damage can synchronously stagger this enemy through the parry callback.
	if _state == State.ATTACK and not is_dead and progress >= 1.0:
		if enemy_type in ["mecha_golem", "undead_executioner"] and not arena_perches.is_empty():
			_ground_attack_count += 1
		_state = State.RECOVERY
		_state_time = 0.0
		attack_cooldown = 0.0
		_play_idle()
		_set_facing(_attack_dir)

func _is_strike_frame(frame: int, progress: float) -> bool:
	if enemy_type in CLAW_WINDOWS:
		var window: Vector2 = CLAW_WINDOWS[enemy_type]
		return progress >= window.x and progress <= window.y
	match enemy_type:
		"skeleton":
			return frame >= 7 and frame <= 11
		"hooded_knight":
			return progress >= 0.30 and progress <= 0.60
		"undead_executioner":
			if _attack == Attack.SWEEP:
				return frame >= 4 and frame <= 7
			return frame >= 5 and frame <= 8
		"mecha_golem":
			return frame >= 4 and frame <= 6
	return progress >= 0.25 and progress <= 0.60

func _attack_reach(attack: Attack) -> float:
	match attack:
		Attack.SLAM:
			return hit_radius + 43.0
		Attack.SWEEP:
			return hit_radius + 60.0
	if enemy_type == "undead_executioner":
		return hit_radius + 34.0
	if enemy_type == "hooded_knight":
		return hit_radius + 23.0
	return hit_radius + 18.0

func _attack_start_range(attack: Attack) -> float:
	var reach := _attack_reach(attack)
	if enemy_type == "hell_hound":
		return reach + 32.0
	if enemy_type == "burning_ghoul":
		return reach + 16.0
	return reach

func _strike_height() -> float:
	return 46.0 if enemy_type in ["mecha_golem", "undead_executioner", "hell_hound"] else 30.0

func _try_strike(player: Node2D) -> void:
	if not player or not player.has_method("take_damage"):
		return
	var relative := player.global_position - global_position
	var forward := relative.x * _attack_dir
	var min_forward := -14.0 if enemy_type == "hell_hound" else -4.0
	if forward < min_forward or forward > _attack_reach(_attack) or absf(relative.y) > _strike_height():
		return
	if _has_line_of_sight(player):
		_strike_spent = true
		player.call("take_damage", 1.0, global_position, self)

func _fire_projectile(player: Node2D) -> void:
	var shot := ParryProjectile.new()
	shot.caster = self
	shot.target = player
	var muzzle := global_position + Vector2(_attack_dir * (hit_radius + 2.0), -12.0)
	var aim := player.global_position + Vector2(0.0, -10.0)
	var speed := 155.0 if enemy_type == "mecha_golem" else (185.0 if enemy_type == "undead_executioner" else 110.0)
	shot.velocity = muzzle.direction_to(aim) * speed
	if shot.velocity.is_zero_approx():
		shot.velocity = Vector2(_attack_dir * speed, 0.0)
	if enemy_type == "undead_executioner":
		shot.is_scythe_wave = true
	else:
		var frames := SpriteFrames.new()
		if enemy_type == "mecha_golem":
			_add_grid_anim(frames, "fly", GOLEM_DIR + "weapon PNG/arm_projectile_glowing.png", 3, 3, 9, 12.0, true)
		else:
			_add_strip_anim(frames, "fly", GP_DIR + "fireball.png", 3, 12.0, true)
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(0.55, 0.55) if enemy_type == "mecha_golem" else Vector2.ONE
		sprite.flip_h = shot.velocity.x < 0.0
		shot.add_child(sprite)
		sprite.play("fly")
	get_parent().add_child(shot)
	shot.global_position = muzzle
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		if enemy_type == "mecha_golem":
			sfx.play("golem_shot", -3.0)
		elif enemy_type == "undead_executioner":
			sfx.play("scythe_wave", -2.5)
	if enemy_type in ["mecha_golem", "undead_executioner"]:
		_track_encounter_spawn(shot)

func _begin_teleport_out() -> void:
	if arena_perches.is_empty():
		_resume_patrol()
		return
	var idx := randi() % arena_perches.size()
	if arena_perches.size() > 1 and idx == _last_perch_idx:
		idx = (idx + 1) % arena_perches.size()
	_last_perch_idx = idx
	_target_perch = arena_perches[idx]
	_state = State.TELEPORT_OUT
	_state_time = 0.0
	_perch_shots_fired = 0
	_perch_shot_timer = 0.45
	_perch_hits_taken = 0
	_perch_wraiths_summoned = false
	_spawn_teleport_sparks(global_position)
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play("boss_telegraph", -4.0)
	queue_redraw()

func _update_teleport_out() -> void:
	var p := clampf(_state_time / 0.38, 0.0, 1.0)
	if anim_sprite:
		anim_sprite.scale = _base_visual_scale * lerpf(1.0, 0.15, p)
		var base_c := _base_tint()
		anim_sprite.modulate = Color(base_c.r, base_c.g, base_c.b, 1.0 - p)
	queue_redraw()
	if _state_time >= 0.38:
		global_position = _target_perch
		reset_physics_interpolation()
		if anim_sprite:
			anim_sprite.scale = _base_visual_scale
			anim_sprite.modulate = _base_tint()
		_spawn_teleport_sparks(global_position)
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("mech_arm" if enemy_type == "mecha_golem" else "boss_telegraph", -3.0)
		_state = State.PERCH_ATTACK
		_state_time = 0.0
		_play_idle()
		queue_redraw()

func _update_perch_attack(delta: float, player: Node2D) -> void:
	if player:
		_attack_dir = -1.0 if player.global_position.x < global_position.x else 1.0
		_set_facing(_attack_dir)
	if enemy_type == "undead_executioner" and _phase_two and not _perch_wraiths_summoned and _state_time >= 0.3:
		_perch_wraiths_summoned = true
		_spawn_wraiths()
	if _perch_shots_fired < 2:
		_perch_shot_timer -= delta
		if _perch_shot_timer <= 0.32 and _perch_shot_timer > 0.0 and anim_sprite:
			var flash := 0.5 + 0.5 * cos(_state_time * TAU * 6.0)
			anim_sprite.modulate = Color(1.9, 0.45, 0.25).lerp(Color(2.2, 1.65, 0.55), flash)
		if _perch_shot_timer <= 0.0 and player:
			_perch_shots_fired += 1
			_perch_shot_timer = 0.95
			_restore_tint()
			if anim_sprite and anim_sprite.sprite_frames.has_animation("shoot"):
				anim_sprite.play("shoot")
			elif anim_sprite and anim_sprite.sprite_frames.has_animation("attack"):
				anim_sprite.play("attack")
			_fire_projectile(player)
	if _state_time >= 2.6 or (_perch_shots_fired >= 2 and _perch_shot_timer <= 0.45):
		_begin_plunge_return(player)

func _begin_plunge_return(player: Node2D) -> void:
	_state = State.PLUNGE_RETURN
	_state_time = 0.0
	var target_x := player.global_position.x if player else origin_pos.x
	_plunge_target_x = clampf(target_x, origin_pos.x - patrol_range, origin_pos.x + patrol_range)
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play("boss_telegraph", -4.0)
	queue_redraw()

func _update_plunge_return(player: Node2D) -> void:
	if anim_sprite:
		var flash := 0.5 + 0.5 * cos(_state_time * TAU * 7.0)
		anim_sprite.modulate = Color(1.8, 0.4, 0.25).lerp(Color(2.2, 1.7, 0.7), flash)
	queue_redraw()
	if _state_time >= 0.4:
		var gy := arena_ground_y if arena_ground_y > 0.0 else origin_pos.y
		global_position = Vector2(_plunge_target_x, gy)
		reset_physics_interpolation()
		_restore_tint()
		_spawn_teleport_sparks(global_position)
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("golem_slam" if enemy_type == "mecha_golem" else "mech_arm", -2.0)
		if player and player.has_method("trigger_camera_shake"):
			player.call("trigger_camera_shake", 6.5, 0.22)
		attack_cooldown = 0.7
		_resume_patrol()
		queue_redraw()

func _knockdown_from_perch() -> void:
	var gy := arena_ground_y if arena_ground_y > 0.0 else origin_pos.y
	global_position = Vector2(global_position.x, gy)
	reset_physics_interpolation()
	if anim_sprite:
		anim_sprite.scale = _base_visual_scale
	_spawn_teleport_sparks(global_position)
	_spawn_text_popup("GROUNDED!", Color(1.0, 0.85, 0.25))
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and player.has_method("trigger_camera_shake"):
		player.call("trigger_camera_shake", 6.5, 0.22)
	_state = State.PATROL
	apply_stagger(1.8)

func _spawn_teleport_sparks(world_pos: Vector2) -> void:
	var host := get_parent() if get_parent() else self
	var p := CPUParticles2D.new()
	p.z_index = 8
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 22
	p.lifetime = 0.4
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 155.0
	p.gravity = Vector2(0.0, 220.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var ramp := Gradient.new()
	if enemy_type == "mecha_golem":
		ramp.set_color(0, Color(1.0, 0.52, 0.16, 1.0))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.35, 0.10, 0.04, 0.0))
	else:
		ramp.set_color(0, Color(1.0, 0.18, 0.30, 1.0))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.22, 0.02, 0.06, 0.0))
	p.color_ramp = ramp
	host.add_child(p)
	p.global_position = world_pos + Vector2(0.0, -14.0)
	p.emitting = true
	get_tree().create_timer(0.55, true, false, true).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)

func _spawn_text_popup(msg: String, col: Color) -> void:
	var pop := Label.new()
	pop.text = msg
	pop.z_index = 45
	pop.position = global_position + Vector2(-42.0, -44.0)
	pop.add_theme_font_size_override("font_size", 11)
	pop.add_theme_color_override("font_color", col)
	pop.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 1.0))
	pop.add_theme_constant_override("shadow_offset_x", 1)
	pop.add_theme_constant_override("shadow_offset_y", 1)
	get_parent().add_child(pop)
	var tw := pop.create_tween()
	tw.tween_property(pop, "position:y", pop.position.y - 22.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pop, "modulate:a", 0.0, 0.65).set_delay(0.18)
	tw.finished.connect(pop.queue_free)

func _spawn_wraiths() -> void:
	for side in [-1.0, 1.0]:
		var wraith = get_script().new()
		wraith.enemy_type = "wisp"
		wraith.enemy_name = "WRAITH"
		wraith.max_health = 35.0
		wraith.move_speed = 45.0
		wraith.patrol_range = 75.0
		wraith.position = position + Vector2(side * 48.0, -27.0)
		wraith.collision_layer = collision_layer
		wraith.collision_mask = collision_mask
		var hurtbox := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 13.0
		hurtbox.shape = circle
		wraith.add_child(hurtbox)
		get_parent().add_child(wraith)
		_track_encounter_spawn(wraith)

func _track_encounter_spawn(node: Node2D) -> void:
	_encounter_spawns.append(node)
	node.tree_exited.connect(func(): _encounter_spawns.erase(node), CONNECT_ONE_SHOT)

func _clear_encounter_spawns() -> void:
	for node in _encounter_spawns:
		if is_instance_valid(node):
			node.hide()
			node.set_physics_process(false)
			node.queue_free()
	_encounter_spawns.clear()

func reset_encounter() -> void:
	if is_dead or not active:
		return
	_clear_encounter_spawns()
	position = origin_pos
	reset_physics_interpolation()
	current_health = max_health
	if label_node and label_node.visible:
		label_node.text = "%s (%d)" % [enemy_name, int(ceil(current_health))]
	if hp_bar_bg and hp_bar_fill:
		hp_bar_fill.size.x = hp_bar_bg.size.x
		hp_bar_bg.hide()
	patrol_dir = 1.0
	attack_cooldown = 1.8
	is_staggered = false
	stagger_timer = 0.0
	_phase_two = false
	_summoned = false
	_cleaves = 0
	_next_alternate = false
	_ground_attack_count = 0
	_perch_shots_fired = 0
	_perch_shot_timer = 0.0
	_perch_hits_taken = 0
	_perch_wraiths_summoned = false
	_phase2_teleport_triggered = false
	_last_perch_idx = -1
	_vy = 0.0
	_is_airborne = false
	if anim_sprite:
		anim_sprite.scale = _base_visual_scale
	_resume_patrol()
	_set_facing(patrol_dir)
	queue_redraw()

func _resume_patrol() -> void:
	_state = State.PATROL
	_state_time = 0.0
	_restore_tint()
	_play_idle()

func _play_idle() -> void:
	_reset_hound_pose()
	if anim_sprite and anim_sprite.sprite_frames.has_animation("idle"):
		anim_sprite.play("idle")

func _reset_hound_pose() -> void:
	if enemy_type == "hell_hound":
		anim_sprite.scale = _base_visual_scale
		anim_sprite.position.y = _base_visual_y

func _update_hound_physics(delta: float) -> void:
	var space := get_world_2d().direct_space_state
	var ray_from := global_position + Vector2(0.0, 6.0)
	var ray_to := global_position + Vector2(0.0, HOUND_FOOT_OFFSET + maxf(5.0, _vy * delta + 5.0))
	var q := PhysicsRayQueryParameters2D.create(ray_from, ray_to, 1)
	var hit := space.intersect_ray(q)
	if _vy >= 0.0 and not hit.is_empty():
		global_position.y = hit["position"].y - HOUND_FOOT_OFFSET
		_vy = 0.0
		_is_airborne = false
	else:
		_is_airborne = true
		_vy = minf(_vy + HOUND_GRAVITY * delta, 520.0)
		global_position.y += _vy * delta
	_check_spike_hazard()

func _check_spike_hazard() -> void:
	if is_dead:
		return
	if global_position.y > origin_pos.y + 420.0:
		_trigger_spike_death()
		return
	var feet := global_position + Vector2(0.0, 12.0)
	for sp in get_tree().get_nodes_in_group("hazards_spikes"):
		if not (sp is Area2D) or not is_instance_valid(sp):
			continue
		var cs := sp.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not cs or not (cs.shape is RectangleShape2D):
			continue
		var half := (cs.shape as RectangleShape2D).size * 0.5 + Vector2(10.0, 10.0)
		if absf(sp.rotation) > 0.5:
			half = Vector2(half.y, half.x)
		var d: Vector2 = (feet - sp.global_position).abs()
		if d.x <= half.x and d.y <= half.y:
			_trigger_spike_death()
			return

func _trigger_spike_death() -> void:
	if is_dead:
		return
	_spawn_teleport_sparks(global_position)
	_spawn_text_popup("IMPALED!", Color(1.0, 0.25, 0.25))
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play("crit_hit", -3.0)
	_die()

func _has_line_of_sight(target: Node2D) -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -14.0), target.global_position + Vector2(0.0, -14.0), 1)
	var hit := space.intersect_ray(q)
	return hit.is_empty() or hit.get("collider") == target

func _set_facing(dir_x: float) -> void:
	if anim_sprite and absf(dir_x) > 0.05:
		var faces_left_by_default := enemy_type in ["gothic_skeleton", "burning_ghoul", "hell_hound", "flying_demon", "nightmare_boss"]
		anim_sprite.flip_h = (dir_x > 0.0) if faces_left_by_default else (dir_x < 0.0)

func _base_tint() -> Color:
	if is_main_boss or enemy_type == "boss_overlord":
		return Color(1.12, 0.72, 0.78)
	if enemy_type == "skeleton_guard":
		return Color(0.92, 0.85, 1.15)
	return Color.WHITE

func _set_tint(color: Color) -> void:
	if _hit_flash and _hit_flash.is_valid():
		_hit_flash.kill()
	if anim_sprite:
		anim_sprite.modulate = color

func _restore_tint() -> void:
	_set_tint(_base_tint())

func _show_crit() -> void:
	var popup := Label.new()
	popup.text = "CRIT!"
	popup.add_theme_color_override("font_color", Color("ffde56"))
	popup.add_theme_color_override("font_outline_color", Color("431420"))
	popup.add_theme_constant_override("outline_size", 4)
	popup.z_index = 50
	get_parent().add_child(popup)
	popup.global_position = global_position - Vector2(popup.get_minimum_size().x * 0.5, 76)
	var rise := popup.create_tween()
	rise.tween_property(popup, "position:y", -24.0, 0.65).as_relative()
	rise.parallel().tween_property(popup, "modulate:a", 0.0, 0.35).set_delay(0.30)
	rise.finished.connect(popup.queue_free)

func take_damage(amount: float = 22.0, from_reflected: bool = false) -> void:
	if is_dead or not active:
		return
	if from_reflected and enemy_type in ["mecha_golem", "undead_executioner"]:
		amount = 32.0 if enemy_type == "mecha_golem" else 36.0
	elif is_staggered:
		amount *= 1.75
		is_staggered = false
		_restore_tint()
		_show_crit()
	current_health = maxf(0.0, current_health - amount)
	var crossed_phase2 := false
	if enemy_type == "undead_executioner" and current_health > 0.0 and current_health <= max_health * 0.5:
		_phase_two = true
		if not _phase2_teleport_triggered and not arena_perches.is_empty():
			_phase2_teleport_triggered = true
			crossed_phase2 = true
	if label_node and label_node.visible:
		label_node.text = "%s (%d)" % [enemy_name, int(ceil(current_health))]
	if hp_bar_bg and hp_bar_fill:
		hp_bar_bg.visible = true
		hp_bar_fill.size.x = 34.0 * clampf(current_health / maxf(1.0, max_health), 0.0, 1.0)

	_spawn_damage_popup(amount)

	if anim_sprite and _state != State.WINDUP:
		if _hit_flash and _hit_flash.is_valid():
			_hit_flash.kill()
		_hit_flash = create_tween()
		anim_sprite.modulate = Color(2.6, 2.6, 2.6, 1.0)
		_hit_flash.tween_property(anim_sprite, "modulate", _base_tint(), 0.16)

	if current_health <= 0.0:
		_die()
		return

	if _state == State.PERCH_ATTACK:
		_perch_hits_taken += 1
		if from_reflected or _perch_hits_taken >= 2:
			_knockdown_from_perch()
			return
	elif crossed_phase2 and _state not in [State.TELEPORT_OUT, State.PERCH_ATTACK, State.PLUNGE_RETURN]:
		_ground_attack_count = 0
		_begin_teleport_out()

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
	_reset_hound_pose()
	_clear_encounter_spawns()
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if hp_bar_bg:
		hp_bar_bg.visible = false
	_restore_tint()
	queue_redraw()
	if enemy_type in ["mecha_golem", "undead_executioner"]:
		_run_boss_slow_death()
		return
	if is_main_boss:
		var sfx := get_node_or_null("/root/SfxSynth")
		if sfx and sfx.has_method("play"):
			sfx.play("boss_defeat", -2.0)
	emit_signal("defeated", self)
	if anim_sprite and anim_sprite.sprite_frames.has_animation("death"):
		anim_sprite.play("death")
		anim_sprite.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.25, 0.2), 0.25)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tw.finished.connect(queue_free)

func _run_boss_slow_death() -> void:
	get_tree().call_group("level_controller", "on_boss_death_started")
	_death_slowmo_active = true
	Engine.time_scale = 0.25
	var pl := get_tree().get_first_node_in_group("player")
	if is_instance_valid(pl) and pl.has_method("trigger_camera_shake"):
		pl.call("trigger_camera_shake", 11.0, 0.65)
	var sfx := get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play("boss_roar_colossus" if enemy_type == "mecha_golem" else "boss_roar_executioner", -1.5)
		sfx.play("boss_defeat", -2.5)
	_spawn_teleport_sparks(global_position)
	await get_tree().create_timer(0.35, true, false, true).timeout
	if _death_slowmo_active:
		_death_slowmo_active = false
		Engine.time_scale = 1.0
	if not is_inside_tree():
		return
	if anim_sprite and anim_sprite.sprite_frames.has_animation("death"):
		anim_sprite.speed_scale = 0.42
		anim_sprite.play("death")
		get_tree().create_timer(0.65, true, false, true).timeout.connect(func():
			if is_instance_valid(self) and is_inside_tree():
				_spawn_teleport_sparks(global_position)
		)
		await anim_sprite.animation_finished
	else:
		for step in range(8):
			if not is_inside_tree():
				return
			position.x += (-3.0 if step % 2 == 0 else 3.0)
			if anim_sprite:
				anim_sprite.modulate = Color(2.4, 1.4, 0.6) if step % 2 == 0 else _base_tint()
			if step % 3 == 0:
				_spawn_teleport_sparks(global_position)
			await get_tree().create_timer(0.24, true, false, true).timeout
	if not is_inside_tree():
		return
	_spawn_teleport_sparks(global_position)
	await get_tree().create_timer(1.1, true, false, true).timeout
	if not is_inside_tree():
		return
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.45)
	await fade.finished
	if not is_inside_tree():
		return
	get_tree().call_group("level_controller", "on_boss_death_finished")
	emit_signal("defeated", self)
	queue_free()


class ParryProjectile extends Area2D:
	const HIT_RADIUS := 18.0
	const REFLECTED_DAMAGE := 140.0

	var caster: Area2D
	var target: Node2D
	var velocity := Vector2.ZERO
	var reflected := false
	var is_scythe_wave := false
	var lifetime := 3.0
	var _slowmo_notified := false

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 0
		monitoring = false
		monitorable = false
		z_index = 6

	# The player receives this projectile as the damage source for the parry callback.
	func apply_stagger(_duration: float = 1.5) -> void:
		if reflected or not is_instance_valid(caster):
			return
		reflected = true
		lifetime = 3.0
		velocity = global_position.direction_to(_caster_center()) * velocity.length() * 1.8
		if get_child_count() > 0:
			var sprite := get_child(0) as AnimatedSprite2D
			if sprite:
				sprite.modulate = Color(1.3, 1.85, 1.25)
				sprite.flip_h = velocity.x < 0.0
		queue_redraw()

	func _draw() -> void:
		if not is_scythe_wave:
			return
		var ang_base := velocity.angle()
		var col := Color(0.45, 1.0, 0.65, 0.95) if reflected else Color(0.95, 0.10, 0.24, 0.95)
		var core := Color(0.88, 1.0, 0.92, 0.95) if reflected else Color(0.08, 0.01, 0.04, 0.95)
		var pts := PackedVector2Array()
		var steps := 10
		for i in range(steps + 1):
			var a := ang_base + lerpf(-1.05, 1.05, float(i) / float(steps))
			pts.append(Vector2(cos(a), sin(a)) * 15.0)
		for i in range(steps, -1, -1):
			var a := ang_base + lerpf(-1.05, 1.05, float(i) / float(steps))
			pts.append(Vector2(cos(a), sin(a)) * 8.5 - Vector2(cos(ang_base), sin(ang_base)) * 4.5)
		draw_colored_polygon(pts, col)
		draw_arc(Vector2.ZERO, 12.0, ang_base - 0.85, ang_base + 0.85, 12, core, 2.2)

	func _physics_process(delta: float) -> void:
		lifetime -= delta
		if lifetime <= 0.0 or not is_instance_valid(caster) or caster.get("is_dead"):
			queue_free()
			return
		var victim: Node2D = caster if reflected else target
		if not is_instance_valid(victim) or victim.get("is_dead"):
			queue_free()
			return

		var center := _caster_center() if reflected else victim.global_position + Vector2(0.0, -10.0)
		if reflected:
			velocity = global_position.direction_to(center) * velocity.length()
			if get_child_count() > 0:
				var sprite := get_child(0) as AnimatedSprite2D
				if sprite:
					sprite.flip_h = velocity.x < 0.0
		if is_scythe_wave:
			queue_redraw()
		var next_position := global_position + velocity * delta
		var query := PhysicsRayQueryParameters2D.create(global_position, next_position, 1)
		var wall := get_world_2d().direct_space_state.intersect_ray(query)
		if not wall.is_empty() and wall.get("collider") != victim:
			queue_free()
			return

		var closest := Geometry2D.get_closest_point_to_segment(center, global_position, next_position)
		var radius := maxf(HIT_RADIUS, float(caster.get("hit_radius"))) if reflected else HIT_RADIUS
		global_position = next_position
		if not reflected and not _slowmo_notified and is_instance_valid(target):
			if global_position.distance_to(center) <= 95.0:
				_slowmo_notified = true
				get_tree().call_group("level_controller", "on_parryable_projectile_near", caster)
		if closest.distance_squared_to(center) > radius * radius:
			return
		if reflected:
			caster.call("take_damage", REFLECTED_DAMAGE, true)
			queue_free()
		elif victim.has_method("take_damage"):
			victim.call("take_damage", 1.0, global_position, self)
			if not reflected:
				queue_free()

	func _caster_center() -> Vector2:
		return caster.global_position + Vector2(0.0, -12.0)
