extends Area2D

# Player bullet — travels forward, destroys on enemy contact or after lifetime.

const SPEED    := 540.0
const LIFETIME := 1.5

var _timer := 0.0

func _ready() -> void:
	add_to_group("player_bullets")

func _physics_process(delta: float) -> void:
	position += Vector2(SPEED * delta, 0.0).rotated(rotation)
	_timer   += delta
	if _timer >= LIFETIME:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		body.take_hit()
		queue_free()
