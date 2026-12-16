class_name EmberBolt
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var damage: int = 1
var life: float = 1.6
var hits_left: int = 1
var hit_ids: Array[int] = []
var is_alive: bool = true
var is_starfire: bool = false


func setup(direction: Vector2, bolt_damage: int, bolt_speed: float, extra_pierce: int,
		starfire: bool = false) -> void:
	velocity = direction.normalized() * bolt_speed
	damage = bolt_damage
	hits_left = extra_pierce + 1
	is_starfire = starfire
	rotation = direction.angle()


func simulate(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		is_alive = false
	queue_redraw()


func register_hit(instance_id: int) -> bool:
	if hit_ids.has(instance_id):
		return false
	hit_ids.append(instance_id)
	hits_left -= 1
	if hits_left <= 0:
		is_alive = false
	return true


func _draw() -> void:
	if is_starfire:
		draw_line(Vector2(-20, 0), Vector2(5, 0), Color(1.0, 0.75, 0.31, 0.32), 12.0, true)
		draw_line(Vector2(-15, 0), Vector2(5, 0), Color("#f7bd63"), 5.0, true)
		draw_circle(Vector2(3, 0), 5.0, Color("#fff1b2"))
		draw_circle(Vector2(3, 0), 2.1, Color("#ffffff"))
	else:
		draw_line(Vector2(-15, 0), Vector2(3, 0), Color(1.0, 0.6, 0.2, 0.23), 8.0, true)
		draw_line(Vector2(-11, 0), Vector2(3, 0), Color("#e99046"), 3.0, true)
		draw_circle(Vector2(2, 0), 3.2, Color("#fff0a7"))
		draw_circle(Vector2(2, 0), 1.4, Color("#fffbe1"))
