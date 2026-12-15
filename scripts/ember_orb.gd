class_name EmberOrb
extends Node2D

var pickup_kind: String = "ember"
var value: int = 1
var _clock: float = 0.0
var _drift: Vector2 = Vector2.ZERO


func setup(kind: String, amount: int, drift: Vector2) -> void:
	pickup_kind = kind
	value = amount
	_drift = drift


func simulate(delta: float, target: Vector2) -> void:
	_clock += delta
	_drift = _drift.move_toward(Vector2.ZERO, 48.0 * delta)
	position += _drift * delta
	var distance := position.distance_to(target)
	if distance < 145.0:
		position += position.direction_to(target) * (250.0 + (145.0 - distance) * 1.5) * delta
	else:
		position.y += sin(_clock * 3.0) * 5.0 * delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_clock * 4.0) * 2.0
	if pickup_kind == "heart":
		draw_circle(Vector2.ZERO, 11.0, Color(0.93, 0.36, 0.4, 0.12))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, bob + 7), Vector2(-8, bob), Vector2(-7, bob - 5),
			Vector2(-3, bob - 7), Vector2(0, bob - 4), Vector2(3, bob - 7),
			Vector2(7, bob - 5), Vector2(8, bob)
		]), Color("#f48382"))
		draw_circle(Vector2(-3, bob - 4), 1.5, Color("#ffe4c7"))
	else:
		draw_circle(Vector2.ZERO, 10.0, Color(1.0, 0.73, 0.3, 0.13))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, bob - 8), Vector2(6, bob - 1), Vector2(3, bob + 7),
			Vector2(-3, bob + 7), Vector2(-6, bob - 1)
		]), Color("#f6c46d"))
		draw_circle(Vector2(-1, bob - 2), 1.8, Color("#fff7d8"))
