extends Area2D

# Enemy bullet — straight-line travel, damages player on contact.

const SPEED    := 195.0
const LIFETIME := 2.8
const DAMAGE   := 1

var _timer := 0.0

func _ready() -> void:
	add_to_group("enemy_bullets")

func _physics_process(delta: float) -> void:
	position += Vector2(SPEED * delta, 0.0).rotated(rotation)
	_timer   += delta
	if _timer >= LIFETIME:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(DAMAGE)
		queue_free()
