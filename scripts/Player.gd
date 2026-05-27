extends CharacterBody2D

# â”€â”€ Player â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# WASD movement, mouse-aimed shooting, hit-flash + invincibility frames.

const SPEED = 220.0
const MAX_HP = 5
const IFRAMES_DUR = 0.8    # seconds of invincibility after a hit
const FIRE_RATE = 0.18   # seconds between shots

var hp            := MAX_HP
var iframes_timer := 0.0
var fire_timer    := 0.0
var dead          := false

@onready var gun_pivot    : Node2D    = $GunPivot
@onready var bullet_spawn : Marker2D  = $GunPivot/BulletSpawn
@onready var body_poly    : Polygon2D = $Body

var bullet_scene := preload("res://scenes/Bullet.tscn")

signal hp_changed(new_hp: int)
signal died

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	if dead:
		return

	# â”€â”€ Movement (WASD / arrow keys) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	var dir := Vector2(
		Input.get_axis("ui_left",  "ui_right"),
		Input.get_axis("ui_up",    "ui_down")
	).normalized()
	velocity = dir * SPEED
	move_and_slide()

	# Clamp to arena bounds so walls aren't strictly needed for containment
	position.x = clamp(position.x, 12.0, 1012.0)
	position.y = clamp(position.y, 12.0, 628.0)

	# â”€â”€ Aim toward mouse â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	gun_pivot.look_at(get_global_mouse_position())

	# â”€â”€ Shoot (hold left mouse button) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	fire_timer = max(fire_timer - delta, 0.0)
	if Input.is_action_pressed("shoot") and fire_timer <= 0.0:
		_fire()
		fire_timer = FIRE_RATE

	# â”€â”€ Iframes blink â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
	iframes_timer = max(iframes_timer - delta, 0.0)
	if iframes_timer > 0.0:
		body_poly.modulate.a = 0.35 if fmod(iframes_timer, 0.14) > 0.07 else 1.0
	else:
		body_poly.modulate.a = 1.0

func _fire() -> void:
	var b := bullet_scene.instantiate()
	b.global_position = bullet_spawn.global_position
	b.rotation        = gun_pivot.rotation
	get_tree().current_scene.add_child(b)

func take_damage(amount: int) -> void:
	if iframes_timer > 0.0 or dead:
		return
	hp = max(hp - amount, 0)
	iframes_timer = IFRAMES_DUR
	hp_changed.emit(hp)
	if hp == 0:
		_die()

func _die() -> void:
	dead = true
	body_poly.color = Color(1.0, 0.2, 0.2, 0.6)
	died.emit()
