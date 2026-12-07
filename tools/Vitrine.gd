extends Node
## Vitrine : captures fixes de l'interface (titre, chapitres, jeu avec le HUD, pause) pour relire
## l'habillage à l'œil. Avec un écran (xvfb) :
## godot --path . --rendering-driver opengl3 --resolution 1600x720 -- --vitrine=/dossier --touch

var out := "/tmp/kevencre_vitrine"
var main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vitrine="):
			out = a.substr(10)
	DirAccess.make_dir_recursive_absolute(out)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.pause_on_focus_loss = false
	seed(7)
	main = get_parent()
	await get_tree().process_frame
	main.goto("title")
	await _attendre(1.6)
	await _shot("1_titre")
	var titre: Node = main.current.get_child(0)
	titre.mode = "chapters"
	titre._build()
	await _attendre(0.6)
	await _shot("2_chapitres")
	Game.new_game()
	main.goto("level", 1, true)
	await _attendre(2.0)
	var lvl: Node = main.current
	if lvl.hud.dlg_active:
		lvl.hud._advance()
	await _attendre(4.5)   # le bandeau de chapitre s'efface
	for e in lvl.find_children("*", "", true, false):   # la consigne du premier panneau, comme près de lui
		if "text" in e and e.get_script() and str(e.get_script().resource_path).ends_with("Sign.gd"):
			lvl.hud.show_hint(e.text, e)
			break
	await _attendre(0.5)
	await _shot("3_jeu")
	lvl.hud._set_pause(true)
	await _attendre(0.4)
	await _shot("4_pause")
	lvl.hud._set_pause(false)
	lvl.hud.say([load("res://scripts/level/LevelStory.gd").SHRINE[2]])   # une vraie réplique du jeu
	await _attendre(2.0)
	await _shot("5_dialogue")
	lvl.hud._advance()
	main.goto("intro")
	await _attendre(1.6)
	await _shot("6_conte")
	main.goto("ending")
	await _attendre(4.0)
	await _shot("7_fin")
	get_tree().quit()


func _attendre(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _shot(nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + nom + ".png")
	print("VITRINE ", nom)
