extends Area2D
## The player IS the mouse. Draws an arrow cursor.
## Only the small circle at the arrow's tip can be hit (see CollisionShape2D).

signal hit

@export var show_hitbox := true


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	area_entered.connect(_on_area_entered)


func _process(_delta: float) -> void:
	global_position = get_global_mouse_position()


func _on_area_entered(_area: Area2D) -> void:
	hit.emit()


func _draw() -> void:
	var arrow := PackedVector2Array([
		Vector2(0, 0), Vector2(0, 17), Vector2(4, 13), Vector2(7, 20),
		Vector2(10, 19), Vector2(7, 12), Vector2(12, 12),
	])
	draw_colored_polygon(arrow, Color.BLACK)
	var outline := arrow.duplicate()
	outline.append(arrow[0])
	draw_polyline(outline, Color.WHITE, 1.0)
	if show_hitbox:
		draw_circle(Vector2.ZERO, $CollisionShape2D.shape.radius, Color(1, 0.2, 0.2, 0.8))
