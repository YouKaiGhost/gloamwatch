class_name DarkBolt
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var life: float = 5.0
var radius: float = 9.0
var is_alive: bool = true
var bolt_color: Color = Color("#6a3455")
var _clock: float = 0.0


func setup(
	origin: Vector2,
	target: Vector2,
	color: Color = Color("#6a3455"),
	speed: float = 190.0
) -> void:
	position = origin
	velocity = origin.direction_to(target) * speed
	bolt_color = color
	rotation = velocity.angle()


func simulate(delta: float) -> void:
	_clock += delta
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		is_alive = false
	queue_redraw()


func _draw() -> void:
	var halo := bolt_color
	halo.a = 0.15
	var trail := bolt_color
	trail.a = 0.42
	draw_circle(Vector2.ZERO, radius + 6.0, halo)
	draw_line(Vector2(-18, 0), Vector2.ZERO, trail, 5.0, true)
	draw_circle(Vector2.ZERO, radius, bolt_color.darkened(0.36))
	draw_circle(Vector2.ZERO, radius * 0.55, bolt_color.lightened(0.2))
	draw_circle(Vector2(-2, -2), 2.0 + sin(_clock * 9.0), Color("#fff1c8"))
