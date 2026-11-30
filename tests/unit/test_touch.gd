extends "res://tests/TestCase.gd"
## Commandes au doigt : dans l'écran, hors de l'encoche et de la barre d'accueil, sans se chevaucher.

const TC := preload("res://scripts/hud/TouchControls.gd")


func _dans(pos: Dictionary, zone: Rect2) -> bool:
	for a in pos:
		var r: float = TC.BOUTONS[a][0]
		var p: Vector2 = pos[a]
		if p.x - r < zone.position.x or p.y - r < zone.position.y or p.x + r > zone.end.x or p.y + r > zone.end.y:
			return false
	return true


func _sans_chevauchement(pos: Dictionary) -> bool:
	var cles := pos.keys()
	for i in cles.size():
		for j in range(i + 1, cles.size()):
			var a: String = cles[i]
			var b: String = cles[j]
			if (pos[a] as Vector2).distance_to(pos[b]) < TC.BOUTONS[a][0] + TC.BOUTONS[b][0] + 4:
				return false
	return true


func test_disposition_ecran_entier() -> void:
	var vue := Vector2(1280, 720)
	var pos := TC.disposition(vue, Rect2(Vector2.ZERO, vue))
	eq(pos.size(), TC.BOUTONS.size(), "un emplacement par bouton")
	check(_dans(pos, Rect2(Vector2.ZERO, vue)), "tous les boutons dans l'écran")
	check(_sans_chevauchement(pos), "aucun bouton n'en recouvre un autre")
	check(pos["move_left"].x < pos["move_right"].x and pos["jump"].x > vue.x / 2, "croix à gauche, saut à droite")


func test_disposition_iphone_couche() -> void:
	# iPhone couché, vue étirée à 1560 × 720 : encoche à gauche (128 px), barre d'accueil en bas (44 px)
	var vue := Vector2(1560, 720)
	var sure := Rect2(128, 0, 1560 - 256, 720 - 44)
	var pos := TC.disposition(vue, sure)
	check(_dans(pos, sure), "tous les boutons dans la zone sûre")
	check(_sans_chevauchement(pos), "aucun chevauchement")


func test_cibles_assez_grandes() -> void:
	# Le plus petit téléphone couché : 720 px de vue pour 320 points de haut ; une cible ≥ 44 points.
	var points_par_px := 320.0 / 720.0
	check(TC.R_PETIT * 2.0 * points_par_px >= 44.0, "plus petit bouton : au moins 44 points de diamètre")


func test_zone_sure_hors_ecran() -> void:
	var vue := Vector2(1280, 720)
	var pos := TC.disposition(vue, Rect2(-50, -50, 10, 10))
	check(_dans(pos, Rect2(Vector2.ZERO, vue)), "zone sûre absurde : on retombe sur l'écran entier")
