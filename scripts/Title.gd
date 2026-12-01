extends Control
## Écran titre de Kevencre : un seul gros bouton d'action (« Jouer », ou « Continuer » avec le chapitre),
## centré à 73 % de la hauteur ; les autres choix sont des boutons discrets en dessous.
## Les fenêtres (chapitres, commandes) s'ouvrent par-dessus, avec un voile sombre.

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Bouton := preload("res://scripts/title/TitleButtons.gd")
## Centre du bouton principal : 73 % de la hauteur (grille : entre 72 et 79 %), à 30 % de la largeur
## (à gauche de Sépia, qui court au milieu de la peinture du titre).
const PRINCIPAL_Y := 0.73
const PRINCIPAL_X := 0.3
const CHAPITRES := ["Chapitre 1 · Les Prés Délavés", "Chapitre 2 · La Forêt d'Aquarelle", "Chapitre 3 · Les Falaises d'Ocre", "Chapitre 4 · Le Délaveur", "Retour"]

var items := ["Jouer", "Chapitres", "Commandes", "Quitter"]
var sel := 0
var mode := "main"     # main, chapters, help
var labels: Array = []    # libellé de chaque choix, dans l'ordre du clavier
var boutons: Array = []   # panneau (cible au doigt) de chaque choix
var menu_panel: Control   # menu principal : bouton d'action + rangée de boutons discrets
var rangee: HBoxContainer
var chap_panel: PanelContainer
var chap_list: VBoxContainer
var voile: ColorRect
var help: PanelContainer
var t := 0.0
var cinzel: Font
var cinzel_gras: FontVariation
var motes: Array = []
var _souligne := PackedVector2Array()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_deferred("size", get_viewport_rect().size)
	get_viewport().size_changed.connect(_on_vp)
	cinzel = load("res://fonts/Cinzel.ttf")
	cinzel_gras = FontVariation.new()
	cinzel_gras.base_font = cinzel
	cinzel_gras.variation_embolden = 0.9
	_souligne.resize(12)
	var bg := TextureRect.new()
	if ResourceLoader.exists("res://art/titre.png"):
		bg.texture = load("res://art/titre.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var deco := Control.new()
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deco)
	deco.draw.connect(_deco.bind(deco))
	add_child(_titre("KEVENCRE", 118, Teintes.ENCRE, 18, 70))
	add_child(_titre("la dernière goutte d'encre", 30, Teintes.CHOIX, 10, 215))
	menu_panel = Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu_panel)
	rangee = HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 14)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_panel.add_child(rangee)
	voile = ColorRect.new()
	voile.color = Color(Teintes.ENCRE, 0.5)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	voile.visible = false
	add_child(voile)
	chap_panel = _fenetre()
	chap_panel.set_anchors_preset(Control.PRESET_CENTER)
	chap_panel.visible = false
	chap_list = VBoxContainer.new()
	chap_list.add_theme_constant_override("separation", 6)
	chap_list.custom_minimum_size = Vector2(560, 0)
	chap_panel.add_child(chap_list)
	add_child(chap_panel)
	help = _fenetre()
	help.set_anchors_preset(Control.PRESET_CENTER)
	help.position = Vector2(-380, -190)
	help.custom_minimum_size = Vector2(760, 0)
	var hl := Label.new()
	hl.add_theme_font_size_override("font_size", 21)
	hl.add_theme_color_override("font_color", Teintes.ENCRE)
	hl.text = "Courir : ← → ou A / D (Q sur clavier AZERTY)   ·   manette : croix ou stick\nSauter : Espace, C ou K   ·   manette : A\n   (maintenir pour sauter plus haut, sauter contre un mur pour rebondir)\nTrait d'encre : X, J ou Maj + direction   ·   manette : X ou RB\n   (8 directions, ton trait devient une plateforme un instant)\nPasser les dialogues : Espace ou Entrée\nPause : Échap ou P\n\nAstuce : le Trait d'encre se recharge en touchant le vrai sol,\nles fleurs-ressorts et les gouttes rouges.  Repeindre une Tache aussi !"
	if TouchControls.voulues():
		hl.text += "\n\nAu doigt : flèches à gauche, saut, Trait d'encre (»») et action (◎) à droite, pause en haut au milieu ;\ntouche un choix pour le valider, touche ce panneau pour le fermer."
	help.add_child(hl)
	help.mouse_filter = Control.MOUSE_FILTER_STOP
	help.gui_input.connect(func(ev: InputEvent) -> void:
		if mode == "help" and TouchControls.tape(ev):
			_fermer_aide())
	help.visible = false
	add_child(help)
	var trace := Control.new()
	trace.set_anchors_preset(Control.PRESET_FULL_RECT)
	trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trace)
	trace.draw.connect(_trait.bind(trace))
	var ver := Label.new()
	ver.text = "Kevencre · v" + Game.version()
	ver.add_theme_font_size_override("font_size", 16)
	ver.add_theme_color_override("font_color", Teintes.ENCRE)
	ver.add_theme_color_override("font_outline_color", Color(Teintes.PAPIER, 0.9))
	ver.add_theme_constant_override("outline_size", 6)
	ver.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ver.position = Vector2(-190, 14)
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ver)
	_build()
	Game.music("music_title")
	for i in 40:
		motes.append([Vector2(randf() * 1400, randf() * 800), randf_range(10, 40), randi() % 5, randf() * TAU])

func _titre(texte: String, taille: int, couleur: Color, contour: int, y: float) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", cinzel)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color(Teintes.PAPIER, 0.9))
	l.add_theme_constant_override("outline_size", contour)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(-420, y)
	l.custom_minimum_size = Vector2(840, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _fenetre() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Teintes.PAPIER, 0.97)
	sb.border_color = Teintes.ENCRE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p

func _main_items() -> Array:
	# Téléphone : pas de « Quitter » (on quitte par le système ; iOS interdit qu'une appli se ferme seule).
	var base := items.filter(func(s): return s != "Quitter") if OS.has_feature("mobile") else items
	if Game.read_save().is_empty():
		return base
	# Une partie en cours : « Continuer » devient l'action, « Nouvelle partie » un bouton discret.
	return ["Continuer", "Nouvelle partie"] + base.slice(1)

func _build() -> void:
	for box in [menu_panel, rangee, chap_list]:
		for c in box.get_children():
			if c != rangee:
				c.queue_free()
	labels.clear()
	boutons.clear()
	var chap := mode == "chapters"
	if chap:
		for s in CHAPITRES:
			_ajouter(Bouton.creer(s, false, cinzel), chap_list)
	else:
		var list := _main_items()
		for i in list.size():
			if i == 0:
				var d := Game.read_save()
				var sous := ""
				if list[0] == "Continuer" and not d.is_empty():
					sous = "Chapitre %d · %s" % [d["level"], Game.CHAPTERS[mini(int(d["level"]), 4)]]
				_ajouter(Bouton.creer(list[0], true, cinzel_gras, sous), menu_panel)
			else:
				_ajouter(Bouton.creer(list[i], false, cinzel), rangee)
	menu_panel.visible = not chap and mode != "help"
	chap_panel.visible = chap
	voile.visible = mode != "main"
	sel = 0
	_placer.call_deferred()
	_refresh()

func _ajouter(p: PanelContainer, parent: Control) -> void:
	p.gui_input.connect(_tap.bind(labels.size()))
	parent.add_child(p)
	labels.append(p.get_meta("label"))
	boutons.append(p)

## Bouton principal centré à PRINCIPAL_Y de la hauteur ; la rangée discrète en dessous ; fenêtres au centre.
func _placer() -> void:
	var vue := get_viewport_rect().size
	var cx := maxf(vue.x * PRINCIPAL_X, Bouton.PRINCIPAL.x / 2 + 24)
	if mode == "main" and not boutons.is_empty():
		var p: Control = boutons[0]
		p.size = p.get_combined_minimum_size()
		p.position = Vector2(cx - p.size.x / 2, vue.y * PRINCIPAL_Y - p.size.y / 2)
		rangee.size = rangee.get_combined_minimum_size()
		var x := clampf(cx - rangee.size.x / 2, 24, maxf(24, vue.x - rangee.size.x - 24))
		rangee.position = Vector2(x, minf(p.position.y + p.size.y + 14, vue.y - rangee.size.y - 10))
	chap_panel.size = chap_panel.get_combined_minimum_size()
	chap_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chap_panel.position = (vue - chap_panel.size) / 2

func _refresh() -> void:
	for i in labels.size():
		var on := i == sel
		Bouton.marquer(boutons[i], on)   # bord épais + soulignement (_trait) : pas seulement une couleur

func _process(delta: float) -> void:
	t += delta
	for m in motes:
		m[0].y -= m[1] * delta
		m[0].x += sin(t + m[3]) * 10 * delta
		if m[0].y < -20:
			m[0].y = 820
	for c in get_children():
		if c is Control and c.draw.get_connections().size() > 0:
			c.queue_redraw()
	if mode == "help":
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel"):
			_fermer_aide()
		return
	var suivant := Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down")
	var precedent := Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up")
	if mode == "main":   # menu principal : la rangée se parcourt aussi de gauche à droite
		suivant = suivant or Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right")
		precedent = precedent or Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left")
	if suivant:
		sel = (sel + 1) % labels.size()
		Game.sfx("blip", -8)
		_refresh()
	if precedent:
		sel = (sel + labels.size() - 1) % labels.size()
		Game.sfx("blip", -8)
		_refresh()
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		Game.sfx("confirm", -4)
		_choose()
	if Input.is_action_just_pressed("pause") and mode == "chapters":
		mode = "main"
		_build()

## Retour d'Android sur le menu principal : l'appli se ferme (ailleurs, le retour revient en arrière).
func peut_quitter() -> bool:
	return mode == "main"

func _fermer_aide() -> void:
	help.visible = false
	mode = "main"
	_build()
	sel = maxi(0, _main_items().find("Commandes"))   # avec « Continuer » en tête, ce n'est plus le 3e
	_refresh()

## Au doigt (ou à la souris) : toucher un choix le sélectionne et le valide.
func _tap(ev: InputEvent, i: int) -> void:
	if mode != "help" and TouchControls.tape(ev) and i < labels.size():
		sel = i
		_refresh()
		Game.sfx("confirm", -4)
		_choose()

func _choose() -> void:
	if mode == "main":
		match labels[sel].text:
			"Continuer":
				var n := Game.load_game()
				if n > 0:
					Game.main.goto("level", n)
			"Jouer", "Nouvelle partie":
				Game.new_game()
				Game.main.goto("intro")
			"Chapitres":
				mode = "chapters"
				_build()
			"Commandes":
				mode = "help"
				menu_panel.visible = false
				voile.visible = true
				help.visible = true
			"Quitter":
				get_tree().quit()
	else:
		if sel == 4:
			mode = "main"
			_build()
			return
		Game.new_game()
		var n := sel + 1
		Game.has_brush = n > 1
		Game.main.goto("level", n, true)  # rejeu : la sauvegarde n'est pas écrasée

func _deco(c: Control) -> void:
	for m in motes:
		var col: Color = Game.PALETTE[m[2]]
		c.draw_circle(m[0], 3 + sin(t * 2 + m[3]) * 1.5, Color(col, 0.55))

## Soulignement à l'encre sous le choix courant (repère de forme, en plus de la couleur et du bord),
## dessiné par-dessus les boutons dans un tableau réutilisé.
func _trait(c: Control) -> void:
	if mode == "help" or labels.size() <= sel or not is_instance_valid(labels[sel]):
		return
	var l: Label = labels[sel]
	var r := l.get_global_rect()
	var w := minf(r.size.x, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
	var cx := r.get_center().x
	var y := r.end.y - 2
	for i in 12:
		var f := i / 11.0
		_souligne[i] = Vector2(cx - w / 2 - 6 + f * (w + 12), y + sin(f * 9 + t * 4) * 1.5)
	var action: bool = boutons[sel].get_meta("action", false)
	c.draw_polyline(_souligne, Teintes.TEXTE_ACTION if action else Color(Teintes.CHOIX, 0.85), 4.0, true)

func _on_vp() -> void:
	set_deferred("size", get_viewport_rect().size)
	_placer.call_deferred()
