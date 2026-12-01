extends "res://tests/TestCase.gd"
## Premier geste guidé : ce que la main désigne, et quand elle s'en va.

const Guide := preload("res://scripts/hud/Guide.gd")


func _etat(extra := {}) -> Dictionary:
	var e := {"vu": false, "chapitre": 1, "tactile": true, "libre": true, "geste": false}
	e.merge(extra, true)
	return e


func test_designe_la_fleche_droite() -> void:
	eq(Guide.cible(_etat()), "move_right", "nouveau joueur, chapitre 1, au doigt : la main montre la flèche droite")


func test_rien_a_montrer() -> void:
	eq(Guide.cible(_etat({"vu": true})), "", "déjà suivie une fois : la main ne revient pas")
	eq(Guide.cible(_etat({"geste": true})), "", "premier geste fait : plus de main")
	eq(Guide.cible(_etat({"chapitre": 2})), "", "seulement au chapitre 1")
	eq(Guide.cible(_etat({"tactile": false})), "", "sans commandes au doigt : le panneau du chapitre suffit")
	eq(Guide.cible(_etat({"libre": false})), "", "pas pendant une pause, un dialogue ou une chute")
	eq(Guide.cible({}), "", "état inconnu : rien")


func test_premier_geste() -> void:
	var d := Vector2(100, 500)
	check(not Guide.geste_fait(d, d, Vector2.ZERO), "immobile : pas encore")
	check(not Guide.geste_fait(d, d + Vector2(10, 0), Vector2(50, 0)), "quelques pixels : pas encore")
	check(Guide.geste_fait(d, d + Vector2(Guide.PAS + 1, 0), Vector2.ZERO), "elle a couru vers la droite")
	check(Guide.geste_fait(d, d - Vector2(Guide.PAS + 1, 0), Vector2.ZERO), "ou vers la gauche")
	check(Guide.geste_fait(d, d, Vector2(0, -400)), "ou elle a sauté")


func test_main_et_appui() -> void:
	check(Guide.MAIN.size() >= 12, "la main est un vrai contour")
	near(Guide.appui(0.0), 0.0, 0.001, "début de période : main levée")
	near(Guide.appui(Guide.PERIODE / 2), 1.0, 0.001, "mi-période : main posée sur la cible")
	near(Guide.appui(Guide.PERIODE * 1.25), 0.5, 0.001, "le geste se répète")
