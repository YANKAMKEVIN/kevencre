extends "res://tests/TestCase.gd"
## Pause automatique quand la fenêtre passe en arrière-plan.


func test_pause_en_arriere_plan() -> void:
	var l := await make_level(box(20, 16, 12))
	Game.pause_on_focus_loss = true
	Game.timing = true
	l.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(l.hud.paused and get_tree().paused, "fenêtre en arrière-plan : le jeu se met en pause")
	var t0 := Game.time
	await get_tree().process_frame
	await get_tree().process_frame
	eq(Game.time, t0, "le temps de jeu ne court plus pendant la pause")
	l.hud._set_pause(false)
	check(not get_tree().paused, "on reprend depuis le menu pause")
	l.hud.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(l.hud.paused, "application mise en veille (mobile) : pause aussi")
	l.hud._set_pause(false)
	Game.pause_on_focus_loss = false


func test_pas_de_pause_pendant_un_dialogue_ou_une_victoire() -> void:
	var l := await make_level(box(20, 16, 12))
	Game.pause_on_focus_loss = true
	l.hud.dlg_active = true
	l.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not l.hud.paused, "un dialogue en cours n'ouvre pas le menu pause par-dessus")
	l.hud.dlg_active = false
	l.finished = true
	l.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not l.hud.paused, "chapitre fini : pas de pause")
	l.finished = false
	Game.pause_on_focus_loss = false
	l.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not l.hud.paused, "les robots de test désactivent la pause automatique")
	get_tree().paused = false


## Bogue corrigé : pause ouverte pendant la demi-seconde qui précède le dialogue de l'autel (ou l'arrivée
## du Délaveur) : le dialogue s'affichait par-dessus le menu pause, et à sa fin le jeu repartait avec le
## menu encore affiché (Saut choisissait alors « Reprendre » ou « Écran titre » en pleine partie).
func test_dialogue_attend_la_fin_de_la_pause() -> void:
	var l := await make_level(box(20, 16, 12))
	Game.has_brush = false
	var shrine := Node2D.new()
	shrine.position = foot(8, 12)
	l.world.add_child(shrine)
	l.shrine_event(shrine)
	l.hud._set_pause(true)
	await get_tree().create_timer(0.9).timeout
	check(not l.hud.dlg_active and l.hud.pause_box.visible, "pause ouverte : le dialogue de l'autel attend")
	check(get_tree().paused, "le jeu reste en pause")
	l.hud._set_pause(false)
	await get_tree().process_frame
	await get_tree().process_frame
	check(l.hud.dlg_active and l.hud.dlg.visible, "on reprend : le dialogue s'affiche")
	check(not l.hud.pause_box.visible and not l.hud.paused, "le menu pause n'est plus affiché")
	check(get_tree().paused, "le dialogue arrête le jeu, comme d'habitude")
	for i in 40:
		if not l.hud.dlg_active:
			break
		l.hud._advance()
		l.hud._advance()
		await get_tree().process_frame
	check(not l.hud.dlg_active and not get_tree().paused, "fin du dialogue : le jeu repart")
	check(not l.hud.pause_box.visible, "sans menu pause par-dessus la partie")
	check(Game.has_brush, "Sépia a reçu le Trait d'encre")
	get_tree().paused = false
