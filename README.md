# Sample 2 — Twin-Stick Survival Prototype

A complete, playable top-down survival game built in **Godot 4.6 (GDScript)**.
Survive 90 seconds against escalating waves of enemies using two different AI
steering behaviors. Demonstrates a full gameplay loop, custom enemy AI, and
Godot's scene-tree/node architecture — implemented from scratch without
pre-built AI modules.

---

## What it demonstrates

| Area | Detail |
|---|---|
| **Steering AI** | Seek, Flee, Strafe, Separation (Reynolds 1987) implemented in pure GDScript |
| **Enemy variety** | Chaser (Seek + Separation) and Shooter (Flee + Strafe + ranged attack) |
| **Wave system** | Escalating spawner — each wave adds more enemies and unlocks new types |
| **Gameplay loop** | Play → survive 90 s → Win screen *or* take fatal damage → Lose screen |
| **Godot architecture** | CharacterBody2D, Area2D, collision layers/masks, signals, tweens |
| **GDScript** | Typed variables, @onready, signal connections, physics_process |

---

## How to run

**Requirements:** [Godot 4.6](https://godotengine.org/) (free, no compilation needed)

```
1. Open Godot 4.6
2. Import Project → select the 02-game-prototype/ folder
3. Press F5 (or the Play button)
```

No external assets, no dependencies — everything is drawn procedurally in GDScript.

---

## Controls

| Input | Action |
|---|---|
| **WASD** | Move |
| **Mouse** | Aim |
| **Left Click / Hold** | Shoot |
| **Any Key** | Restart after Win/Lose screen |

---

## Gameplay

- Survive **90 seconds**
- Enemies spawn in waves every **14 seconds** from outside the arena
- Wave 1: 3 Chasers — Wave 2: 4 Chasers + 1 Shooter — each wave adds more
- **Chasers** (red-orange diamonds) hunt you directly, spread apart from each other
- **Shooters** (purple hexagons) keep their distance and fire projectiles at you
- You have **5 HP** with 0.8 s invincibility frames after each hit
- Win screen shows total enemies defeated

---

## Screenshots

![Gameplay](media/Screenshot%202026-05-30%20141834.png)

---

## Demo Video

No video recording available due to hardware constraints during development.
The game runs at full speed in Godot 4.6 — press F5 after import to play.

---

## Project Structure

```
02-game-prototype/
├── scenes/
│   ├── Main.tscn          # Root scene — game state machine + wave spawner
│   ├── Player.tscn        # CharacterBody2D — WASD + mouse aim + shooting
│   ├── EnemyChaser.tscn   # CharacterBody2D — Seek + Separation AI
│   ├── EnemyShooter.tscn  # CharacterBody2D — Flee + Strafe + Shoot AI
│   ├── Bullet.tscn        # Area2D — player projectile
│   └── EnemyBullet.tscn   # Area2D — enemy projectile
├── scripts/
│   ├── Main.gd            # Game loop, wave spawner, state machine
│   ├── Player.gd          # Movement, shooting, iframes, HP signals
│   ├── EnemyChaser.gd     # Reynolds Seek + Separation steering
│   ├── EnemyShooter.gd    # Reynolds Flee + Strafe + ranged shooting
│   ├── Bullet.gd          # Player bullet — travel + hit detection
│   ├── EnemyBullet.gd     # Enemy bullet — travel + hit detection
│   └── ArenaBackground.gd # Procedural dot-grid arena drawn via _draw()
├── CONCEPTS.md
└── README.md
```
