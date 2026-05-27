extends CharacterBody2D

# â”€â”€ Enemy Chaser â€” Seek + Separation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
#
# SEEK (Reynolds 1987):
#   desired_velocity = normalize(target - position) * max_speed
#   Steer directly toward the player each frame.
#
# SEPARATION (Reynolds 1987):
#   For every neighbor within SEPARATION_RADIUS, accumulate a repulsion
#   vector weighted by (1 - distance/radius).  Prevents the "magnet pile"
#   that naive seek produces when many enemies share the same target.
#
# The two vectors are combined (separation weighted by SEPARATION_WEIGHT)
# and normalised before applying speed, so the enemy never goes faster
# than SPEED regardless of how many repulsion vectors are summed.

const SPEED = 95.0
const SEPARATION_RADIUS = 46.0
const SEPARATION_WEIGHT = 1.6
const CONTACT_RANGE = 22.0   # pixels â€” melee damage range
const CONTACT_COOLDOWN = 0.75   # seconds between damage ticks
const DAMAGE = 1

var hp             := 1
var _player        : Node2D = null
var _contact_timer := 0.0

signal died

func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	_contact_timer = max(_contact_timer - delta, 0.0)

	# â”€â”€ Seek â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	var to_player := _player.global_position - global_position
	var seek      := to_player.normalized()

	# â”€â”€ Separation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	var sep := Vector2.ZERO
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if e == self:
			continue
		var diff := global_position - (e as Node2D).global_position
		var dist := diff.length()
		if dist < SEPARATION_RADIUS and dist > 0.1:
			# Repulsion: strongest at dist=0, zero at dist=SEPARATION_RADIUS
			sep += diff.normalized() * (1.0 - dist / SEPARATION_RADIUS)

	# â”€â”€ Combine & move â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	var combined := seek + sep * SEPARATION_WEIGHT
	velocity = combined.normalized() * SPEED if combined.length() > 0.01 else Vector2.ZERO
	move_and_slide()

	# Face movement direction
	if velocity.length_squared() > 1.0:
		rotation = velocity.angle()

	# â”€â”€ Melee damage (distance-based â€” reliable across all overlap states) â”€
	if to_player.length() < CONTACT_RANGE and _contact_timer <= 0.0:
		_player.take_damage(DAMAGE)
		_contact_timer = CONTACT_COOLDOWN

func take_hit() -> void:
	hp -= 1
	if hp <= 0:
		died.emit()
		queue_free()
