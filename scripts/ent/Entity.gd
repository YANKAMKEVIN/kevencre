extends Node2D
## Base des objets du niveau : accès au joueur et tests de contact simples.

var level: Node
var tile := Vector2i.ZERO
var phase := 0.0
var _bufs := {}          # taille -> PackedVector2Array réutilisé (voir buf)

func _ready() -> void:
	phase = randf() * TAU

func pl() -> CharacterBody2D:
	return level.player

func prect() -> Rect2:
	var p := pl().global_position
	return Rect2(p.x - 12, p.y - 40, 24, 40)

func touching(r: Rect2) -> bool:
	if pl() == null or pl().dead:
		return false
	return prect().intersects(r)

func near(dist: float) -> bool:
	if pl() == null:
		return false
	return (pl().global_position + Vector2(0, -20)).distance_to(global_position) < dist

## Redessine seulement près de l'écran (Level.view) : hors champ, le dessin précédent est gardé
## tel quel et _draw n'est pas rappelé (une centaine de gouttes par chapitre, chacune animée).
func redraw_if_seen() -> void:
	if level == null or level.view.has_point(global_position):
		queue_redraw()

## Tableau de n points gardé d'une image à l'autre (un par taille) : le dessin n'alloue rien.
func buf(n: int) -> PackedVector2Array:
	if not _bufs.has(n):
		var b := PackedVector2Array()
		b.resize(n)
		_bufs[n] = b
	return _bufs[n]

func ellipse(p: Vector2, r: Vector2, col: Color, rot := 0.0) -> void:
	var pts := buf(18)
	for i in 18:
		var a := TAU * i / 18.0
		pts[i] = p + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot)
	draw_colored_polygon(pts, col)

func blob(p: Vector2, r: float, col: Color, wob: float, t: float, n := 16, outline := Color(0, 0, 0, 0), sy := 1.0) -> void:
	var pts := buf(n)
	for i in n:
		var a := TAU * i / n
		var rr := r * (1.0 + wob * sin(a * 3.0 + t * 3.0) + wob * 0.6 * sin(a * 5.0 - t * 2.3))
		pts[i] = p + Vector2(cos(a) * rr, sin(a) * rr * sy)
	draw_colored_polygon(pts, col)
	if outline.a > 0:
		var ring := buf(n + 1)
		for i in n:
			ring[i] = pts[i]
		ring[n] = pts[0]
		draw_polyline(ring, outline, 2.0, true)
