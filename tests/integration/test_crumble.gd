extends "res://tests/TestCase.gd"
## Papier qui se déchire (case c) : 0,5 s après qu'on s'y pose, il cède ; il revient 2,6 s plus tard.
## (La physique tourne à 120 images par seconde : 60 images physiques = 0,5 s.)


func _paper_level() -> Node2D:
	var extra := {}
	for x in range(8, 11):
		extra[Vector2i(x, 8)] = "c"
	return await make_level(box(20, 16, 12, extra))


func _paper(l: Node2D) -> StaticBody2D:
	return get_tree().get_nodes_in_group("crumble")[0]


func test_le_papier_cede_puis_revient() -> void:
	var l := await _paper_level()
	var p: CharacterBody2D = l.player
	var c := _paper(l)
	eq(c.width, 3, "trois cases c voisines forment une seule bande de papier")
	p.global_position = foot(9, 7)
	p.velocity = Vector2.ZERO
	await phys(6)
	check(p.is_on_floor() and absf(p.global_position.y - foot(9, 7).y) < 2.0, "Sépia tient sur le papier")
	check(c.timer > 0.0, "le papier commence à se déchirer")
	await phys(40)
	check(c.gone <= 0.0 and p.global_position.y < foot(9, 8).y, "au bout d'un tiers de seconde, il tient encore")
	var fell := await until(func() -> bool: return p.global_position.y > foot(9, 9).y, 120)
	check(fell and c.gone > 0.0, "après 0,5 s, le papier cède et Sépia tombe")
	await until(func() -> bool: return p.is_on_floor(), 240)
	check(absf(p.global_position.y - foot(9, 12).y) < 2.0, "elle atterrit sur le sol dessous")
	var back := await until(func() -> bool: return c.gone <= 0.0, 400)
	check(back, "le papier revient au bout de 2,6 s")
	await phys(2)
	check(not c.shape.disabled, "il porte de nouveau")


func test_forme_du_papier_fixe() -> void:
	var l := await _paper_level()
	var c := _paper(l)
	eq(c._poly.size(), 3 * 6 * 2 + 2, "contour : 6 points par case, dessus et dessous")
	eq(c._outline.size(), c._poly.size() + 1, "contour fermé")
	eq(c._streaks.size(), 3 * 2 * 2, "deux fibres par case")
	var before: PackedVector2Array = c._poly.duplicate()
	l.player.global_position = foot(9, 7)
	await until(func() -> bool: return c.gone > 0.0, 150)
	await until(func() -> bool: return c.gone <= 0.0, 400)
	check(c._poly == before, "la forme du papier ne change pas d'une image à l'autre ni après s'être déchiré")
