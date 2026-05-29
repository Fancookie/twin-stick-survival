extends Node

# Wave Spawner
# Spawns enemies in increasing waves. Directly assigns the player reference
# to each enemy after instantiation — more reliable than group-lookup timing.
#
# Wave composition:
#   Chasers:  2 + wave_number   (grows every wave)
#   Shooters: (wave-1)/2        (first shooter appears wave 2)

const WAVE_INTERVAL = 14.0
const SPAWN_MARGIN = 35

@export var viewport_size: Vector2 = Vector2(1024, 640)

var _chaser_scene := preload("res://scenes/EnemyChaser.tscn")
var _shooter_scene := preload("res://scenes/EnemyShooter.tscn")

var _wave := 0
var _wave_timer := 0.0
var _active := false

signal wave_started(wave_number: int)

func start() -> void:
	_active = true
	_wave_timer = 1.5

func stop() -> void:
	_active = false

func _process(delta: float) -> void:
	if not _active:
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave += 1
		_spawn_wave(_wave)
		_wave_timer = WAVE_INTERVAL
		wave_started.emit(_wave)

func _spawn_wave(n: int) -> void:
	var chasers: int = 2 + n
	var shooters: int = max(0, (n - 1) / 2)
	for i in chasers:
		_spawn(_chaser_scene)
	for i in shooters:
		_spawn(_shooter_scene)

func _spawn(scene: PackedScene) -> void:
	var e := scene.instantiate()
	e.global_position = _random_edge_point()
	var main := get_tree().current_scene
	main.add_child(e)
	# Hand the player reference directly so enemies never need a group lookup
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		e.set("_player", player)
	if e.has_signal("died"):
		e.died.connect(Callable(main, "register_kill"))

func _random_edge_point() -> Vector2:
	var side := randi() % 4
	var m := float(SPAWN_MARGIN)
	var w := viewport_size.x
	var h := viewport_size.y
	match side:
		0: return Vector2(randf_range(0.0, w), -m)
		1: return Vector2(randf_range(0.0, w), h + m)
		2: return Vector2(-m, randf_range(0.0, h))
		_: return Vector2(w + m, randf_range(0.0, h))
