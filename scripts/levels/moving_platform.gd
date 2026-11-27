extends AnimatableBody2D

@export var move_distance: float = 240.0
@export var move_speed: float = 75.0

var start_x: float = 0.0
var direction: float = 1.0

func _ready() -> void:
	start_x = position.x

func _physics_process(delta: float) -> void:
	position.x += direction * move_speed * delta
	if position.x >= start_x + move_distance:
		position.x = start_x + move_distance
		direction = -1.0
	elif position.x <= start_x:
		position.x = start_x
		direction = 1.0
