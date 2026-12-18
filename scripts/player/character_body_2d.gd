extends CharacterBody2D

signal health_changed(current_hp, max_hp)
signal rokto_changed(current: float, max_val: float)
signal berserk_state_changed(active: bool)
signal player_died
signal parry_succeeded
signal jumped
signal dashed
signal sword_hit_landed
signal player_damaged

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

const CHARACTER_NAME = "Nabab AKA N'"

# Combat stats
const MAX_HEALTH: float = 5.0
const ATTACK_DAMAGE: float = 22.0
const ATTACK_RANGE: float = 46.0
const MECH_ARM_DAMAGE: float = 55.0
const MECH_ARM_RADIUS: float = 96.0

# Movement physics (matched to The Fallen Crown's deliberate Castlevania pace)
const MOVE_SPEED: float = 158.0
const DODGE_SPEED: float = 110.0
const DASH_TELEPORT_DIST: float = 96.0
const WALL_TELEPORT_DIST_Y: float = 76.0
const JUMP_VELOCITY: float = -430.0
const DOUBLE_JUMP_VELOCITY: float = -385.0
const MAX_AIR_JUMPS: int = 1
const GRAVITY: float = 1020.0
const ACCELERATION: float = 1600.0
const FRICTION: float = 2400.0
const AIR_ACCEL: float = 1100.0
const WALL_SLIDE_SPEED: float = 20.0
const WALL_STICK_GRAVITY: float = 80.0
const WALL_JUMP_VELOCITY_Y: float = -400.0
const WALL_JUMP_SPEED_X: float = 220.0
const WALL_CLIMB_PUSH_X: float = 48.0
const WALL_COYOTE_TIME: float = 0.14
const WALL_JUMP_LOCK_TIME: float = 0.18
const WALL_CLIMB_LOCK_TIME: float = 0.28
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER_TIME: float = 0.12

# States enum
enum State {
	IDLE,
	WALK,
	SPRINT,
	JUMP,
	WALL_SLIDE,
	DODGE,
	ATTACK,
	MECH_ARM,
	PARRY,
	HURT,
	DEAD,
	HEAL
}

var current_state: State = State.IDLE
var current_health: float = MAX_HEALTH
var is_dead: bool = false
var is_invulnerable: bool = false
var invulnerable_timer: float = 0.0
var controls_locked: bool = false

# Compatibility flags for level scripts
var is_attacking: bool = false
var is_dodging: bool = false
var is_taunting: bool = false

# Action timers
var dodge_timer: float = 0.0
var dodge_dir: float = 1.0
var attack_timer: float = 0.0
const MAX_ROKTO := 100.0
var rokto: float = 0.0
var dash_cooldown: float = 0.0
var is_berserk: bool = false:
	set(value):
		var changed := (is_berserk != value)
		is_berserk = value
		if purple_glow_sprite:
			purple_glow_sprite.visible = value
		if _outline_material:
			_outline_material.set_shader_parameter("outline_color", BERSERK_OUTLINE if value else NORMAL_OUTLINE)
		if changed:
			berserk_state_changed.emit(value)
var berserk_timer: float = 0.0
var lore_in_range: Callable
var _hitstop_timer: SceneTreeTimer
var _burst_pending := false
var _crescent_spawned_on_swing := false

# Combat targets
var current_attack_damaged: Array = []
var shockwave_active: bool = false
var shockwave_radius: float = 16.0
var shockwave_alpha: float = 1.0
var shockwave_center: Vector2 = Vector2.ZERO

@export var use_flat_ground_clamp: bool = false
@export var wall_jump_enabled: bool = false
@export var bonus_attack_damage: float = 0.0

var wall_coyote_timer: float = 0.0
var last_wall_normal_x: float = 0.0
var wall_jump_lock_timer: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var air_jumps_remaining: int = MAX_AIR_JUMPS

var slam_particles: CPUParticles2D = null
var wall_dust_particles: CPUParticles2D = null
var deflect_particles: CPUParticles2D = null
var purple_glow_sprite: Sprite2D = null

const DEFLECT_SPARK_DURATION := 0.15
var _deflect_spark_time := 0.0
var _deflect_spark_position := Vector2.ZERO

var camera_shake_strength: float = 0.0
var camera_shake_timer: float = 0.0
var camera_shake_duration: float = 0.0
var _shake_cam: Camera2D = null
const NORMAL_OUTLINE := Color(0.36, 0.06, 0.11, 0.52)
const BERSERK_OUTLINE := Color(1.65, 0.12, 0.28, 0.95)
var _outline_material: ShaderMaterial
var _base_sprite_scale: Vector2
var _scale_tween: Tween = null
var _flash_tween: Tween = null

func _ready():
	add_to_group("player")
	collision_layer = 4
	collision_mask = 1
	current_health = MAX_HEALTH

	_setup_particles()

	if animated_sprite:
		_base_sprite_scale = animated_sprite.scale
		if not animated_sprite.animation_finished.is_connected(_on_animation_finished):
			animated_sprite.animation_finished.connect(_on_animation_finished)
		if not animated_sprite.frame_changed.is_connected(_on_frame_changed):
			animated_sprite.frame_changed.connect(_on_frame_changed)
		var outline_shader := load("res://scripts/player/player_outline.gdshader") as Shader
		if outline_shader:
			_outline_material = ShaderMaterial.new()
			_outline_material.shader = outline_shader
			_outline_material.set_shader_parameter("outline_color", BERSERK_OUTLINE if is_berserk else NORMAL_OUTLINE)
			animated_sprite.material = _outline_material

	visible = true
	change_state(State.IDLE)
	if use_flat_ground_clamp:
		position.y = 0.0
	emit_signal("health_changed", current_health, MAX_HEALTH)

func _setup_particles():
	slam_particles = CPUParticles2D.new()
	slam_particles.name = "SlamParticles"
	slam_particles.emitting = false
	slam_particles.one_shot = true
	slam_particles.explosiveness = 1.0
	slam_particles.amount = 36
	slam_particles.lifetime = 0.5
	slam_particles.direction = Vector2(0, -1)
	slam_particles.spread = 80.0
	slam_particles.initial_velocity_min = 100.0
	slam_particles.initial_velocity_max = 240.0
	slam_particles.gravity = Vector2(0, 360.0)
	slam_particles.scale_amount_min = 2.5
	slam_particles.scale_amount_max = 5.0
	var slam_ramp = Gradient.new()
	slam_ramp.set_color(0, Color(0.3, 1.0, 1.0, 1.0))
	slam_ramp.add_point(0.5, Color(1.0, 0.85, 0.3, 0.9))
	slam_ramp.set_color(slam_ramp.get_point_count() - 1, Color(0.2, 0.4, 1.0, 0.0))
	slam_particles.color_ramp = slam_ramp
	add_child(slam_particles)

	wall_dust_particles = CPUParticles2D.new()
	wall_dust_particles.name = "WallDustParticles"
	wall_dust_particles.emitting = false
	wall_dust_particles.one_shot = false
	wall_dust_particles.amount = 14
	wall_dust_particles.lifetime = 0.32
	wall_dust_particles.direction = Vector2(0, -1)
	wall_dust_particles.spread = 45.0
	wall_dust_particles.initial_velocity_min = 18.0
	wall_dust_particles.initial_velocity_max = 42.0
	wall_dust_particles.gravity = Vector2(0, 120.0)
	wall_dust_particles.scale_amount_min = 1.5
	wall_dust_particles.scale_amount_max = 3.0
	wall_dust_particles.color = Color(0.75, 0.78, 0.85, 0.65)
	add_child(wall_dust_particles)

	deflect_particles = CPUParticles2D.new()
	deflect_particles.name = "DeflectParticles"
	deflect_particles.emitting = false
	deflect_particles.one_shot = true
	deflect_particles.explosiveness = 1.0
	deflect_particles.amount = 24
	deflect_particles.lifetime = 0.36
	deflect_particles.direction = Vector2(0, -1)
	deflect_particles.spread = 180.0
	deflect_particles.initial_velocity_min = 90.0
	deflect_particles.initial_velocity_max = 210.0
	deflect_particles.gravity = Vector2(0, 220.0)
	deflect_particles.scale_amount_min = 2.0
	deflect_particles.scale_amount_max = 4.2
	var deflect_ramp = Gradient.new()
	deflect_ramp.set_color(0, Color(1.0, 0.95, 0.55, 1.0))
	deflect_ramp.add_point(0.45, Color(0.45, 0.95, 1.0, 0.95))
	deflect_ramp.set_color(deflect_ramp.get_point_count() - 1, Color(0.3, 0.7, 1.0, 0.0))
	deflect_particles.color_ramp = deflect_ramp
	add_child(deflect_particles)

	_setup_purple_glow()

func _setup_purple_glow():
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.10, 0.23, 0.28),
		Color(0.75, 0.04, 0.14, 0.10),
		Color(0.60, 0.02, 0.09, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 96
	tex.height = 96
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	purple_glow_sprite = Sprite2D.new()
	purple_glow_sprite.name = "BerserkAura"
	purple_glow_sprite.visible = is_berserk
	purple_glow_sprite.texture = tex
	purple_glow_sprite.material = mat
	purple_glow_sprite.position = Vector2(0.0, -19.0)
	purple_glow_sprite.z_index = -1
	add_child(purple_glow_sprite)

func _physics_process(delta: float):
	_update_timers(delta)
	_update_camera_shake(delta)
	_update_sprite_wall_alignment(delta)
	if purple_glow_sprite and is_berserk:
		var glow_pulse := 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.003)
		purple_glow_sprite.scale = Vector2(glow_pulse, glow_pulse)
	if current_state != State.ATTACK:
		_crescent_spawned_on_swing = false

	if _deflect_spark_time > 0.0:
		_deflect_spark_time = maxf(0.0, _deflect_spark_time - delta)
		queue_redraw()
	if shockwave_active:
		queue_redraw()

	if is_dead or current_state == State.DEAD:
		if wall_dust_particles:
			wall_dust_particles.emitting = false
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		_apply_gravity(delta)
		move_and_slide()
		_clamp_ground()
		return

	if controls_locked:
		if wall_dust_particles:
			wall_dust_particles.emitting = false
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		_apply_gravity(delta)
		if current_state != State.IDLE and _is_grounded():
			change_state(State.IDLE)
		move_and_slide()
		_clamp_ground()
		return

	# Consume buffered jump when landing or touching/coyote-on-wall
	if jump_buffer_timer > 0.0:
		if can_wall_jump():
			wall_jump()
		elif can_jump():
			jump()

	# State physics
	match current_state:
		State.IDLE, State.WALK, State.SPRINT:
			_handle_ground_movement(delta)

		State.JUMP:
			_handle_air_movement(delta)

		State.WALL_SLIDE:
			_handle_wall_slide_movement(delta)

		State.DODGE:
			velocity.x = dodge_dir * DODGE_SPEED
			velocity.y = minf(velocity.y, 0.0)
			dodge_timer -= delta
			if dodge_timer <= 0.0:
				is_dodging = false
				is_invulnerable = false
				if animated_sprite:
					animated_sprite.speed_scale = 1.0
				if _is_grounded():
					change_state(State.IDLE)
				else:
					change_state(State.JUMP)

		State.ATTACK, State.MECH_ARM, State.PARRY, State.HEAL:
			if _is_grounded():
				velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, AIR_ACCEL * 0.5 * delta)
			attack_timer -= delta
			if attack_timer <= 0.0:
				_finish_burst()
				is_attacking = false
				is_taunting = false
				if _is_grounded():
					change_state(State.IDLE)
				else:
					change_state(State.JUMP)

		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	# Apply gravity whenever off the ground (wall-slide uses reduced stick gravity)
	_apply_gravity(delta)

	move_and_slide()
	_clamp_ground()
	_check_wall_stick()

func _is_grounded() -> bool:
	if use_flat_ground_clamp:
		return position.y >= 0.0 or is_on_floor()
	return is_on_floor()

func _apply_gravity(delta: float):
	if current_state == State.WALL_SLIDE:
		if velocity.y < 0.0:
			velocity.y += GRAVITY * delta
		else:
			velocity.y = min(velocity.y + WALL_STICK_GRAVITY * delta, WALL_SLIDE_SPEED)
		return

	if use_flat_ground_clamp:
		if position.y < 0.0 or not is_on_floor():
			velocity.y += GRAVITY * delta
		elif velocity.y > 0.0:
			velocity.y = 0.0
	else:
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		elif velocity.y > 0.0:
			velocity.y = 0.0

func _clamp_ground():
	if use_flat_ground_clamp:
		if position.y >= 0.0:
			position.y = 0.0
			if velocity.y > 0.0:
				velocity.y = 0.0
			if current_state in [State.JUMP, State.WALL_SLIDE]:
				var move_input = _get_horizontal_input()
				if move_input != 0.0:
					change_state(State.SPRINT)
				else:
					change_state(State.IDLE)
	else:
		if is_on_floor():
			coyote_timer = COYOTE_TIME
			air_jumps_remaining = MAX_AIR_JUMPS
			if velocity.y > 0.0:
				velocity.y = 0.0
			if current_state in [State.JUMP, State.WALL_SLIDE]:
				var move_input = _get_horizontal_input()
				if move_input != 0.0:
					change_state(State.SPRINT)
				else:
					change_state(State.IDLE)
		elif current_state in [State.IDLE, State.WALK, State.SPRINT]:
			change_state(State.JUMP)

func _is_pressing_down() -> bool:
	return Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down")

func _check_wall_stick():
	if not wall_jump_enabled or _is_grounded():
		if wall_dust_particles:
			wall_dust_particles.emitting = false
		if current_state == State.WALL_SLIDE and _is_grounded():
			change_state(State.IDLE)
		return

	if _is_pressing_down():
		if wall_dust_particles:
			wall_dust_particles.emitting = false
		if current_state == State.WALL_SLIDE:
			change_state(State.JUMP)
		return

	var move_input = _get_horizontal_input()
	if is_on_wall():
		var wn = get_wall_normal()
		if abs(wn.x) > 0.7:
			var pressing_into_wall = (move_input != 0.0 and sign(move_input) == -sign(wn.x))
			var hit_opposite_wall = (absf(last_wall_normal_x) > 0.5 and signf(wn.x) != signf(last_wall_normal_x))
			if current_state == State.WALL_SLIDE:
				last_wall_normal_x = wn.x
				wall_coyote_timer = WALL_COYOTE_TIME
			elif current_state == State.JUMP and (wall_jump_lock_timer <= 0.0 or hit_opposite_wall) and pressing_into_wall:
				last_wall_normal_x = wn.x
				wall_coyote_timer = WALL_COYOTE_TIME
				wall_jump_lock_timer = 0.0
				air_jumps_remaining = MAX_AIR_JUMPS
				if velocity.y > WALL_SLIDE_SPEED:
					velocity.y = WALL_SLIDE_SPEED
				change_state(State.WALL_SLIDE)
	elif current_state == State.WALL_SLIDE:
		change_state(State.JUMP)

	if wall_dust_particles:
		wall_dust_particles.emitting = (current_state == State.WALL_SLIDE)
		if current_state == State.WALL_SLIDE:
			wall_dust_particles.position = Vector2(-last_wall_normal_x * 8.0, -18.0)

func _update_timers(delta: float):
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
		if invulnerable_timer <= 0.0 and current_state != State.DODGE:
			is_invulnerable = false

	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if is_berserk:
		berserk_timer = maxf(0.0, berserk_timer - delta)
		if berserk_timer == 0.0:
			is_berserk = false
			match current_state:
				State.IDLE: play_anim("idle")
				State.WALK: play_anim("walk")
				State.SPRINT: play_anim("sprint")

	if wall_coyote_timer > 0.0:
		wall_coyote_timer -= delta
	if wall_jump_lock_timer > 0.0:
		wall_jump_lock_timer -= delta
	if coyote_timer > 0.0:
		coyote_timer -= delta
	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta

func _get_horizontal_input() -> float:
	var move = 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right") or (InputMap.has_action("walk") and Input.is_action_pressed("walk")):
		move += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left"):
		move -= 1.0
	return move

func _handle_ground_movement(delta: float):
	var move_input = _get_horizontal_input()

	if move_input != 0.0:
		velocity.x = move_toward(velocity.x, move_input * MOVE_SPEED, ACCELERATION * delta)
		if animated_sprite:
			animated_sprite.flip_h = (move_input < 0.0)
		if current_state != State.SPRINT:
			change_state(State.SPRINT)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		if abs(velocity.x) < 5.0:
			velocity.x = 0.0
			if current_state != State.IDLE:
				change_state(State.IDLE)

func _handle_air_movement(delta: float):
	if wall_jump_lock_timer > 0.0:
		return
	var move_input = _get_horizontal_input()
	if move_input != 0.0:
		velocity.x = move_toward(velocity.x, move_input * MOVE_SPEED, AIR_ACCEL * delta)
		if animated_sprite:
			animated_sprite.flip_h = (move_input < 0.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, AIR_ACCEL * 0.4 * delta)

	# Keep jump animation smooth without snapping early frames
	if animated_sprite and animated_sprite.animation == "jump":
		if velocity.y > 120.0 and animated_sprite.frame < 4:
			animated_sprite.frame = 4
		elif velocity.y > -40.0 and velocity.y <= 120.0 and animated_sprite.frame < 3:
			animated_sprite.frame = 3
	elif animated_sprite and animated_sprite.animation == "wall_dash" and not animated_sprite.is_playing():
		animated_sprite.play("jump")
		animated_sprite.frame = 3 if velocity.y <= 120.0 else 4

func _handle_wall_slide_movement(_delta: float):
	var move_input = _get_horizontal_input()
	if _is_pressing_down() or (move_input != 0.0 and sign(move_input) == sign(last_wall_normal_x)):
		# Pressing away or down detaches cleanly
		velocity.x = last_wall_normal_x * 90.0 if (move_input != 0.0 and sign(move_input) == sign(last_wall_normal_x)) else 0.0
		change_state(State.JUMP)
		return
	# Keep a gentle push against the wall so is_on_wall() remains true
	velocity.x = -last_wall_normal_x * 24.0
	if animated_sprite:
		animated_sprite.flip_h = (last_wall_normal_x < 0.0)
		animated_sprite.position.x = last_wall_normal_x * 13.0
		if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("wall_slide") and animated_sprite.animation != "wall_slide":
			animated_sprite.play("wall_slide")

func _unhandled_input(event: InputEvent):
	if controls_locked or is_dead or current_state in [State.DEAD, State.HEAL]:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		# Children can receive unhandled input before the level.
		if event.keycode == KEY_E and lore_in_range.is_valid() and lore_in_range.call():
			return
		if event.keycode == KEY_Q:
			blood_mend()
			return

	# Jump press & buffer: Space button (or W / ui_up)
	if (event is InputEventKey and event.is_pressed() and not event.is_echo() and (event.keycode == KEY_SPACE or event.keycode == KEY_W)) or event.is_action_pressed("ui_up") or (InputMap.has_action("jump") and event.is_action_pressed("jump")):
		jump_buffer_timer = JUMP_BUFFER_TIME
		if can_wall_jump():
			wall_jump()
			return
		if can_jump():
			jump()
			return
		if can_double_jump():
			double_jump()
			return

	# Variable jump height on release
	if (event is InputEventKey and event.is_released() and (event.keycode == KEY_SPACE or event.keycode == KEY_W)) or event.is_action_released("ui_up") or (InputMap.has_action("jump") and event.is_action_released("jump")):
		if not use_flat_ground_clamp and velocity.y < -120.0:
			velocity.y *= 0.65

	# Dash / Dodge: Shift button (or M / C)
	if (event is InputEventKey and event.is_pressed() and not event.is_echo() and (event.keycode == KEY_SHIFT or event.keycode == KEY_M or event.keycode == KEY_C)) or (InputMap.has_action("dodge") and event.is_action_pressed("dodge")):
		if can_act():
			dodge()
			return

	# Attack: LMB or J
	if (InputMap.has_action("sword") and event.is_action_pressed("sword")) or (event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventKey and event.is_pressed() and not event.is_echo() and event.keycode == KEY_J):
		if can_attack():
			attack()
			return

	# Berserk: T or K
	if (InputMap.has_action("mech arm_1") and event.is_action_pressed("mech arm_1")) or (event is InputEventKey and event.is_pressed() and not event.is_echo() and (event.keycode == KEY_T or event.keycode == KEY_K)):
		use_mech_arm()
		return

	# Parry Shield: RMB or E
	if (event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_RIGHT) or (event is InputEventKey and event.is_pressed() and not event.is_echo() and event.keycode == KEY_E) or (InputMap.has_action("parry") and event.is_action_pressed("parry")):
		if can_act():
			parry()
			return

func is_parrying() -> bool:
	return current_state == State.PARRY

func can_act() -> bool:
	return current_state in [State.IDLE, State.WALK, State.SPRINT, State.JUMP, State.WALL_SLIDE] and not controls_locked and not is_dead

func can_jump() -> bool:
	return (_is_grounded() or coyote_timer > 0.0 or current_state in [State.IDLE, State.WALK, State.SPRINT]) and not controls_locked and not is_dead

func can_double_jump() -> bool:
	return not use_flat_ground_clamp and not _is_grounded() and air_jumps_remaining > 0 and current_state == State.JUMP and not controls_locked and not is_dead

func can_wall_jump() -> bool:
	return wall_jump_enabled and not _is_grounded() and (current_state == State.WALL_SLIDE or wall_coyote_timer > 0.0) and abs(last_wall_normal_x) > 0.5 and not controls_locked and not is_dead

func can_attack() -> bool:
	return current_state in [State.IDLE, State.WALK, State.SPRINT, State.JUMP, State.WALL_SLIDE] and not controls_locked and not is_dead

func jump():
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	if not use_flat_ground_clamp and _is_grounded() and _is_pressing_down():
		# Dead Cells style drop-through one-way platform (push cleanly past 8px stone slab)
		position.y += 6.0
		velocity.y = 60.0
		change_state(State.JUMP)
		return
	change_state(State.JUMP)
	velocity.y = JUMP_VELOCITY
	jumped.emit()
	_play_sfx("jump", -5.0)
	_pulse_sprite_scale(Vector2(0.88, 1.14), 0.14)
	if animated_sprite:
		animated_sprite.stop()
		animated_sprite.play("jump")

func double_jump():
	air_jumps_remaining -= 1
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	change_state(State.JUMP)
	velocity.y = DOUBLE_JUMP_VELOCITY
	_spawn_afterimage(Color(0.75, 0.92, 1.4, 0.72))
	_play_sfx("jump", -6.0, 1.18)
	_pulse_sprite_scale(Vector2(0.86, 1.16), 0.14)
	if animated_sprite:
		animated_sprite.stop()
		animated_sprite.play("jump")

func _safe_teleport(motion: Vector2) -> Vector2:
	var col := move_and_collide(motion, true)
	var travel := col.get_travel() if col else motion
	global_position += travel
	return travel

func _spawn_afterimage(tint: Color) -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	var tex := animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)
	if not tex:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.flip_h = animated_sprite.flip_h
	ghost.global_position = animated_sprite.global_position
	ghost.scale = scale * animated_sprite.scale
	ghost.modulate = tint
	ghost.z_index = z_index - 1
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var parent_node := get_parent()
	if parent_node:
		parent_node.add_child(ghost)
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.finished.connect(ghost.queue_free)

func wall_jump():
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	wall_coyote_timer = 0.0
	air_jumps_remaining = MAX_AIR_JUMPS
	var move_input = _get_horizontal_input()
	var pressing_away = (move_input != 0.0 and sign(move_input) == sign(last_wall_normal_x))

	_spawn_afterimage(Color(0.75, 0.92, 1.5, 0.85))

	var motion := Vector2.ZERO
	if pressing_away:
		# Holding away from the wall: flash-teleport up & across the gap
		wall_jump_lock_timer = WALL_JUMP_LOCK_TIME
		motion = Vector2(last_wall_normal_x * 36.0, -WALL_TELEPORT_DIST_Y * 0.85)
		velocity.x = last_wall_normal_x * WALL_JUMP_SPEED_X
		velocity.y = -240.0
	else:
		# Clinging / neutral: flash-teleport straight upward along the wall
		wall_jump_lock_timer = 0.14
		motion = Vector2(-last_wall_normal_x * 4.0, -WALL_TELEPORT_DIST_Y)
		velocity.x = -last_wall_normal_x * WALL_CLIMB_PUSH_X
		velocity.y = -210.0

	_safe_teleport(motion)

	if animated_sprite:
		animated_sprite.flip_h = (last_wall_normal_x < 0.0)

	current_state = State.JUMP
	_play_sfx("dodge", -5.0, 1.25)
	_flash_sprite(Color(2.2, 2.5, 3.0, 1.0), 0.20)
	_pulse_sprite_scale(Vector2(0.84, 1.18), 0.16)
	if wall_dust_particles:
		wall_dust_particles.position = Vector2(-last_wall_normal_x * 6.0, -14.0)
		wall_dust_particles.emitting = true
	if animated_sprite:
		animated_sprite.stop()
		if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("wall_dash"):
			animated_sprite.play("wall_dash")
		else:
			animated_sprite.play("jump")

func attack():
	change_state(State.ATTACK)
	is_attacking = true
	attack_timer = 0.50
	current_attack_damaged.clear()
	_play_sfx("sword_swing", -5.0)
	_pulse_sprite_scale(Vector2(1.06, 0.96), 0.18)
	if animated_sprite:
		animated_sprite.stop()
		play_anim("sword")

func parry():
	change_state(State.PARRY)
	_play_sfx("parry_stance", -16.0)
	attack_timer = 0.68
	is_invulnerable = true
	invulnerable_timer = 0.68
	trigger_camera_shake(1.6, 0.12)
	_pulse_sprite_scale(Vector2(1.05, 0.96), 0.20)
	_flash_sprite(Color(1.35, 1.75, 2.0, 1.0), 0.22)
	if animated_sprite:
		animated_sprite.stop()
		animated_sprite.play("parry")

func dodge():
	if not is_berserk and dash_cooldown > 0.0:
		return
	dash_cooldown = 0.0 if is_berserk else 0.75
	var move_input = _get_horizontal_input()
	if move_input != 0.0:
		dodge_dir = signf(move_input)
	elif animated_sprite and animated_sprite.flip_h:
		dodge_dir = -1.0
	else:
		dodge_dir = 1.0

	var start_pos := global_position
	if not is_berserk:
		_spawn_afterimage(Color(1.4, 0.95, 2.2, 0.85))
	_safe_teleport(Vector2(dodge_dir * DASH_TELEPORT_DIST, 0.0))
	var end_pos := global_position

	if is_berserk:
		_execute_crimson_dash_slash(start_pos, end_pos)

	change_state(State.DODGE)
	dashed.emit()
	is_dodging = true
	dodge_timer = 0.22
	is_invulnerable = true
	invulnerable_timer = 0.30
	velocity.y = minf(velocity.y, 0.0)
	_play_sfx("dodge", -4.0, 1.15)
	_flash_sprite(Color(2.6, 0.45, 0.65, 1.0) if is_berserk else Color(2.6, 2.2, 3.0, 1.0), 0.22)
	_pulse_sprite_scale(Vector2(1.20, 0.86), 0.16)

	if animated_sprite:
		animated_sprite.flip_h = (dodge_dir < 0.0)
		animated_sprite.speed_scale = 2.0
		animated_sprite.stop()
		animated_sprite.play("dodge")

func _execute_crimson_dash_slash(start_pos: Vector2, end_pos: Vector2) -> void:
	if animated_sprite and animated_sprite.sprite_frames and get_parent():
		var tex := animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)
		if tex:
			for i in range(4):
				var t := float(i) / 3.0
				var ghost := Sprite2D.new()
				ghost.texture = tex
				ghost.flip_h = (dodge_dir < 0.0)
				ghost.global_position = start_pos.lerp(end_pos, t) + animated_sprite.position * scale
				ghost.scale = scale * animated_sprite.scale
				ghost.modulate = Color(2.4, 0.16, 0.28, 0.88 - t * 0.18)
				ghost.z_index = z_index - 1
				ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				get_parent().add_child(ghost)
				var tw := ghost.create_tween()
				tw.tween_property(ghost, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.finished.connect(ghost.queue_free)

	var seg_a := start_pos + Vector2(0.0, -18.0)
	var seg_b := end_pos + Vector2(0.0, -18.0)
	var hit_any := false
	var dash_damaged: Array = []
	for b in _collect_damage_targets():
		if not is_instance_valid(b) or b in dash_damaged:
			continue
		if "is_dead" in b and b.is_dead:
			continue
		if not b.has_method("take_damage") or ("active" in b and not b.active):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(b.global_position, seg_a, seg_b)
		var closest_feet := Geometry2D.get_closest_point_to_segment(b.global_position, start_pos, end_pos)
		var dist := minf(b.global_position.distance_to(closest), b.global_position.distance_to(closest_feet))
		if dist <= 26.0:
			b.take_damage(30.0)
			dash_damaged.append(b)
			hit_any = true
			if deflect_particles:
				deflect_particles.global_position = b.global_position + Vector2(0.0, -12.0)
				deflect_particles.restart()
	if hit_any:
		_play_sfx("crit_hit", -2.5)
		trigger_camera_shake(3.4, 0.10)

func add_rokto(delta: float) -> void:
	rokto = clampf(rokto + delta, 0.0, MAX_ROKTO)
	rokto_changed.emit(rokto, MAX_ROKTO)

func blood_mend() -> void:
	if rokto < 50.0 or current_health >= MAX_HEALTH or not can_act() or not _is_grounded():
		return
	add_rokto(-50.0)
	jump_buffer_timer = 0.0
	attack_timer = 0.45
	change_state(State.HEAL)
	current_health = minf(MAX_HEALTH, current_health + 1.0)
	health_changed.emit(current_health, MAX_HEALTH)
	_play_sfx("heal", -6.0)

func on_enemy_killed() -> void:
	if is_berserk:
		berserk_timer += 1.5
		current_health = minf(MAX_HEALTH, current_health + 1.0)
		health_changed.emit(current_health, MAX_HEALTH)
		_pop_floating_label("+1 BLOOD HEAL", Color(1.0, 0.28, 0.38))

func use_mech_arm():
	if not can_act() or is_berserk:
		return
	var duration := 0.0
	if rokto >= 100.0:
		add_rokto(-100.0)
		duration = 5.0
	elif current_health > 1.0:
		current_health -= 1.0
		health_changed.emit(current_health, MAX_HEALTH)
		_spawn_blood_burst_particles()
		_pop_floating_label("BLOOD SACRIFICE!", Color(1.0, 0.16, 0.24))
		duration = 5.0
	else:
		_pop_floating_label("NEED 100 ROKTO OR >1 HP", Color(0.90, 0.72, 0.76), 7)
		return

	is_berserk = true
	berserk_timer = duration
	dash_cooldown = 0.0
	_burst_pending = true
	change_state(State.MECH_ARM)
	_play_sfx("berserk_activate", -2.0)
	trigger_camera_shake(8.5, 0.28)
	is_taunting = true
	attack_timer = 1.15
	_pulse_sprite_scale(Vector2(0.95, 1.06), 0.20)
	Engine.time_scale = 0.05
	var hs_timer := get_tree().create_timer(0.08, true, false, true)
	_hitstop_timer = hs_timer
	hs_timer.timeout.connect(func():
		if _hitstop_timer == hs_timer:
			_hitstop_timer = null
			Engine.time_scale = 1.0
	)

func _pop_floating_label(msg: String, col: Color, font_px: int = 9) -> void:
	var host := get_parent() if get_parent() else self
	var lbl := Label.new()
	lbl.text = msg
	lbl.z_index = 50
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(140.0, 18.0)
	lbl.global_position = global_position + Vector2(-70.0, -48.0)
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	host.add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 20.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.15)
	tw.finished.connect(lbl.queue_free)

func _spawn_blood_burst_particles() -> void:
	var host := get_parent() if get_parent() else self
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0.0, -18.0)
	p.z_index = z_index + 1
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 28
	p.lifetime = 0.45
	p.spread = 180.0
	p.initial_velocity_min = 75.0
	p.initial_velocity_max = 185.0
	p.gravity = Vector2(0.0, 320.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.16, 0.24, 1.0))
	ramp.add_point(0.5, Color(0.72, 0.04, 0.10, 0.92))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.28, 0.01, 0.04, 0.0))
	p.color_ramp = ramp
	host.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)

func _finish_burst() -> void:
	if current_state == State.MECH_ARM and _burst_pending:
		_burst_pending = false
		execute_mech_arm_aoe()

func change_state(new_state: State):
	current_state = new_state
	if not animated_sprite:
		return

	if new_state != State.WALL_SLIDE:
		animated_sprite.position.x = 0.0

	match new_state:
		State.IDLE:
			play_anim("idle")
		State.WALK:
			play_anim("walk")
		State.SPRINT:
			play_anim("sprint")
		State.JUMP:
			animated_sprite.play("jump")
		State.WALL_SLIDE:
			if current_state == State.WALL_SLIDE:
				_play_sfx("cling", -8.0)
			if absf(last_wall_normal_x) > 0.5:
				animated_sprite.flip_h = (last_wall_normal_x < 0.0)
				animated_sprite.position.x = last_wall_normal_x * 13.0
			if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("wall_slide"):
				animated_sprite.play("wall_slide")
			else:
				# Temporary pose until dedicated wall-stick sprite is supplied
				animated_sprite.play("jump")
				animated_sprite.pause()
				animated_sprite.frame = 1
		State.DODGE:
			animated_sprite.play("dodge")
		State.ATTACK:
			play_anim("sword")
		State.MECH_ARM:
			play_anim("berserk_activate" if animated_sprite.sprite_frames.has_animation("berserk_activate") else "mech arm_1")
		State.HEAL:
			play_anim("heal")
		State.PARRY:
			animated_sprite.play("parry")
		State.HURT:
			animated_sprite.play("hurt")
		State.DEAD:
			animated_sprite.play("dead")

func _on_frame_changed():
	if current_state == State.ATTACK and animated_sprite.animation in [&"sword", &"berserk_attack"]:
		if animated_sprite.frame in [1, 2, 3]:
			check_sword_hit()
	elif current_state == State.MECH_ARM and animated_sprite.animation in [&"mech arm_1", &"berserk_activate"]:
		if animated_sprite.frame == mini(5, animated_sprite.sprite_frames.get_frame_count(animated_sprite.animation) - 1):
			_finish_burst()

func _on_animation_finished():
	_finish_burst()
	if animated_sprite:
		animated_sprite.speed_scale = 1.0
	if current_state in [State.ATTACK, State.MECH_ARM, State.PARRY, State.DODGE, State.HURT]:
		is_attacking = false
		is_dodging = false
		is_taunting = false
		if _is_grounded():
			change_state(State.IDLE)
		else:
			change_state(State.JUMP)

func _play_sfx(sfx_name: String, vol: float = -4.0, pitch: float = 1.0) -> void:
	var sfx = get_node_or_null("/root/SfxSynth")
	if sfx and sfx.has_method("play"):
		sfx.play(sfx_name, vol, pitch)

func _collect_damage_targets() -> Array:
	var targets := []
	for group_name in ["boss", "enemies"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if not node in targets:
				targets.append(node)
	return targets

func check_sword_hit():
	var space := get_world_2d().direct_space_state
	var facing_dir := -1.0 if (animated_sprite and animated_sprite.flip_h) else 1.0
	if is_berserk and not _crescent_spawned_on_swing:
		_crescent_spawned_on_swing = true
		_spawn_void_crescent_wave(facing_dir)
	var hit_origin := global_position + Vector2(0.0, -16.0)
	for b in _collect_damage_targets():
		if is_instance_valid(b) and not b in current_attack_damaged:
			if "is_dead" in b and b.is_dead:
				continue
			var extra_r := float(b.get("hit_radius")) if "hit_radius" in b else 16.0
			var to_boss_x: float = b.global_position.x - global_position.x
			var in_front := (to_boss_x * facing_dir) >= -6.0
			var dx := maxf(0.0, absf(to_boss_x) - extra_r)
			var dy := maxf(0.0, absf(b.global_position.y - hit_origin.y) - extra_r * 0.6)
			if in_front and dx <= ATTACK_RANGE and dy <= 28.0:
				var q := PhysicsRayQueryParameters2D.create(hit_origin, b.global_position + Vector2(0.0, -12.0), 1)
				var wall_hit := space.intersect_ray(q)
				if not wall_hit.is_empty():
					continue
				if b.has_method("take_damage") and ("active" not in b or b.active):
					var is_critical: bool = "is_staggered" in b and b.is_staggered
					b.take_damage((ATTACK_DAMAGE + bonus_attack_damage) * (1.5 if is_berserk else 1.0))
					sword_hit_landed.emit()
					add_rokto(15.0)
					current_attack_damaged.append(b)
					_play_sfx("crit_hit" if is_critical else "sword_hit", -3.0)
					trigger_camera_shake(2.6, 0.09)
					if deflect_particles:
						deflect_particles.global_position = b.global_position + Vector2(0.0, -12.0)
						deflect_particles.restart()

func execute_mech_arm_aoe():
	_play_sfx("mech_arm", -2.0)
	if slam_particles:
		slam_particles.global_position = global_position
		slam_particles.restart()

	trigger_camera_shake(4.8, 0.22)
	_pulse_sprite_scale(Vector2(1.14, 0.90), 0.18)
	_flash_sprite(Color(1.4, 2.2, 2.8, 1.0), 0.22)

	shockwave_active = true
	shockwave_radius = 20.0
	shockwave_alpha = 1.0
	shockwave_center = global_position

	for b in _collect_damage_targets():
		if is_instance_valid(b):
			if "is_dead" in b and b.is_dead:
				continue
			var extra_r := float(b.get("hit_radius")) if "hit_radius" in b else 0.0
			if maxf(0.0, global_position.distance_to(b.global_position) - extra_r) <= MECH_ARM_RADIUS:
				if b.has_method("take_damage"):
					b.take_damage(MECH_ARM_DAMAGE)

	var tween = create_tween()
	tween.tween_property(self, "shockwave_radius", MECH_ARM_RADIUS, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "shockwave_alpha", 0.0, 0.45)
	tween.finished.connect(func(): shockwave_active = false)

func _trigger_deflect_feedback():
	_play_sfx("parry_deflect", 0.0)
	trigger_camera_shake(6.0, 0.18)
	_pulse_sprite_scale(Vector2(1.14, 0.90), 0.16)
	_flash_sprite(Color(2.4, 2.1, 1.2, 1.0), 0.22)
	if deflect_particles:
		deflect_particles.global_position = global_position + Vector2(0.0, -18.0)
		deflect_particles.restart()
	var facing := -1.0 if animated_sprite and animated_sprite.flip_h else 1.0
	_deflect_spark_position = Vector2(23.0 * facing, -20.0)
	_deflect_spark_time = DEFLECT_SPARK_DURATION
	queue_redraw()

	var popup := Label.new()
	popup.text = "PARRY!"
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_theme_font_size_override("font_size", 12)
	popup.add_theme_color_override("font_color", Color("ffe08a"))
	popup.add_theme_color_override("font_outline_color", Color("251522"))
	popup.add_theme_constant_override("outline_size", 3)
	popup.z_index = 20
	popup.top_level = true
	add_child(popup)
	popup.global_position = global_position.round() - Vector2(roundf(popup.get_minimum_size().x * 0.5), 45.0)
	# Start after the current frame because the parry changes Engine.time_scale mid-frame.
	await get_tree().process_frame
	if not is_instance_valid(popup):
		return
	var rise := popup.create_tween().set_ignore_time_scale().set_parallel()
	rise.tween_property(popup, "position:y", -17.0, 0.45).as_relative().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	rise.tween_property(popup, "modulate:a", 0.0, 0.30).set_delay(0.15)
	rise.finished.connect(popup.queue_free)

func _parry_hitstop() -> void:
	Engine.time_scale = 0.05
	var timer := get_tree().create_timer(0.055, true, false, true)
	_hitstop_timer = timer
	await timer.timeout
	if _hitstop_timer == timer:
		_hitstop_timer = null
		Engine.time_scale = 1.0

func _exit_tree() -> void:
	_hitstop_timer = null
	Engine.time_scale = 1.0

func take_damage(_amount = 1.0, from_pos = Vector2.ZERO, attacker: Node = null):
	if current_state == State.PARRY and not is_dead and current_state != State.DEAD:
		add_rokto(40.0)
		dash_cooldown = 0.0
		parry_succeeded.emit()
		_parry_hitstop()
		if is_instance_valid(attacker) and attacker.has_method("apply_stagger"):
			attacker.apply_stagger(1.5)
		is_invulnerable = true
		invulnerable_timer = 0.45
		_trigger_deflect_feedback()
		return

	if is_invulnerable or is_dead or current_state == State.DEAD:
		return

	invulnerable_timer = 0.6
	is_invulnerable = true
	_play_sfx("hurt", -3.0)
	current_health = max(0.0, current_health - 1.0)
	emit_signal("health_changed", current_health, MAX_HEALTH)
	player_damaged.emit()

	var tween = create_tween()
	modulate = Color(3.5, 0.2, 0.2, 1.0)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 0.28)

	if from_pos != Vector2.ZERO:
		var knock_dir = 1.0 if global_position.x > from_pos.x else -1.0
		velocity.x = knock_dir * 50.0

	if current_health <= 0.0:
		die()
	else:
		change_state(State.HURT)

func _spawn_void_crescent_wave(facing_dir: float) -> void:
	var wave := VoidCrescentWave.new()
	wave.dir = facing_dir
	wave.owner_player = self
	var root_node: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	if root_node:
		root_node.add_child(wave)
		wave.global_position = global_position + Vector2(facing_dir * 18.0, -18.0)

func die():
	_hitstop_timer = null
	Engine.time_scale = 1.0
	if is_berserk:
		is_berserk = false
	else:
		berserk_state_changed.emit(false)
	berserk_timer = 0.0
	is_dead = true
	current_health = 0.0
	change_state(State.DEAD)
	emit_signal("player_died")

func respawn_at(checkpoint: Vector2) -> void:
	global_position = checkpoint
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	is_dead = false
	current_health = MAX_HEALTH
	is_berserk = false
	berserk_timer = 0.0
	_burst_pending = false
	controls_locked = false
	is_attacking = false
	is_dodging = false
	is_taunting = false
	is_invulnerable = false
	invulnerable_timer = 0.0
	dodge_timer = 0.0
	attack_timer = 0.0
	dash_cooldown = 0.0
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	wall_coyote_timer = 0.0
	wall_jump_lock_timer = 0.0
	air_jumps_remaining = MAX_AIR_JUMPS
	current_attack_damaged.clear()
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	if animated_sprite:
		animated_sprite.scale = _base_sprite_scale
	modulate = Color.WHITE
	change_state(State.IDLE)
	add_rokto(-rokto)
	health_changed.emit(current_health, MAX_HEALTH)

func lock_controls():
	controls_locked = true

func unlock_controls():
	controls_locked = false

func play_anim(anim_name: String):
	if is_berserk and animated_sprite and animated_sprite.sprite_frames:
		var alternate := ""
		match anim_name:
			"idle": alternate = "berserk_idle"
			"walk", "sprint": alternate = "berserk_move"
			"sword": alternate = "berserk_attack"
		if not alternate.is_empty() and animated_sprite.sprite_frames.has_animation(alternate):
			anim_name = alternate
	if animated_sprite and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(anim_name):
		animated_sprite.play(anim_name)

func trigger_camera_shake(intensity: float = 4.5, duration: float = 0.2):
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	_shake_cam = cam
	camera_shake_strength = maxf(camera_shake_strength, intensity)
	camera_shake_duration = maxf(duration, 0.01)
	camera_shake_timer = maxf(camera_shake_timer, duration)

func _update_camera_shake(delta: float):
	if camera_shake_timer <= 0.0:
		if _shake_cam and is_instance_valid(_shake_cam) and _shake_cam.offset != Vector2.ZERO:
			_shake_cam.offset = Vector2.ZERO
		camera_shake_strength = 0.0
		return
	camera_shake_timer = maxf(0.0, camera_shake_timer - delta)
	if _shake_cam and is_instance_valid(_shake_cam):
		var decay := camera_shake_timer / maxf(camera_shake_duration, 0.01)
		var mag := camera_shake_strength * decay
		_shake_cam.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))

func _update_sprite_wall_alignment(delta: float):
	if not animated_sprite:
		return
	var target_x := 0.0
	if current_state == State.WALL_SLIDE:
		if absf(last_wall_normal_x) > 0.5:
			target_x = last_wall_normal_x * 13.0
	animated_sprite.position.x = move_toward(animated_sprite.position.x, target_x, 80.0 * delta)

func _pulse_sprite_scale(target_scale: Vector2, duration: float = 0.16):
	if not animated_sprite:
		return
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	animated_sprite.scale = _base_sprite_scale * target_scale
	_scale_tween = create_tween()
	_scale_tween.tween_property(animated_sprite, "scale", _base_sprite_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _flash_sprite(flash_col: Color, duration: float = 0.2):
	if not animated_sprite:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	animated_sprite.modulate = flash_col
	_flash_tween = create_tween()
	_flash_tween.tween_property(animated_sprite, "modulate", Color.WHITE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw():
	if _deflect_spark_time > 0.0:
		var center := _deflect_spark_position
		var opacity := minf(1.0, _deflect_spark_time / 0.08)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, -6), center + Vector2(1, -1),
			center + Vector2(6, 0), center + Vector2(1, 1),
			center + Vector2(0, 6), center + Vector2(-1, 1),
			center + Vector2(-6, 0), center + Vector2(-1, -1),
		]), Color(1.0, 0.83, 0.43, opacity))
		draw_rect(Rect2(center - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.97, 0.86, opacity))
	if shockwave_active and shockwave_alpha > 0.0:
		var center_local = to_local(shockwave_center)
		var col = Color(0.3, 0.9, 1.0, shockwave_alpha * 0.85)
		draw_arc(center_local, shockwave_radius, 0.0, TAU, 32, col, 4.0)
		draw_arc(center_local, shockwave_radius * 0.65, 0.0, TAU, 28, Color(0.85, 0.98, 1.0, shockwave_alpha * 0.65), 2.0)

class VoidCrescentWave extends Node2D:
	var dir: float = 1.0
	var speed: float = 420.0
	var life: float = 0.42
	var damage: float = 24.0
	var hit_set: Array = []
	var owner_player: Node2D = null

	func _ready() -> void:
		z_index = 6

	func _physics_process(delta: float) -> void:
		global_position.x += dir * speed * delta
		for group_name in ["boss", "enemies"]:
			for b in get_tree().get_nodes_in_group(group_name):
				if not is_instance_valid(b) or b in hit_set:
					continue
				if "is_dead" in b and b.is_dead:
					continue
				if not b.has_method("take_damage") or ("active" in b and not b.active):
					continue
				var extra_r := float(b.get("hit_radius")) if "hit_radius" in b else 16.0
				if absf(b.global_position.x - global_position.x) <= (16.0 + extra_r) and absf((b.global_position.y - 6.0) - global_position.y) <= (22.0 + extra_r * 0.5):
					b.take_damage(damage)
					hit_set.append(b)
					if is_instance_valid(owner_player) and owner_player.has_method("_play_sfx"):
						owner_player._play_sfx("sword_hit", -5.0, 1.18)
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		var a := clampf(life / 0.10, 0.0, 1.0)
		var outer := PackedVector2Array()
		var core := PackedVector2Array()
		var steps := 14
		for i in range(steps + 1):
			var ang := lerpf(-1.12, 1.12, float(i) / float(steps))
			outer.append(Vector2(cos(ang) * 18.0 * dir, sin(ang) * 20.0))
			core.append(Vector2((cos(ang) * 14.5 - 2.0) * dir, sin(ang) * 16.5))
		for i in range(steps, -1, -1):
			var ang := lerpf(-1.12, 1.12, float(i) / float(steps))
			outer.append(Vector2((cos(ang) * 11.0 - 5.5) * dir, sin(ang) * 14.0))
			core.append(Vector2((cos(ang) * 10.5 - 4.8) * dir, sin(ang) * 13.0))
		draw_colored_polygon(outer, Color(1.0, 0.14, 0.26, 0.90 * a))
		draw_colored_polygon(core, Color(0.08, 0.01, 0.03, 0.95 * a))
		for i in range(steps):
			var a0 := lerpf(-1.05, 1.05, float(i) / float(steps))
			var a1 := lerpf(-1.05, 1.05, float(i + 1) / float(steps))
			draw_line(
				Vector2(cos(a0) * 18.5 * dir, sin(a0) * 20.5),
				Vector2(cos(a1) * 18.5 * dir, sin(a1) * 20.5),
				Color(1.0, 0.55, 0.62, 0.85 * a),
				1.6
			)
