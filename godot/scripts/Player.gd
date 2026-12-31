## Suit-and-lamp player, mirrored from the HTML build's movement feel.
extends CharacterBody2D

func _physics_process(_delta: float) -> void:
	var speed: float = float(ShipData.tuning["economy"]["player_speed"])
	velocity = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * speed
	move_and_slide()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.0, Color(0.78, 0.81, 0.87))
	draw_circle(Vector2(0, -2), 5.0, Color(0.11, 0.14, 0.25))
	draw_circle(Vector2(1.4, -3.2), 1.8, Color(0.55, 0.86, 1.0, 0.75))
