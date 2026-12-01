extends "res://tests/TestCase.gd"
## Couleurs : contraste des textes (≥ 4,5:1, alpha composé), et couleurs qui portent une règle
## distinctes pour les trois daltonismes (ΔE ≥ 10).

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Vision := preload("res://tests/support/Vision.gd")


func test_outils_de_mesure() -> void:
	near(Teintes.contraste(Color.BLACK, Color.WHITE), 21.0, 0.01, "noir sur blanc : 21:1")
	near(Teintes.contraste(Color.WHITE, Color.WHITE), 1.0, 0.001, "même couleur : 1:1")
	var c := Teintes.composer(Color(0, 0, 0, 0.5), Color.WHITE)
	near(c.r, 0.5, 0.001, "noir à 50 % sur blanc : gris moyen")
	check(Vision.delta_e(Color.RED, Color.GREEN) > 10.0, "rouge et vert, vision normale : bien distincts")
	check(Vision.delta_e(Vision.simuler(Color(0.8, 0.2, 0.2), "deutéranopie"), Vision.simuler(Color(0.45, 0.45, 0.1), "deutéranopie")) < Vision.delta_e(Color(0.8, 0.2, 0.2), Color(0.45, 0.45, 0.1)), "la simulation rapproche rouge et olive")


func test_contrastes_des_textes() -> void:
	var paires := {
		"encre sur panneau": [Teintes.ENCRE, Teintes.PANNEAU],
		"texte du bouton d'action": [Teintes.TEXTE_ACTION, Teintes.ACTION],
		"choix courant sur panneau": [Teintes.CHOIX, Teintes.PANNEAU],
		"bouton discret (papier à 72 %)": [Teintes.ENCRE, Color(Teintes.PAPIER, 0.72)],
		"titre de la fenêtre de fin": [Teintes.CHOIX, Color(0.97, 0.94, 0.87, 0.9)],
		"Trait d'encre vide (HUD, contour papier)": [Color(Teintes.ENCRE, 0.8), Color(Teintes.PAPIER, 0.85)],
		"conte : consigne qui pulse (contour papier)": [Color(Teintes.ENCRE, 0.8), Color(Teintes.PAPIER, 0.9)],
		"sous-titre du titre (contour papier)": [Teintes.CHOIX, Color(Teintes.PAPIER, 0.9)],
	}
	for k in paires:
		var r := Vision.contraste_pire(paires[k][0], paires[k][1])
		check(r >= 4.5, "%s : %.1f:1" % [k, r])


func test_titres_de_toasts_lisibles() -> void:
	for i in Game.PALETTE.size():
		var c := Teintes.lisible(Game.PALETTE[i].darkened(0.2), Teintes.panneau_pire())
		var r := Vision.contraste_pire(c, Teintes.PANNEAU)
		check(r >= 4.5, "titre de pigment n°%d sur panneau : %.1f:1" % [i, r])


func test_couleurs_qui_portent_une_regle() -> void:
	var paires := {
		"Trait d'encre prêt / vide": [Teintes.TRAIT_PRET, Teintes.TRAIT_VIDE],
		"bouton d'action / bouton discret": [Teintes.ACTION, Teintes.PAPIER],
		"choix courant / autres choix": [Teintes.CHOIX, Teintes.ENCRE],
	}
	for k in paires:
		var d := Vision.delta_e_min(paires[k][0], paires[k][1])
		check(d >= 10.0, "%s : ΔE %.0f au pire (protanopie, deutéranopie, tritanopie)" % [k, d])
