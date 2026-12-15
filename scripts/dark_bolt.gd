class_name DarkBolt
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var life: float = 5.0
var radius: float = 9.0
var is_alive: bool = true
var _clock: float = 0.0


func setup(origin: Vector2, target: Vector2) -> void:
	position = origin
	velocity = origin.direction_to(target) * 190.0
	rotation = velocity.angle()


func simulate(delta: float) -> void:
	_clock += delta
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		is_alive = false
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 6.0, Color(0.76, 0.27, 0.46, 0.12))
	draw_line(Vector2(-18, 0), Vector2(0, 0), Color(0.72, 0.31, 0.51, 0.42), 5.0, true)
	draw_circle(Vector2.ZERO, radius, Color("#6a3455"))
	draw_circle(Vector2.ZERO, radius * 0.55, Color("#e47c91"))
	draw_circle(Vector2(-2, -2), 2.0 + sin(_clock * 9.0), Color("#ffe4b4"))
