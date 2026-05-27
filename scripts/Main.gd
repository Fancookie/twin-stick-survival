extends Node

# â”€â”€ Game state machine â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# States: "playing" â†’ "win" | "lose"
# On win/lose: pause the tree (freezes all enemies/bullets), show overlay.
# Any key/click restarts.

const SURVIVE_SECONDS = 90.0

var _elapsed    := 0.0
var _state      := "playing"
var _kill_count := 0

@onready var _player       = $Player
@onready var _spawner      = $Spawner
@onready var _hp_label     = $UI/UIRoot/TopBar/HPLabel
@onready var _score_label  = $UI/UIRoot/TopBar/ScoreLabel
@onready var _timer_label  = $UI/UIRoot/TopBar/TimerLabel
@onready var _wave_label   = $UI/UIRoot/WaveLabel
@onready var _win_screen   = $UI/UIRoot/WinScreen
@onready var _lose_screen  = $UI/UIRoot/LoseScreen

func _ready() -> void:
	_player.hp_changed.connect(_on_hp_changed)
	_player.died.connect(_on_player_died)
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.start()
	_refresh_hp(_player.MAX_HP)

func _process(delta: float) -> void:
	if _state != "playing":
		return
	_elapsed += delta
	var remaining := maxf(SURVIVE_SECONDS - _elapsed, 0.0)
	_timer_label.text = "TIME  %02d" % int(remaining)
	_score_label.text = "KILLS  %d"  % _kill_count
	if _elapsed >= SURVIVE_SECONDS:
		_win()

func register_kill() -> void:
	_kill_count += 1

# â”€â”€ Signal handlers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func _on_hp_changed(new_hp: int) -> void:
	_refresh_hp(new_hp)

func _on_player_died() -> void:
	_lose()

func _on_wave_started(n: int) -> void:
	_wave_label.text      = "WAVE  %d" % n
	_wave_label.modulate  = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(_wave_label, "modulate:a", 0.0, 1.8).set_delay(1.2)

# â”€â”€ HP display â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func _refresh_hp(hp: int) -> void:
	# ASCII hearts â€” no special font needed
	var full  := "o".repeat(hp)
	var empty := ".".repeat(_player.MAX_HP - hp)
	_hp_label.text = "HP  [" + full + empty + "]"

# â”€â”€ End states â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

# â”€â”€ Restart â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func _input(event: InputEvent) -> void:
	if _state == "playing":
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		get_tree().paused = false
		get_tree().reload_current_scene()
