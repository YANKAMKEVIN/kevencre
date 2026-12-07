extends RefCounted
## Dessin du HUD (vies, Trait d'encre, barre du Délaveur, gouttes et pigments), appelé pendant le draw
## du Control plein écran de Hud. Polices chargées une fois, tableaux réutilisés, texte des gouttes
## refait seulement quand le nombre change : aucune allocation par image. Vies et compteurs sont posés
## sur deux bandes de papier de riz (boîtes peintes une fois, encre/Matiere.gd), décor statique.

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Encre := preload("res://scripts/encre/Encre.gd")
const HEART_N := 16
const BRUSH_LABEL := "Trait d'encre"
const BOSS_LABEL := "Le Délaveur"


## Polices et tableaux du HUD (appelé une fois, dans Hud._ready).
static func init(h: CanvasLayer) -> void:
	h.police = Encre.police(22)
	h.bande = Encre.bande()
	h.heart_pts.resize(HEART_N)
	h.heart_ring.resize(HEART_N + 1)
	h.tip_pts.resize(3)


static func draw(h: CanvasLayer) -> void:
	var p: Variant = h.level.player
	if p == null:
		return
	var ctl: Control = h.ctl
	ctl.draw_style_box(h.bande, Rect2(10, 10, 46 + Game.max_hp() * 38, 116 if Game.has_brush else 66))
	ctl.draw_style_box(h.bande, Rect2(ctl.size.x - 208, 14, 196, 96))
	h.shown_hp = lerpf(h.shown_hp, p.hp, 0.3)
	_draw_hearts(h, ctl, p)
	if Game.has_brush:
		_draw_brush(h, ctl, p)
	var b: Variant = h.level.boss
	if b and b.started and not b.dead:
		_draw_boss_bar(h, ctl, b)
	_draw_counters(h, ctl)


static func _draw_hearts(h: CanvasLayer, ctl: Control, p: Variant) -> void:
	var t: float = h.t
	var pts: PackedVector2Array = h.heart_pts
	var ring: PackedVector2Array = h.heart_ring
	for i in Game.max_hp():
		var c := Vector2(40 + i * 38, 42)
		var full: bool = i < p.hp
		for k in HEART_N:
			var a := TAU * k / 16.0
			var r := 13.0 + sin(a * 3 + i) * 1.5
			if k == 12:
				pts[k] = c + Vector2(0, -20)
			else:
				pts[k] = c + Vector2(cos(a) * r, sin(a) * r * 1.05) + Vector2(0, 3)
		if full:
			var wob := sin(t * 3 + i) * 1.0
			for k in HEART_N:
				pts[k].y += wob
			ctl.draw_colored_polygon(pts, Teintes.ENCRE)
			ctl.draw_circle(c + Vector2(-4, 0), 3.5, Color(1, 1, 1, 0.3))
		else:
			for k in HEART_N:
				ring[k] = pts[k]
			ring[HEART_N] = pts[0]
			ctl.draw_polyline(ring, Teintes.LAVIS, 2.0, true)


static func _draw_brush(h: CanvasLayer, ctl: Control, p: Variant) -> void:
	var bc := Vector2(40, 88)
	var col: Color = Teintes.TRAIT_PRET if p.can_dash else Teintes.TRAIT_VIDE
	ctl.draw_line(bc + Vector2(-12, 10), bc + Vector2(14, -10), col.darkened(0.3), 10.0, true)
	ctl.draw_line(bc + Vector2(-12, 10), bc + Vector2(14, -10), col, 6.0, true)
	# la forme dit aussi l'état (pas seulement la couleur) : pointe pleine = prêt, pointe creuse = à recharger
	if p.can_dash:
		ctl.draw_circle(bc + Vector2(14, -10), 6, col)
	else:
		ctl.draw_arc(bc + Vector2(14, -10), 6, 0, TAU, 16, Teintes.ENCRE, 2.0, true)
	# posé sur la bande de papier : lisible sur un ciel clair comme sur une falaise sombre
	ctl.draw_string(h.police, bc + Vector2(26, 7), BRUSH_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(Teintes.ENCRE, 0.95 if p.can_dash else 0.8))


static func _draw_boss_bar(h: CanvasLayer, ctl: Control, b: Variant) -> void:
	var vs := ctl.size
	var bw := 420.0
	var bx := vs.x / 2 - bw / 2
	ctl.draw_string(h.lettrage, Vector2(bx, vs.y - 46), BOSS_LABEL, HORIZONTAL_ALIGNMENT_CENTER, bw, 22, Teintes.PAPIER)
	for i in 9:
		var r := Rect2(bx + i * (bw / 9) + 2, vs.y - 36, bw / 9 - 4, 16)
		ctl.draw_rect(r, Color(0.2, 0.2, 0.26, 0.85))
		if i < b.hp:
			ctl.draw_rect(r.grow(-2), Color(0.62, 0.62, 0.68))
		else:   # case repeinte : sa couleur, et un trait d'encre en travers (pas seulement la couleur)
			ctl.draw_rect(r.grow(-2), Game.PALETTE[i % 5])
			ctl.draw_line(r.position + Vector2(4, r.size.y - 3), r.end - Vector2(4, r.size.y - 3), Game.INK, 2.0, true)


## Gouttes et pigments, en haut à droite.
static func _draw_counters(h: CanvasLayer, ctl: Control) -> void:
	var vs := ctl.size
	var dp := Vector2(vs.x - 180, 46)
	ctl.draw_circle(dp, 9, Game.PALETTE[1])
	_draw_drop_tip(h, ctl, dp)
	if h.drops_shown != Game.drops:
		h.drops_shown = Game.drops
		h.drops_text = str(Game.drops)
	ctl.draw_string(h.police, dp + Vector2(18, 8), h.drops_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Teintes.ENCRE)
	for i in 5:
		var have := false
		for k in Game.pigments:
			if Game.pigments[k] == i:
				have = true
				break
		var pc := Vector2(vs.x - 160 + i * 26, 84)
		if have:
			ctl.draw_circle(pc, 9, Game.PALETTE[i])
			ctl.draw_arc(pc, 9, 0, TAU, 16, Game.PALETTE[i].darkened(0.4), 1.5, true)
		else:
			ctl.draw_arc(pc, 8, 0, TAU, 16, Teintes.LAVIS, 1.5, true)


static func _draw_drop_tip(h: CanvasLayer, ctl: Control, dp: Vector2) -> void:
	var tip: PackedVector2Array = h.tip_pts
	tip[0] = dp + Vector2(-6, -4)
	tip[1] = dp + Vector2(0, -18)
	tip[2] = dp + Vector2(6, -4)
	ctl.draw_colored_polygon(tip, Game.PALETTE[1])
