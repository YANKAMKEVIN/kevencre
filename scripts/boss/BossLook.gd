extends RefCounted
## Apparence du Délaveur : corps en couches d'aquarelle, yeux, bouche, cœur, mains, et dangers au sol
## (repères de pluie, inondation, vagues). Fonctions statiques appelées pendant le _draw du boss
## (et de son calque haz) ; les polygones sont écrits dans des tableaux réutilisés d'une image à l'autre.

const BLOB_N := 24
const FLOOD_N := 41
const WAVE_N := 13
const MOUTH_N := 11
const LINE := Color(0.22, 0.22, 0.28, 0.8)
const WATER := Color(0.2, 0.2, 0.27, 0.85)
const FOAM := Color(0.92, 0.92, 0.96, 0.9)


## Tableaux de dessin du boss (appelé une fois, dans Boss._ready).
static func init_buffers(b: Node2D) -> void:
	b.blob_pts.resize(BLOB_N)
	b.closed_pts.resize(BLOB_N + 1)
	b.flood_pts.resize(FLOOD_N + 2)
	b.foam_pts.resize(FLOOD_N)
	b.wave_pts.resize(WAVE_N)
	b.mouth_pts.resize(MOUTH_N)


## Tache d'aquarelle ondulante, dessinée sur le boss ; ses points restent dans b.blob_pts.
static func blob(b: Node2D, p: Vector2, r: Vector2, col: Color, wob: float, seed_v: float) -> void:
	var pts: PackedVector2Array = b.blob_pts
	var t: float = b.t
	for i in BLOB_N:
		var a := TAU * i / BLOB_N
		var k := 1.0 + wob * sin(a * 3.0 + t * 1.5 + seed_v) + wob * 0.5 * sin(a * 7.0 - t * 2.0 + seed_v)
		pts[i] = p + Vector2(cos(a) * r.x * k, sin(a) * r.y * k)
	b.draw_colored_polygon(pts, col)


## Contour fermé de la dernière tache dessinée.
static func outline_last(b: Node2D) -> void:
	var pts: PackedVector2Array = b.blob_pts
	var closed: PackedVector2Array = b.closed_pts
	for i in BLOB_N:
		closed[i] = pts[i]
	closed[BLOB_N] = pts[0]
	b.draw_polyline(closed, LINE, 3.0, true)


static func draw_haz(b: Node2D) -> void:
	var haz: Node2D = b.haz
	var t: float = b.t
	var floor_y: float = b.FLOOR_Y
	# repères au sol (dans le repère du boss)
	for m in b.markers:
		var lp := Vector2(m[0], floor_y - 4)
		var a: float = 1.0 - m[1] / 0.8
		haz.draw_set_transform(lp, 0, Vector2(1, 0.3))
		haz.draw_circle(Vector2.ZERO, 26 * a + 8, Color(0.75, 0.15, 0.12, 0.35 + 0.3 * a))
		haz.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# inondation
	if b.flood > 0.01:
		var top: float = floor_y - 120.0 * b.flood
		var pts: PackedVector2Array = b.flood_pts
		var foam: PackedVector2Array = b.foam_pts
		for i in FLOOD_N:
			var x := 96.0 + i * (1440.0 / 40.0)
			pts[i] = Vector2(x, top + sin(x * 0.02 + t * 3) * 6)
			foam[i] = pts[i]
		pts[FLOOD_N] = Vector2(1536, floor_y + 10)
		pts[FLOOD_N + 1] = Vector2(96, floor_y + 10)
		haz.draw_colored_polygon(pts, WATER)
		haz.draw_polyline(foam, FOAM, 4.0, true)
	# vagues
	var wp: PackedVector2Array = b.wave_pts
	for w in b.waves:
		var base := Vector2(w[0], floor_y)
		for i in WAVE_N:
			var f := i / 12.0
			var x := lerpf(-50, 50, f)
			var y := -70.0 * sin(f * PI) * (1.0 + 0.15 * sin(t * 10 + f * 6))
			wp[i] = base + Vector2(x * w[1], y)
		haz.draw_colored_polygon(wp, Color(0.2, 0.2, 0.27, 0.9))
		haz.draw_polyline(wp, FOAM, 3.0, true)
		for k in 4:
			haz.draw_circle(base + Vector2(randf_range(-40, 40), randf_range(-70, -10)), 4, Color(0.8, 0.8, 0.84, 0.7))


static func draw(b: Node2D) -> void:
	if b.dead:
		return
	var t: float = b.t
	var a_body := 1.0
	if b.dying:
		a_body = 0.7 + 0.3 * sin(t * 30)
	var grey := Color(0.56, 0.56, 0.6, 0.9 * a_body).lerp(Color(1, 1, 1, a_body), b.flash * 0.6)
	# coulures
	for k in 9:
		var x := -120 + k * 30
		var len := 60 + sin(t * 1.3 + k) * 20 + (k % 3) * 25
		b.draw_line(Vector2(x, 120), Vector2(x, 120 + len), Color(grey, 0.8), 14.0, true)
		b.draw_circle(Vector2(x, 124 + len), 9, Color(grey, 0.8))
	# corps en couches d'aquarelle
	blob(b, Vector2(0, 0), Vector2(175, 205), Color(grey.darkened(0.15), 0.6 * a_body), 0.05, 0.0)
	blob(b, Vector2(0, 0), Vector2(160, 190), grey, 0.04, 1.3)
	blob(b, Vector2(-30, -40), Vector2(100, 110), Color(1, 1, 1, 0.08), 0.06, 2.0)
	for pt in b.patches:
		blob(b, pt[0], Vector2(pt[2], pt[2] * 0.85), Color(pt[1], 0.85), 0.12, pt[2])
	blob(b, Vector2(0, 0), Vector2(160, 190), Color(0, 0, 0, 0), 0.04, 1.3)
	outline_last(b)
	_draw_face(b, t)
	_draw_core(b, t, grey)
	_draw_hands(b, grey)


static func _draw_face(b: Node2D, t: float) -> void:
	var rage := 1.0 if b.roar_t > 0 or b.phase == 3 else 0.0
	for s in [-1, 1]:
		var ep := Vector2(s * 55, -70)
		blob(b, ep, Vector2(30, 22 + rage * 4), Color(0.18, 0.18, 0.24), 0.05, s)
		b.draw_circle(ep + Vector2(s * -4, 2), 7, Color(0.92, 0.92, 0.95, 0.9))
		b.draw_line(ep + Vector2(-34, -30 + s * rage * 8), ep + Vector2(34, -30 - s * rage * 8), Color(0.2, 0.2, 0.25), 6.0, true)
	var mouth: PackedVector2Array = b.mouth_pts
	var open := 10.0 + rage * 20.0 + (16.0 if b.exposed else 0.0)
	for i in MOUTH_N:
		var f := i / 10.0
		mouth[i] = Vector2(lerpf(-60, 60, f), -10 + sin(f * PI) * open)
	b.draw_polyline(mouth, Color(0.18, 0.18, 0.24), 6.0, true)


static func _draw_core(b: Node2D, t: float, grey: Color) -> void:
	var cp: Vector2 = b.core_pos() - b.position
	if b.exposed:
		var pulse := 1.0 + sin(t * 12) * 0.08
		for k in 5:
			var a := t * 2.0 + k * TAU / 5
			b.draw_circle(cp + Vector2(cos(a), sin(a)) * 46, 8, Game.PALETTE[k])
		b.draw_circle(cp, 38 * pulse, Color(1, 0.95, 0.75, 0.5))
		b.draw_circle(cp, 28 * pulse, Color(1, 0.98, 0.9))
		b.draw_circle(cp, 16, Game.PALETTE[(9 - b.hp) % 5])
	else:
		b.draw_circle(cp, 32, grey.darkened(0.2))
		b.draw_line(cp + Vector2(-28, 0), cp + Vector2(28, 0), Color(0.22, 0.22, 0.28), 3.0, true)
		b.draw_arc(cp, 32, 0, TAU, 24, LINE, 2.0, true)


static func _draw_hands(b: Node2D, grey: Color) -> void:
	var floor_y: float = b.FLOOR_Y
	for h in b.hands:
		var hp_l: Vector2 = h["pos"] - b.position
		if h["state"] == "rise":
			var sx := Vector2(h["pos"].x, floor_y - 4) - b.position
			b.draw_set_transform(sx, 0, Vector2(1, 0.25))
			b.draw_circle(Vector2.ZERO, 60, Color(0.2, 0.2, 0.26, 0.4))
			b.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		blob(b, hp_l, Vector2(58, 50), grey, 0.07, h["side"] * 3.0)
		var closed: PackedVector2Array = b.closed_pts
		var pts: PackedVector2Array = b.blob_pts
		for i in BLOB_N:
			closed[i] = pts[i]
		closed[BLOB_N] = pts[0]
		for f in 4:
			blob(b, hp_l + Vector2(-36 + f * 24, 42), Vector2(13, 18), grey, 0.05, f)
		b.draw_polyline(closed, LINE, 3.0, true)
