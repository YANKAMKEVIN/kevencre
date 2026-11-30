extends "res://scripts/ent/Entity.gd"
## Goutte d'encre à ramasser.

const SHAPE := [Vector2(0, -13), Vector2(6, -3), Vector2(7, 3), Vector2(4, 8), Vector2(0, 9), Vector2(-4, 8), Vector2(-7, 3), Vector2(-6, -3)]

var key := ""
var taken := false
var col: Color

func _ready() -> void:
	super()
	col = Game.PALETTE[(tile.x + tile.y) % Game.PALETTE.size()]
	z_index = 4

func _physics_process(delta: float) -> void:
	phase += delta
	if taken:
		return
	if touching(Rect2(global_position - Vector2(16, 16), Vector2(32, 32))):
		taken = true
		Game.drops += 1
		Game.drops_level[key] = true
		level.drop_combo()
		level.fx.splash(global_position, col, 8, 160, 3.0, 300)
		queue_free()
	redraw_if_seen()

func _draw() -> void:
	var y := sin(phase * 3.0) * 4.0
	var p := Vector2(0, y)
	var pts := buf(8)
	var ring := buf(9)
	for i in 8:
		pts[i] = p + SHAPE[i]
		ring[i] = pts[i]
	ring[8] = pts[0]
	draw_colored_polygon(pts, col)
	draw_polyline(ring, col.darkened(0.5), 1.6, true)
	draw_circle(p + Vector2(-2, 1), 2.0, Color(1, 1, 1, 0.55))
