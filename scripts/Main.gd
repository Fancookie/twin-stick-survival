extends Node

# Game state machine + wave spawner — all in one node.
# (Spawner logic lives here so it is guaranteed to run — no separate
# script attachment that can silently fail on project import.)
#
# States: "playing" -> "win" | "lose"

const SURVIVE_SECONDS = 90.0
const WAVE_INTERVAL   = 14.0
const SPAWN_MARGIN    = 35

var _elapsed     := 0.0
var _state       := "playing"
var _kill_count  := 0
var _wave        := 0
var _wave_timer  := 1.5   # first wave fires after 1.5 s

var _chaser_scene  := preload("res://scenes/EnemyChaser.tscn")
var _shooter_scene := preload("res://scenes/EnemyShooter.tscn")

@onready var _player      = $Player
@onready var _hp_label    = $UI/UIRoot/TopBar/HPLabel
@onready var _score_label = $UI/UIRoot/TopBar/ScoreLabel
@onready var _timer_label = $UI/UIRoot/TopBar/TimerLabel
@onready var _wave_label  = $UI/UIRoot/WaveLabel
@onready var _win_screen  = $UI/UIRoot/WinScreen
@onready var _lose_screen = $UI/UIRoot/LoseScreen

func _ready() -> void:
	_player.hp_changed.connect(_on_hp_changed)
	_player.died.connect(_on_player_died)
	_refresh_hp(_player.MAX_HP)

func _process(delta: float) -> void:
	if _state != "playing":
		return

	_elapsed += delta
	var remaining := maxf(SURVIVE_SECONDS - _elapsed, 0.0)
	_timer_label.text = "TIME  %02d" % int(remaining)
	_score_label.text = "KILLS  %d"  % _kill_count

	# Wave spawner
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave += 1
		_spawn_wave(_wave)
		_wave_timer = WAVE_INTERVAL
		_show_wave_label(_wave)

	if _elapsed >= SURVIVE_SECONDS:
		_win()

# ── Spawning ──────────────────────────────────────────────────────────────────

func _spawn_wave(n: int) -> void:
	var chasers:  int = 2 + n
	var shooters: int = max(0, (n - 1) / 2)
	for i in chasers:
		_spawn(_chaser_scene)
	for i in shooters:
		_spawn(_shooter_scene)

func _spawn(scene: PackedScene) -> void:
	var e := scene.instantiate()
	e.global_position = _random_edge_point()
	add_child(e)                         # add to Main directly — no duck-typing
	e.set("_player", _player)            # hand player ref directly
	if e.has_signal("died"):
		e.died.connect(register_kill)    # register_kill is on this same node

func _random_edge_point() -> Vector2:
	var m := float(SPAWN_MARGIN)
	match randi() % 4:
		0: return Vector2(randf_range(0.0, 1024.0), -m)
		1: return Vector2(randf_range(0.0, 1024.0), 640.0 + m)
		2: return Vector2(-m,          randf_range(0.0, 640.0))
		_: return Vector2(1024.0 + m,  randf_range(0.0, 640.0))

func register_kill() -> void:
	_kill_count += 1

# ── Signal handlers ───────────────────────────────────────────────────────────

func _on_hp_changed(new_hp: int) -> void:
	_refresh_hp(new_hp)

func _on_player_died() -> void:
	_lose()

func _show_wave_label(n: int) -> void:
	_wave_label.text     = "WAVE  %d" % n
	_wave_label.modulate = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(_wave_label, "modulate:a", 0.0, 1.8).set_delay(1.2)

# ── HP display ────────────────────────────────────────────────────────────────

func _refresh_hp(hp: int) -> void:
	var full  := "o".repeat(hp)
	var empty := ".".repeat(_player.MAX_HP - hp)
	_hp_label.text = "HP  [" + full + empty + "]"

# ── End states ────────────────────────────────────────────────────────────────

func _win() -> void:
	_state = "win"
	get_tree().paused = true
	_win_screen.get_node("VBoxContainer/KillsLabel").text = \
		"Enemies defeated: %d" % _kill_count
	_win_screen.show()

func _lose() -> void:
	_state = "lose"
	get_tree().paused = true
	_lose_screen.show()

func _input(event: InputEvent) -> void:
	if _state == "playing":
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		get_tree().paused = false
		get_tree().reload_current_scene()
