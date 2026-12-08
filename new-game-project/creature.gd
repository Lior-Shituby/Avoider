extends Area2D
## The pink creature. For now it only walks toward the cursor,
## getting a little faster every second.
## Its size comes from the CollisionShape2D radius.

@export var start_speed := 80.0  # pixels per second when a round starts
@export var speed_gain := 5.0    # extra px/s added each second you survive
@export var color := Color("ff5fa2")

var speed := 0.0
var active := false


func start(at: Vector2) -> void:
	position = at
	speed = start_speed
	active = true


func stop() -> void:
	active = false


func _process(delta: float) -> void:
	if active:
		speed += speed_gain * delta
		position = position.move_toward(get_global_mouse_position(), speed * delta)
	queue_redraw()  # eyes follow the cursor even when idle


func _draw() -> void:
	var r: float = $CollisionShape2D.shape.radius
	draw_circle(Vector2.ZERO, r, color)
	var look := (get_global_mouse_position() - global_position).normalized() * 2.5
	for eye_x in [-r * 0.35, r * 0.35]:
		var eye := Vector2(eye_x, -r * 0.2)
		draw_circle(eye, r * 0.22, Color.WHITE)
		draw_circle(eye + look, r * 0.11, Color.BLACK)
