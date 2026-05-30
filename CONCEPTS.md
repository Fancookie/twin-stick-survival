# Technical Concepts — Sample 2: Twin-Stick Survival

This document lists the core technical concepts implemented in this prototype.
Each entry names the concept, explains it briefly, and points to where it lives
in the code.

---

## 1. Steering Behaviors (Reynolds 1987)

Craig Reynolds' paper *"Steering Behaviors For Autonomous Characters"* (1999)
describes force-based AI movement as composable vector additions. This prototype
implements four of his behaviors:

### Seek — `EnemyChaser.gd`
```
desired_velocity = normalize(target.position − self.position) × max_speed
```
Each frame the chaser computes a unit vector pointing at the player and scales it
to full speed. Simple, reliable, and cheap. The chaser always moves directly
toward its target regardless of where it came from.

### Separation — `EnemyChaser.gd`
```
for each neighbor within radius:
    repulsion += normalize(self − neighbor) × (1 − dist / radius)
```
Prevents the "magnet pile" where all chasers collapse onto the same pixel.
Each enemy accumulates a weighted repulsion vector from nearby neighbors and
blends it with its seek vector. The weight `(1 − dist/radius)` makes close
neighbors push harder than distant ones.

Combined steering: `velocity = normalize(seek + separation × weight) × speed`

### Flee — `EnemyShooter.gd`
The exact negation of Seek: `desired = normalize(self − target) × speed`.
The shooter activates Flee when the player is inside `FLEE_RADIUS` (155 px),
keeping a safe shooting distance.

### Strafe — `EnemyShooter.gd`
When outside Flee range, the shooter orbits the player by steering
**perpendicular** to the to-player vector:
```
steer = normalize(to_player).rotated(±90°) × speed
```
The sign (`_strafe_sign`) is randomized per instance so shooters orbit in
opposite directions, preventing clumping.

---

## 2. Distance-Based Melee Damage

The Chaser deals melee damage by checking `to_player.length() < CONTACT_RANGE`
every physics frame rather than relying on Area2D overlap events. This approach
is more reliable — Area2D `body_entered` can miss fast-moving colliders or fail
to re-fire when two bodies remain touching. Distance checks are deterministic
and frame-rate independent via a cooldown timer.

---

## 3. Collision Layers and Masks

Godot 4 uses a 32-bit bitmask system to filter physics interactions:

| Node | Layer | Mask | Meaning |
|---|---|---|---|
| Walls | 1 | 0 | Walls exist on layer 1, detect nothing |
| Player | 2 | 1 | Player exists on 2, collides with walls (1) |
| Enemies | 4 | 0 | Enemies exist on 4, collide with nothing (pass through walls intentionally) |
| Player Bullets | 8 | 4 | Player bullets detect enemies (4) |
| Enemy Bullets | 16 | 2 | Enemy bullets detect player (2) |

This means: walls contain only the player; enemy projectiles can't hurt enemies;
friendly fire is architecturally impossible.

---

## 4. Godot 4 Signal System

Godot's signal system is a type-safe observer pattern. Rather than polling for
HP changes or death events, nodes emit named signals and other nodes subscribe:

```gdscript
# In Player.gd — declaration
signal hp_changed(new_hp: int)
signal died

# In Main.gd — subscription
_player.hp_changed.connect(_on_hp_changed)
_player.died.connect(_on_player_died)
```

Enemies emit `died` when killed; Main listens and increments the kill counter.
This decouples the enemy lifecycle from the score system entirely.

---

## 5. Wave Spawner — Escalating Difficulty

```gdscript
func _spawn_wave(n: int) -> void:
    var chasers:  int = 2 + n          # grows linearly
    var shooters: int = max(0, (n-1)/2) # unlocks at wave 2
```

Wave `n` spawns `2+n` chasers and `floor((n-1)/2)` shooters. Wave 1 = 3 chasers,
wave 2 = 4 chasers + 1 shooter, wave 7 = 9 chasers + 3 shooters. The formula
guarantees the player always faces chasers first and encounters shooters
gradually — a minimal difficulty curve in two lines of math.

Enemies spawn at random points 35 px outside the four viewport edges and move
inward. Spawn positions outside the visible area hide the "pop-in" effect.

---

## 6. Invincibility Frames (iframes)

After taking a hit, the player enters a 0.8-second invincibility window during
which further hits are ignored. The player's body flickers (alpha alternates
between 0.35 and 1.0 every 70 ms) as visual feedback:

```gdscript
body_poly.modulate.a = 0.35 if fmod(iframes_timer, 0.14) > 0.07 else 1.0
```

Iframes prevent a single enemy swarm from instantly removing all HP on contact,
giving the player a chance to react. They are a standard mechanic in action games
(first named in the Mega Man series, 1987).

---

## 7. State Machine (playing / win / lose)

Main.gd manages a simple string-based state machine:

```
"playing" ──[hp == 0]──► "lose"
    │
[elapsed >= 90s]
    │
    ▼
  "win"
```

`get_tree().paused = true` freezes all non-PROCESS_MODE_ALWAYS nodes when the
game ends. The Main node and UI CanvasLayer have `process_mode = ALWAYS` so the
restart input handler keeps running while the game is paused.

---

## 8. Procedural Drawing via _draw()

The arena background and all enemy visuals are drawn procedurally in GDScript
using Godot's `_draw()` override on CanvasItem nodes — no external image assets.
`ArenaBackground._draw()` renders the dot-grid and border in one pass.
Enemy shapes (diamond for Chaser, hexagon for Shooter) are defined as
`PackedVector2Array` literals and rendered via `draw_polygon()` + `draw_polyline()`.

This technique is equivalent to the Canvas 2D API in browsers: issue drawing
commands in local space; the engine handles transform and compositing.
