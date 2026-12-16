extends AnimatableBody2D

@export var move_distance: float = 240.0
@export var move_speed: float = 75.0
@export var move_offset: Vector2 = Vector2.ZERO
@export var end_pause: float = 0.0

var start_pos: Vector2 = Vector2.ZERO
var direction: float = 1.0
var _progress: float = 0.0
var _pause_timer: float = 0.0

func _ready() -> void:
	start_pos = position

func _physics_process(delta: float) -> void:
	if _pause_timer > 0.0:
		_pause_timer = maxf(0.0, _pause_timer - delta)
		return
	var span: Vector2 = move_offset if move_offset != Vector2.ZERO else Vector2(move_distance, 0.0)
	var span_len: float = span.length()
	if span_len <= 0.001:
		return
	_progress += direction * (move_speed / span_len) * delta
	if _progress >= 1.0:
		_progress = 1.0
		direction = -1.0
		_pause_timer = end_pause
	elif _progress <= 0.0:
		_progress = 0.0
		direction = 1.0
		_pause_timer = end_pause
	position = start_pos + span * _progress
