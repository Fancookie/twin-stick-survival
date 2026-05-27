extends Node2D

# Draws the arena floor: dark background + dot grid + border.
# All visual â€” no collision logic here.

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	# Solid background
	draw_rect(Rect2(0, 0, 1024, 640), Color(0.04, 0.04, 0.10))

	# Subtle dot grid â€” gives a sense of scale and depth
	var spacing := 48
	var dot_color := Color(0.10, 0.15, 0.25)
	for x in range(0, 1025, spacing):
		for y in range(0, 641, spacing):
			draw_circle(Vector2(x, y), 1.0, dot_color)

	# Arena border
	draw_rect(Rect2(2, 2, 1020, 636), Color(0.18, 0.35, 0.65, 0.5), false, 1.5)
