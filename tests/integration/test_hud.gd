extends "res://tests/TestCase.gd"
## HUD : compteurs, menu pause au clavier, dessin sans allocation (tableaux réutilisés), dessin du Délaveur.

const LevelGrid := preload("res://scripts/level/LevelGrid.gd")
const BossScript := preload("res://scripts/Boss.gd")


func _level() -> Node2D:
	var l := await make_level(box(20, 16, 12))
	l.hud.visible = true
	return l


func test_compteur_de_gouttes() -> void:
	var l := await _level()
	Game.drops = 7
	await get_tree().process_frame
	await get_tree().process_frame
	eq(l.hud.drops_text, "7", "le compteur affiche les gouttes")
	var same: String = l.hud.drops_text
	await get_tree().process_frame
	check(is_same(same, l.hud.drops_text), "nombre inchangé : le texte n'est pas refait")
	Game.drops = 12
	await get_tree().process_frame
	await get_tree().process_frame
	eq(l.hud.drops_text, "12", "nouvelle goutte : le texte suit")


func test_tableaux_reutilises() -> void:
	var l := await _level()
	await phys(10)
	eq(l.hud.heart_pts.size(), 16, "cœurs : un seul tableau de 16 points")
	eq(l.hud.heart_ring.size(), 17, "contour des cœurs vides : 17 points")
	check(l.hud.heart_pts[0] != Vector2.ZERO, "les cœurs sont dessinés")
	check(l.hud.police != null and l.hud.lettrage != null, "polices chargées une fois")


func test_menu_pause_au_clavier() -> void:
	var l := await _level()
	await press("pause")
	check(l.hud.paused and get_tree().paused and l.hud.pause_box.visible, "Échap ouvre le menu pause")
	eq(l.hud.pause_btns[0].text, "›  Reprendre", "« Reprendre » est sélectionné")
	await press("move_down")
	eq(l.hud.pause_i, 1, "flèche bas : choix suivant")
	eq(l.hud.pause_btns[1].text, "›  Revenir au chevalet", "le choix courant est marqué")
	eq(l.hud.pause_btns[0].text, "Reprendre", "l'ancien choix n'est plus marqué")
	check(l.hud.pause_marques[1].visible and not l.hud.pause_marques[0].visible, "le lavis passe sous le choix courant (sa forme, pas seulement sa couleur)")
	for b in l.hud.pause_btns:   # la cible au doigt est le cadre du libellé (≥ 44 points sur le plus petit téléphone)
		var r: Rect2 = b.get_parent().get_global_rect()
		check(r.size.y * 320.0 / 720.0 >= 44.0 and r.size.x * 320.0 / 720.0 >= 44.0, "pause, « %s » : cible de %.0f points de haut" % [b.text, r.size.y * 320.0 / 720.0])
	await press("move_up")
	await press("move_up")
	eq(l.hud.pause_i, 2, "flèche haut depuis le premier : le dernier choix")
	await press("pause")
	check(not l.hud.paused and not get_tree().paused, "Échap referme le menu")
	await press("pause")
	eq(l.hud.pause_i, 0, "le menu se rouvre sur « Reprendre »")
	await press("jump")
	check(not get_tree().paused, "Saut sur « Reprendre » : le jeu repart")


func test_revenir_au_chevalet() -> void:
	var l := await _level()
	await press("pause")
	await press("move_down")
	await press("jump")
	check(not get_tree().paused, "le menu se ferme")
	check(l.player.dead, "« Revenir au chevalet » renvoie Sépia au dernier chevalet")


func test_dessin_du_delaveur() -> void:
	var l := await make_level(LevelGrid.arena(), 99)
	var b: Node2D = BossScript.new()
	b.level = l
	b.position = Vector2(l.W * TS / 2, 5.2 * TS)
	l.boss = b
	l.world.add_child(b)
	l.player.hp = 99
	b.flood_target = 1.0
	b.waves.append([400.0, 1, 500.0])
	b.markers.append([600.0, 0.8])
	b.exposed = true
	await phys(30)
	eq(b.blob_pts.size(), 24, "corps : un tableau de 24 points réutilisé")
	eq(b.flood_pts.size(), 43, "inondation : 41 points de surface et 2 coins")
	check(b.flood_pts[0] != Vector2.ZERO, "l'inondation est dessinée")
	check(b.blob_pts[0] != Vector2.ZERO, "le corps est dessiné")
	check(b.flood > 0.2, "l'eau monte")
