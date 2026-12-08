extends Node2D
## Runs a round: click to start, count-up timer, one hit = game over, click to retry.

var time := 0.0
var best := 0.0
var playing := false

@onready var player = $Player
@onready var creature = $Creature
@onready var time_label = $TimeLabel
@onready var message = $Message


func _ready() -> void:
	player.hit.connect(game_over)


func _process(delta: float) -> void:
	if playing:
		time += delta
		time_label.text = "%.2f" % time


func _unhandled_input(event: InputEvent) -> void:
	if not playing and event is InputEventMouseButton and event.pressed:
		start_game()


func start_game() -> void:
	time = 0.0
	playing = true
	message.hide()
	creature.start(farthest_corner(get_global_mouse_position()))


func game_over() -> void:
	if not playing:
		return
	playing = false
	creature.stop()
	best = max(best, time)
	message.text = "GAME OVER\n%.2f sec  (best %.2f)\n\nClick to retry" % [time, best]
	message.show()


func farthest_corner(from: Vector2) -> Vector2:
	var size := get_viewport_rect().size
	var margin := 40.0
	var x := margin if from.x > size.x / 2 else size.x - margin
	var y := margin if from.y > size.y / 2 else size.y - margin
	return Vector2(x, y)
