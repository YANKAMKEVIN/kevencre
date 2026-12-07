extends "res://tests/TestCase.gd"
## Habillage « encre de Chine » : lettrage (accents français), matière peinte une seule fois,
## contraste de chaque texte sur sa boîte, verbe du monde sur l'accueil, cibles au doigt de la pause.

const Encre := preload("res://scripts/encre/Encre.gd")
const Matiere := preload("res://scripts/encre/Matiere.gd")
const Teintes := preload("res://scripts/hud/Teintes.gd")
const Vision := preload("res://tests/support/Vision.gd")
const Bouton := preload("res://scripts/title/TitleButtons.gd")
const TitleScript := preload("res://scripts/Title.gd")
const LETTRES := "àâäéèêëîïôöùûüÿçœæÀÂÉÈÊËÎÏÔÙÛÇŒ«»’·›…←→↑↓◎€"


func test_lettrage_couvre_le_francais() -> void:
	var f: Font = load("res://fonts/YujiSyuku.ttf")
	var manque := ""
	for c in LETTRES:
		if not f.has_char(c.unicode_at(0)):
			manque += c
	eq(manque, "", "Yuji Syuku embarquée : tous les accents et signes de l'interface")
	check(FileAccess.file_exists("res://fonts/YujiSyuku-OFL.txt"), "licence OFL livrée avec la police")
	check(Encre.police(30) == Encre.police(30), "une variante de police par taille, gardée en cache")
	check(Encre.police(30, true) != Encre.police(30), "la variante grasse est distincte")


func test_matiere_peinte_une_fois_et_semee() -> void:
	for nom in ["papier", "consigne", "rouleau", "sceau", "lavis", "bande"]:
		var t := Matiere.texture(nom)
		check(t != null and t.get_width() > 0, "texture « %s » peinte" % nom)
		check(Matiere.texture(nom) == t, "texture « %s » gardée en cache" % nom)
	var a := Matiere._papier(64, 64, 0.0, 11).get_data()
	var b := Matiere._papier(64, 64, 0.0, 11).get_data()
	check(a == b, "même graine, même papier (aucun hasard non semé)")


func test_contrastes_des_boites() -> void:
	var boites := {
		"feuille de papier de riz": [Encre.feuille(), Teintes.ENCRE],
		"consigne": [Encre.consigne(), Teintes.ENCRE],
		"rouleau": [Encre.rouleau(), Teintes.ENCRE],
		"sceau (bouton d'action)": [Encre.sceau(), Teintes.TEXTE_ACTION],
		"bande (bouton secondaire)": [Encre.bande(), Teintes.ENCRE],
	}
	for k in boites:
		var sb: StyleBox = boites[k][0]
		check(sb.has_meta("fond"), "%s : sa couleur de fond est déclarée" % k)
		var r := Vision.contraste_pire(boites[k][1], sb.get_meta("fond"))
		check(r >= 4.5, "%s : texte à %.1f:1" % [k, r])
	# le lavis du choix courant, au plus foncé, sous l'encre
	var lavis := Teintes.composer(Color(Teintes.LAVIS, 0.45), Teintes.BANDE)
	var r2 := Teintes.contraste(Teintes.ENCRE, lavis)
	check(r2 >= 4.5, "encre sur le lavis du choix courant : %.1f:1" % r2)
	var r3 := Teintes.contraste(Teintes.CHOIX, Teintes.PAPIER)
	check(r3 >= 4.5, "rouge des titres sur papier de riz : %.1f:1" % r3)


func test_accueil_verbe_et_sceau() -> void:
	var s: Control = TitleScript.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	eq(s.labels[0].text, "Peindre", "le verbe du monde : « Peindre » à la place de « Jouer »")
	var sb: StyleBox = s.boutons[0].get_theme_stylebox("panel")
	check(sb is StyleBoxTexture and sb.get_meta("fond") == Teintes.ACTION, "le bouton d'action est le sceau rouge")
	check(s.lavis_sceau.visible, "un lavis passe sous le sceau quand il est le choix courant")
	check(s.rouleau.visible and s.rouleau.mouse_filter == Control.MOUSE_FILTER_IGNORE, "le rouleau est un décor : il laisse passer le doigt")
	var r: Rect2 = s.rouleau.get_global_rect()
	check(r.encloses(s.boutons[0].get_global_rect()), "le sceau est posé sur le rouleau")
	await press("move_down")
	check(not s.lavis_sceau.visible and s.boutons[1].get_meta("marque").visible, "le lavis suit le choix courant")
	s.queue_free()


func test_mouvement_reduit() -> void:
	var m: Control = Encre.marque(Control.new())
	add_child(m.get_parent())
	Encre.mouvement = false
	m.allumer(true)
	eq(m.scale, Vector2.ONE, "mouvement réduit : le lavis ne respire pas")
	m.allumer(false)
	Encre.mouvement = true
	m.allumer(true)
	await phys(60)
	check(m.scale.x < 1.0 and m.scale.x >= 0.94, "au repos, le lavis s'imbibe (échelle seulement)")
	m.get_parent().queue_free()
