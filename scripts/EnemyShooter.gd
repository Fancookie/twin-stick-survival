extends CharacterBody2D

# Enemy Shooter - Flee + Strafe + Shoot behaviors
#
# FLEE (Reynolds 1987):
#   desired_velocity = normalize(position - target) * max_speed
#   Active when player is inside FLEE_RADIUS.
#
# STRAFE (outside flee range):
#   Orbit the player perpendicular to the to-player vector.
#
# SHOOT:
#   Spawn an EnemyBullet aimed at the player when in range.
#
# Visual drawn via _draw() on the CharacterBody2D itself so it renders
# correctly for nodes instantiated at runtime.

const SPEED = 72.0
const FLEE_RADIUS = 155.0
const SHOOT_RADIUS = 310.0
const FIRE_RATE = 1.7
const DAMAGE = 1

var hp := 2
var _player: Node2D = null
var _fire_timer: float
var _strafe_sign := 1.0

var _enemy_bullet_scene := preload("res://scenes/EnemyBullet.tscn")

@onready var _gun_marker: Marker2D = $GunMarker

signal died

func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player")
	_fire_timer = randf_range(0.0, FIRE_RATE)
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0
	queue_redraw()

func _draw() -> void:
	# Flat-top hexagon
	var pts = PackedVector2Array([
		Vector2( -8, -11), Vector2(  8, -11),
		Vector2( 13,   0), Vector2(  8,  11),
		Vector2( -8,  11), Vector2(-13,   0),
	])
	draw_polygon(pts, PackedColorArray([Color(0.72, 0.18, 1.0, 1.0)]))
	draw_polyline(PackedVector2Array([
		Vector2(-8, -11), Vector2(8, -11), Vector2(13, 0),
		Vector2(8, 11), Vector2(-8, 11), Vector2(-13, 0),
		Vector2(-8, -11),
	]), Color(0.88, 0.55, 1.0, 1.0), 1.5)
	# Gun barrel
	draw_line(Vector2(0, 0), Vector2(14, 0), Color(0.88, 0.55, 1.0, 1.0), 2.0)

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	_fire_timer = max(_fire_timer - delta, 0.0)

	var to_player := _player.global_position - global_position
	var dist := to_player.length()

	# Flee or strafe
	var steer: Vector2
	if dist < FLEE_RADIUS:
		steer = -to_player.normalized()
	else:
		steer = to_player.normalized().rotated(PI * 0.5 * _strafe_sign)

	velocity = steer * SPEED
	move_and_slide()

	look_at(_player.global_position)

	# Shoot when in range
	if dist < SHOOT_RADIUS and _fire_timer <= 0.0:
		_shoot()
		_fire_timer = FIRE_RATE

func _shoot() -> void:
	var b := _enemy_bullet_scene.instantiate()
	b.global_position = _gun_marker.global_position
	b.rotation = (_player.global_position - _gun_marker.global_position).angle()
	get_tree().current_scene.add_child(b)

func take_hit() -> void:
	hp -= 1
	modulate = Color(2.0, 0.4, 0.4)
	var t := create_tween()
	t.tween_property(self, "modulate", Color.WHITE, 0.1)
	if hp <= 0:
		died.emit()
		queue_free()
