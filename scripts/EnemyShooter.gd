extends CharacterBody2D

# â”€â”€ Enemy Shooter â€” Flee + Strafe + Shoot â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
#
# FLEE (Reynolds 1987):
#   desired_velocity = normalize(position - target) * max_speed
#   Exact opposite of seek.  Active when player is inside FLEE_RADIUS.
#
# STRAFE (outside flee range):
#   Orbit the player by steering perpendicular to the to-player vector.
#   Keeps the shooter at a comfortable range while staying mobile.
#   rotate(to_player, PI/2) gives a tangent direction that circles clockwise;
#   the sign is fixed per instance so all shooters don't orbit the same way.
#
# SHOOT:
#   When player is within SHOOT_RADIUS and fire_timer has elapsed,
#   spawn an EnemyBullet aimed at the player's current position.
#   (Predictive aiming is a stretch goal â€” current impl is simple direct aim.)

const SPEED = 72.0
const FLEE_RADIUS = 155.0
const SHOOT_RADIUS = 310.0
const FIRE_RATE = 1.7
const DAMAGE = 1

var hp         := 2       # two hits to kill â€” telegraphs durability to player
var _player    : Node2D = null
var _fire_timer: float

# Strafe direction flipped per instance â†’ avoids all shooters circling identically
var _strafe_sign := 1.0

var _enemy_bullet_scene := preload("res://scenes/EnemyBullet.tscn")

@onready var _gun_marker : Marker2D = $GunMarker

signal died

func _ready() -> void:
	add_to_group("enemies")
	_player      = get_tree().get_first_node_in_group("player")
	_fire_timer  = randf_range(0.0, FIRE_RATE)   # stagger first shot across instances
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	_fire_timer = max(_fire_timer - delta, 0.0)

	var to_player := _player.global_position - global_position
	var dist      := to_player.length()

	# â”€â”€ Flee / Strafe â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	var steer: Vector2
	if dist < FLEE_RADIUS:
		steer = -to_player.normalized()                               # flee
	else:
		steer = to_player.normalized().rotated(PI * 0.5 * _strafe_sign)  # strafe

	velocity = steer * SPEED
	move_and_slide()

	# Always face the player (gun must track, body follows movement)
	look_at(_player.global_position)

	# â”€â”€ Shoot â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	if dist < SHOOT_RADIUS and _fire_timer <= 0.0:
		_shoot()
		_fire_timer = FIRE_RATE

func _shoot() -> void:
	var b := _enemy_bullet_scene.instantiate()
	b.global_position = _gun_marker.global_position
	b.rotation        = (_player.global_position - _gun_marker.global_position).angle()
	get_tree().current_scene.add_child(b)

func take_hit() -> void:
	hp -= 1
	# Brief red flash to communicate the hit
	modulate = Color(2.0, 0.4, 0.4)
	var t := create_tween()
	t.tween_property(self, "modulate", Color.WHITE, 0.1)
	if hp <= 0:
		died.emit()
		queue_free()
