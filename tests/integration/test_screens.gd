extends "res://tests/TestCase.gd"
## Écrans : titre (menus au clavier), conte, fin, et les vrais chapitres construits depuis levels/N.txt.

const LevelGrid := preload("res://scripts/level/LevelGrid.gd")
const LevelStory := preload("res://scripts/level/LevelStory.gd")
const TitleScript := preload("res://scripts/Title.gd")
const IntroScript := preload("res://scripts/Intro.gd")
const EndingScript := preload("res://scripts/Ending.gd")


func _title() -> Control:
	var s: Control = TitleScript.new()
	add_child(s)
	await get_tree().process_frame
	return s


func _texts(s: Control) -> Array:
	return s.labels.map(func(l: Label) -> String: return l.text)


func test_titre_sans_sauvegarde() -> void:
	var s := await _title()
	eq(_texts(s), ["Peindre", "Chapitres", "Commandes", "Quitter"], "menu principal sans sauvegarde : un seul bouton d'action, « Peindre »")
	eq(s.sel, 0, "« Peindre » est choisi d'abord")
	await press("move_up")
	eq(s.sel, 3, "flèche haut depuis le premier choix : on arrive sur le dernier")
	await press("move_down")
	eq(s.sel, 0, "flèche bas depuis le dernier : retour au premier")
	await press("ui_down")
	eq(s.sel, 1, "les flèches de l'interface marchent aussi")


func test_commandes_aller_retour() -> void:
	var s := await _title()
	await press("move_down")
	await press("move_down")
	await press("jump")
	eq(s.mode, "help", "« Commandes » ouvre l'aide")
	check(s.help.visible and not s.menu_panel.visible, "l'aide remplace le menu")
	await press("pause")
	eq(s.mode, "main", "Échap referme l'aide")
	eq(s.labels[s.sel].text, "Commandes", "au retour, le curseur reste sur « Commandes »")


func test_commandes_avec_sauvegarde() -> void:
	Game.save_game()
	var s := await _title()
	eq(s.labels[0].text, "Continuer", "avec une sauvegarde, « Continuer » est en tête")
	for i in 3:
		await press("move_down")
	eq(s.labels[s.sel].text, "Commandes", "trois crans plus bas : « Commandes »")
	await press("jump")
	eq(s.mode, "help", "l'aide s'ouvre")
	await press("jump")
	# bogue corrigé : le curseur revenait sur le 3e choix (« Chapitres ») quand « Continuer » était présent
	eq(s.labels[s.sel].text, "Commandes", "au retour de l'aide, le curseur est sur « Commandes », pas sur « Chapitres »")


func test_menu_chapitres() -> void:
	var s := await _title()
	await press("move_down")
	await press("jump")
	eq(s.mode, "chapters", "« Chapitres » ouvre la liste")
	eq(s.labels.size(), 5, "4 chapitres et « Retour »")
	await press("pause")
	eq(s.mode, "main", "Échap revient au menu principal")
	await press("move_down")
	await press("jump")
	for i in 4:
		await press("move_down")
	eq(s.labels[s.sel].text, "Retour", "le dernier choix est « Retour »")
	await press("jump")
	eq(s.mode, "main", "« Retour » revient au menu principal")


func test_conte_tourne_les_pages() -> void:
	var s: Control = IntroScript.new()
	add_child(s)
	await get_tree().process_frame
	eq(s.label.text, s.pages[0], "le conte s'ouvre sur la première page")
	await press("jump")
	eq(s.i, 0, "un appui pendant le délai anti-rebond est ignoré")
	await until(func() -> bool: return s.cool <= 0.0, 120)
	await press("jump")
	eq(s.i, 1, "un appui tourne la page")
	eq(s.label.text, s.pages[1], "la deuxième page s'affiche")


func test_fin_selon_les_pigments() -> void:
	Game.time = 754.0
	Game.drops = 42
	Game.deaths = 3
	var s: Control = EndingScript.new()
	add_child(s)
	await get_tree().process_frame
	var all_text := _all_labels(s)
	check(all_text.contains("manque peut-être quelques pigments"), "sans les 5 pigments : fin ouverte")
	check(all_text.contains("Chutes : 3") and all_text.contains("Gouttes d'encre : 42") and all_text.contains("0 / 5"), "bilan : chutes, gouttes, pigments")
	s.queue_free()
	for i in 5:
		Game.pigments["test:%d" % i] = i
	var s2: Control = EndingScript.new()
	add_child(s2)
	await get_tree().process_frame
	check(_all_labels(s2).contains("ouvrit les yeux"), "avec les 5 pigments : la vraie fin")


func _all_labels(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "Label", true, false):
		out += (c as Label).text + "\n"
	return out


func test_vrais_chapitres() -> void:
	for n in [1, 2, 3]:
		Game.new_game()
		var grid := LevelGrid.load_grid(n)
		var l: Node2D = LevelScript.new()
		l.num = n
		l.replay = true
		add_child(l)
		await phys(3)
		var count := {}
		for e in l.world.get_children():
			var sc: Script = e.get_script()
			if sc:
				var k := sc.resource_path.get_file()
				count[k] = count.get(k, 0) + 1
		eq(count.get("Drop.gd", 0), LevelGrid.find(grid, "*").size(), "chapitre %d : une goutte par case *" % n)
		eq(count.get("Goal.gd", 0), 1, "chapitre %d : une seule sortie" % n)
		eq(l.checkpoints.size(), LevelGrid.find(grid, "C").size(), "chapitre %d : un chevalet par case C" % n)
		eq(count.get("Pigment.gd", 0), LevelGrid.find(grid, "P").size(), "chapitre %d : un pigment par case P" % n)
		var start: Vector2i = LevelGrid.find(grid, "S")[0]
		check(l.player.global_position.distance_to(foot(start.x, start.y)) < 8.0, "chapitre %d : Sépia part de la case S" % n)
		var signs: Array = l.world.get_children().filter(func(e: Node) -> bool: return e.get_script() and e.get_script().resource_path.ends_with("Sign.gd"))
		eq(signs.filter(func(e: Node) -> bool: return e.text != "").size(), mini(signs.size(), LevelStory.SIGNS.get(n, []).size()), "chapitre %d : chaque panneau a son texte" % n)
		check(not l.player.dead and l.player.is_on_floor(), "chapitre %d : Sépia tient debout au départ" % n)
		l.queue_free()
		await phys(2)


func test_chapitre_du_delaveur() -> void:
	var l: Node2D = LevelScript.new()
	l.num = 4
	l.replay = true
	Game.has_brush = true
	add_child(l)
	check(l.boss != null and l.player.frozen, "dernier chapitre : le Délaveur est là, Sépia attend le dialogue")
	var opened := await until(func() -> bool: return l.hud.dlg_active, 300)
	check(opened and get_tree().paused, "le dialogue d'ouverture met le jeu en pause")
	for i in 40:
		if not l.hud.dlg_active:
			break
		l.hud._advance()
		await get_tree().process_frame
	await phys(3)
	check(not l.hud.dlg_active and not get_tree().paused, "le dialogue se termine et le jeu reprend")
	check(l.boss.started and l.intro_done and not l.player.frozen, "après le dialogue, le combat commence")
	await phys(20)
	check(l.boss.blob_pts[0] != Vector2.ZERO, "le Délaveur est dessiné (tableaux de dessin remplis)")
	l.queue_free()
	await phys(2)


## Retour d'Android : il ne ferme l'appli que depuis le menu principal du titre.
func test_retour_android_quitte_seulement_le_menu_principal() -> void:
	var s := await _title()
	check(s.peut_quitter(), "menu principal : le retour quitte l'appli")
	s.mode = "chapters"
	check(not s.peut_quitter(), "choix des chapitres : le retour revient au menu")
	s.mode = "help"
	check(not s.peut_quitter(), "aide : le retour la referme")
	s.queue_free()


## Bogue corrigé : finir un chapitre lancé depuis le menu « Chapitres » ouvrait le suivant comme une
## vraie partie, qui écrasait la sauvegarde (chapitre, pigments, chutes, temps) au démarrage.
func test_rejeu_d_un_chapitre_ne_touche_pas_a_la_sauvegarde() -> void:
	Game.new_game()
	Game.level = 3
	Game.deaths = 7
	Game.pigments = {"1:5:5": 0}
	check(Game.save_game(), "une vraie partie est sauvegardée au chapitre 3")
	Game.new_game()   # comme le menu Chapitres
	var l := await make_level(box(20, 16, 12), 1, true)
	l.complete()
	var ok := await until(func() -> bool: return Game.main.current != null and "num" in Game.main.current and Game.main.current.num == 2, 900)
	check(ok, "la sortie mène au chapitre 2")
	if ok:
		check(Game.main.current.replay, "le chapitre suivant reste un rejeu")
	var d := Game.read_save()
	eq(d.get("level"), 3, "la sauvegarde reste au chapitre 3")
	eq(d.get("deaths"), 7, "les chutes de la vraie partie sont gardées")
	eq(d.get("pigments", {}).size(), 1, "le pigment trouvé est gardé")
	await until(func() -> bool: return not Game.main.busy, 120)
	if Game.main.current:
		Game.main.current.queue_free()
		Game.main.current = null
	l.queue_free()
	await phys(2)
