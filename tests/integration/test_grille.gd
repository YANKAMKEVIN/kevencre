extends "res://tests/TestCase.gd"
## Grille top 10 des jeux mobiles, mesurée dans le vrai jeu : bouton principal de l'accueil (taille et
## hauteur), touchers avant de jouer (2 au plus), premier geste en moins de 10 s, main fantôme visible
## puis disparue (et un toucher qui la traverse), contraste des textes, cibles d'au moins 44 points.

const TitleScript := preload("res://scripts/Title.gd")
const EndingScript := preload("res://scripts/Ending.gd")
const Bouton := preload("res://scripts/title/TitleButtons.gd")
const Vision := preload("res://tests/support/Vision.gd")
const Teintes := preload("res://scripts/hud/Teintes.gd")
## Le plus petit téléphone couché : 320 points de haut pour 720 px de vue.
const PT := Bouton.POINTS_PAR_PX


func _ecran(script: Script) -> Control:
	var s: Control = script.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


## Toucher (souris émulée par le doigt, comme sur Android) au centre d'un contrôle, en coordonnées de la vue.
func _toucher(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	for appui in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = appui
		ev.position = p
		ev.global_position = p
		get_viewport().push_input(ev, true)
		await get_tree().process_frame


## Toutes les cibles au doigt visibles d'un écran.
func _cibles(n: Node) -> Array:
	return n.find_children("*", "Control", true, false).filter(func(c: Control) -> bool:
		return c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is ColorRect))


## Contraste d'un texte affiché : contre son contour s'il en a un, sinon contre le panneau qui le porte.
func _contraste(l: Label) -> float:
	var fg: Color = l.get_theme_color("font_color")
	fg.a *= l.modulate.a
	if l.get_theme_constant("outline_size") > 0:
		return Vision.contraste_pire(fg, l.get_theme_color("font_outline_color"))
	var p := l.get_parent()
	while p != null:
		if p.has_meta("fond"):   # décor de l'habillage (rouleau) : la couleur sur laquelle le texte se lit
			return Vision.contraste_pire(fg, p.get_meta("fond"))
		if p is PanelContainer:
			var sb := (p as PanelContainer).get_theme_stylebox("panel")
			if sb.has_meta("fond"):   # boîte peinte de l'habillage (papier, sceau, bande)
				return Vision.contraste_pire(fg, sb.get_meta("fond"))
			if sb is StyleBoxFlat:
				return Vision.contraste_pire(fg, (sb as StyleBoxFlat).bg_color)
		p = p.get_parent()
	return 0.0   # texte posé à même la peinture, sans contour : illisible sur un fond clair ou sombre


func _verifier_textes(n: Node, ecran: String) -> void:
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text != "":
			var r := _contraste(l)
			check(r >= 4.5, "%s, « %s » : contraste %.1f:1" % [ecran, (l as Label).text.substr(0, 30), r])


func _verifier_cibles(n: Node, ecran: String) -> void:
	var cibles := _cibles(n)
	check(cibles.size() > 0, "%s : au moins une cible au doigt" % ecran)
	for c in cibles:
		var r: Rect2 = c.get_global_rect()
		check(r.size.x * PT >= 44.0 and r.size.y * PT >= 44.0, "%s : cible %s de %.0f × %.0f points (≥ 44)" % [ecran, c.name, r.size.x * PT, r.size.y * PT])


func test_accueil_un_seul_gros_bouton() -> void:
	var s := await _ecran(TitleScript)
	var b: Control = s.boutons[0]
	var r := b.get_global_rect()
	var vue := get_viewport().get_visible_rect().size
	check(b.get_meta("action"), "le premier choix est le bouton d'action")
	eq(s.boutons.filter(func(x: Control) -> bool: return x.get_meta("action")).size(), 1, "une seule couleur d'action : un seul bouton d'action")
	check(r.size.x * PT >= 240.0 and r.size.y * PT >= 52.0, "bouton principal d'au moins 240 × 52 points (%.0f × %.0f)" % [r.size.x * PT, r.size.y * PT])
	var h := r.get_center().y / vue.y
	check(h >= 0.72 and h <= 0.79, "bouton principal centré entre 72 et 79 %% de la hauteur (%.1f %%)" % (h * 100.0))
	for x in s.boutons.slice(1):
		check((x as Control).get_global_rect().size.y < r.size.y and (x as Control).get_global_rect().size.x < r.size.x, "« %s » reste discret, plus petit que le bouton principal" % x.get_meta("label").text)
	_verifier_cibles(s, "titre")
	_verifier_textes(s, "titre")
	s.queue_free()


func test_fenetres_du_titre() -> void:
	var s := await _ecran(TitleScript)
	await press("move_down")
	await press("jump")
	await get_tree().process_frame
	eq(s.mode, "chapters", "« Chapitres » ouvre sa fenêtre")
	check(s.voile.visible, "par-dessus, avec un voile sombre")
	_verifier_cibles(s, "chapitres")
	_verifier_textes(s, "chapitres")
	s.queue_free()


func test_fin_de_partie() -> void:
	var s := await _ecran(EndingScript)
	var labels := s.find_children("*", "Label", true, false)
	check(labels.size() >= 5 and labels.all(func(l: Label) -> bool: return l.get_parent().modulate.a < 0.5 or l.modulate.a < 0.5 or l.get_parent() is VBoxContainer), "les éléments arrivent en file (invisibles au départ)")
	await until(func() -> bool: return s.retour.modulate.a >= 1.0, 600)
	check(s.retour.modulate.a >= 1.0, "le bouton « Écran titre » arrive en dernier")
	var textes := labels.map(func(l: Label) -> String: return l.text)
	check(textes.any(func(t: String) -> bool: return t.contains("pigment")), "ce qui reste à trouver est dit")
	check(not textes.any(func(t: String) -> bool: return t.contains("Revanche")), "pas de « Revanche » après une victoire")
	_verifier_cibles(s, "fin")
	_verifier_textes(s, "fin")
	s.queue_free()


func test_echec_court_qui_dit_pourquoi() -> void:
	var l := await make_level(box(20, 16, 12))
	l.hud.visible = true
	l.player.global_position.y = l.bottom_y() + 10
	l.player.hp = 1
	l.hazard_hit(l.player)
	await get_tree().process_frame
	check(l.player.dead and l.hud.carte.visible, "une chute affiche la carte d'échec")
	var texte := ""
	for x in l.hud.carte.find_children("*", "Label", true, false):
		texte += (x as Label).text + " "
	check(texte.contains("vide"), "elle dit pourquoi : « %s »" % texte.strip_edges())
	check(await until(func() -> bool: return not l.player.dead, 360), "la reprise est automatique (aucun toucher)")
	await until(func() -> bool: return not l.hud.carte.visible, 120)
	check(not l.hud.carte.visible, "la carte s'efface à la reprise")
	l.queue_free()
	await phys(2)


func test_carte_de_victoire() -> void:
	var l := await make_level(box(20, 16, 12), 1, true)
	l.hud.visible = true
	l.complete()
	await get_tree().process_frame
	var labels: Array = l.hud.carte.find_children("*", "Label", true, false)
	eq(labels.size(), 3, "titre, performance, prochaine récompense")
	check(labels[0].text in preload("res://scripts/hud/Praise.gd").TITRES, "un titre de victoire")
	check(labels[2].text.begins_with("Ensuite : Chapitre 2"), "la prochaine récompense en dernier")
	check(labels[1].modulate.a < 0.5 and labels[2].modulate.a < 0.5, "les éléments arrivent en file")
	await until(func() -> bool: return labels[2].modulate.a >= 1.0, 240)
	check(labels[2].modulate.a >= 1.0, "toute la carte est là en moins d'une seconde")
	_verifier_textes(l.hud.carte, "victoire")
	await until(func() -> bool: return Game.main.current != null and "num" in Game.main.current and Game.main.current.num == 2, 900)
	await until(func() -> bool: return not Game.main.busy, 120)
	if Game.main.current:
		Game.main.current.queue_free()
		Game.main.current = null
	l.queue_free()
	await phys(2)


## Parcours d'un nouveau joueur au doigt : titre -> « Peindre » -> conte -> « Passer » -> chapitre 1,
## puis la main fantôme désigne la flèche droite ; un toucher à travers la main fait courir Sépia.
func test_nouveau_joueur_au_doigt() -> void:
	var tc: CanvasLayer = TouchControls.new()
	tc.name = "TouchControls"
	Game.main.add_child(tc)
	tc.force = true
	for b in tc.boutons.values():
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	var debut := Engine.get_process_frames()   # temps du jeu : --fixed-fps 60, une image = 1/60 s
	var touchers := 0
	Game.main.goto("title")
	await until(func() -> bool: return not Game.main.busy and Game.main.current != null, 120)
	var titre: Control = Game.main.current.get_child(0)
	await get_tree().process_frame
	eq(titre.labels[0].text, "Peindre", "nouveau joueur : « Peindre »")
	await _toucher(titre.boutons[0])
	touchers += 1
	await until(func() -> bool: return not Game.main.busy and Game.main.current != null and Game.main.current.get_child_count() > 0 and Game.main.current.get_child(0).has_method("_jouer"), 240)
	var conte: Control = Game.main.current.get_child(0)
	check(conte.has_method("_jouer"), "le conte s'ouvre")
	await _toucher(conte.passer)
	touchers += 1
	var pret := await until(func() -> bool:
		var c: Node = Game.main.current
		return c != null and "num" in c and c.player != null and not Game.main.busy and not c.player.frozen, 600)
	check(pret, "« Passer » mène au chapitre 1, jouable")
	check(touchers <= 2, "au plus 2 touchers entre l'accueil et le jeu (%d)" % touchers)
	var l: Node = Game.main.current
	var guide: Node = l.get_node_or_null("Guide")
	check(guide != null, "chapitre 1, nouveau joueur au doigt : la main fantôme est là")
	await get_tree().process_frame
	await get_tree().process_frame
	if guide:
		check(guide.main.visible and guide.voile.visible, "la main désigne la flèche droite, le reste est assombri")
		eq(guide.voile.mouse_filter, Control.MOUSE_FILTER_IGNORE, "le voile laisse passer le doigt")
	# toucher la flèche droite à travers la main : Sépia court
	var b: TouchScreenButton = tc.boutons["move_right"]
	var c := b.position + Vector2(TouchControls.R_GRAND, TouchControls.R_GRAND)
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = c
	ev.pressed = true
	get_viewport().push_input(ev, true)
	var geste := await until(func() -> bool: return l.get_node_or_null("Guide") == null or l.get_node("Guide").fini, 240)
	var secondes := (Engine.get_process_frames() - debut) / 60.0
	check(geste, "le toucher à travers la main fait courir Sépia : premier geste fait")
	check(secondes < 10.0, "premier geste en moins de 10 s (%.1f s)" % secondes)
	ev = ev.duplicate()
	ev.pressed = false
	get_viewport().push_input(ev, true)
	check(Game.guide_vu, "le drapeau est posé")
	eq(Game.read_save().get("guide"), true, "et sauvegardé : la main ne reviendra pas")
	await until(func() -> bool: return l.get_node_or_null("Guide") == null, 120)
	check(l.get_node_or_null("Guide") == null, "la main a disparu")
	tc.queue_free()
	Game.main.current.queue_free()
	Game.main.current = null
	await phys(2)
