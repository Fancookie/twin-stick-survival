extends CharacterBody2D

# Enemy Chaser - Seek + Separation steering behaviors
#
# SEEK (Reynolds 1987):
#   desired_velocity = normalize(target - position) * max_speed
#   Steer directly toward the player each frame.
#
# SEPARATION (Reynolds 1987):
#   For every neighbor within SEPARATION_RADIUS, accumulate a repulsion
#   vector weighted by (1 - distance/radius). Prevents the magnet pile
#   that naive seek produces when many enemies share the same target.
#
# Visual drawn via _draw() on the CharacterBody2D itself so it renders
# correctly for nodes instantiated at runtime.

const SPEED = 95.0
const SEPARATION_RADIUS = 46.0
const SEPARATION_WEIGHT = 1.6
const CONTACT_RANGE = 22.0
const CONTACT_COOLDOWN = 0.75
const DAMAGE = 1

var hp := 1
var _player: Node2D = null
var _contact_timer := 0.0

signal died

func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player")
	queue_redraw()

func _draw() -> void:
	# Diamond shape
	var pts = PackedVector2Array([
		Vector2(-10,  0), Vector2(0, -10),
		Vector2( 10,  0), Vector2(0,  10),
	])
	draw_polygon(pts, PackedColorArray([Color(1.0, 0.28, 0.12, 1.0)]))
	draw_polyline(PackedVector2Array([
		Vector2(-10, 0), Vector2(0, -10), Vector2(10, 0),
		Vector2(0, 10), Vector2(-10, 0),
	]), Color(1.0, 0.55, 0.25, 1.0), 1.5)

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	_contact_timer = max(_contact_timer - delta, 0.0)

	# Seek
	var to_player := _player.global_position - global_position
	var seek := to_player.normalized()

	# Separation - repel from nearby enemies
	var sep := Vector2.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self:
			continue
		var diff := global_position - (e as Node2D).global_position
		var dist := diff.length()
		if dist < SEPARATION_RADIUS and dist > 0.1:
			sep += diff.normalized() * (1.0 - dist / SEPARATION_RADIUS)

	# Combine and move
	var combined := seek + sep * SEPARATION_WEIGHT
	velocity = combined.normalized() * SPEED if combined.length() > 0.01 else Vector2.ZERO
	move_and_slide()

	if velocity.length_squared() > 1.0:
		rotation = velocity.angle()

	# Distance-based melee damage
	if to_player.length() < CONTACT_RANGE and _contact_timer <= 0.0:
		_player.take_damage(DAMAGE)
		_contact_timer = CONTACT_COOLDOWN

func take_hit() -> void:
	hp -= 1
	if hp <= 0:
		died.emit()
		queue_free()
