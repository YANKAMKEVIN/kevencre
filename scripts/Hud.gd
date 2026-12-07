extends CanvasLayer
## Interface : vies, Trait d'encre, gouttes, panneaux, dialogues, pause.
## Le dessin des jauges est dans hud/HudDraw.gd. Habillage « encre de Chine » (encre/Encre.gd) : consignes
## et dialogues sur papier de riz, nom de qui parle sur un sceau, pause sur un rouleau suspendu.

const HudDraw := preload("res://scripts/hud/HudDraw.gd")
const Carte := preload("res://scripts/hud/Carte.gd")
const Teintes := preload("res://scripts/hud/Teintes.gd")
const Encre := preload("res://scripts/encre/Encre.gd")
const PAUSE_ITEMS := ["Reprendre", "Revenir au chevalet", "Écran titre"]

signal dialogue_done

var level: Node
var ctl: Control
var hint_panel: PanelContainer
var hint_label: Label
var hint_owner: Variant = null
var banner_box: VBoxContainer
var toast_box: PanelContainer
var toast_title: Label
var toast_text: Label
var dlg: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_lines: Array = []
var dlg_i := 0
var dlg_active := false
var dlg_cool := 0.0
var pause_box: PanelContainer
var carte: PanelContainer   # victoire d'un chapitre ou chute (Carte.gd)
var pause_btns: Array = []
var pause_marques: Array = []   # lavis sous chaque choix de la pause (Encre.marque)
var pause_i := 0
var paused := false
var t := 0.0
var lettrage: Font   # Yuji Syuku chargée d'encre : titres des cartes et des bandeaux
var shown_hp := 5.0
# dessin (HudDraw) : police, tableaux réutilisés, texte des gouttes refait quand il change
var police: Font
var bande: StyleBox
var heart_pts := PackedVector2Array()
var heart_ring := PackedVector2Array()
var tip_pts := PackedVector2Array()
var drops_shown := -1
var drops_text := ""

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	lettrage = Encre.police_grasse(36)
	HudDraw.init(self)
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ctl)
	ctl.draw.connect(_draw_hud)
	# panneau d'aide
	hint_panel = _panel(Encre.consigne())
	hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_panel.position = Vector2(-380, -150)
	hint_panel.custom_minimum_size = Vector2(760, 0)
	hint_label = _label(21)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(720, 0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_panel.add_child(hint_label)
	hint_panel.modulate.a = 0
	add_child(hint_panel)
	# bandeau de chapitre
	banner_box = VBoxContainer.new()
	banner_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_box.position = Vector2(-400, 110)
	banner_box.custom_minimum_size = Vector2(800, 0)
	banner_box.modulate.a = 0
	add_child(banner_box)
	# toast
	toast_box = _panel()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.position = Vector2(-330, 90)
	toast_box.custom_minimum_size = Vector2(660, 0)
	var v := VBoxContainer.new()
	toast_title = _label(26, true)
	toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_text = _label(19)
	toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_text.custom_minimum_size = Vector2(620, 0)
	toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(toast_title)
	v.add_child(toast_text)
	toast_box.add_child(v)
	toast_box.modulate.a = 0
	add_child(toast_box)
	# dialogue
	dlg = _panel()
	dlg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dlg.position = Vector2(-440, -210)
	dlg.custom_minimum_size = Vector2(880, 170)
	var dv := VBoxContainer.new()
	dlg_name = _label(23, true)   # qui parle : son nom sur un sceau rouge
	dlg_name.add_theme_color_override("font_color", Teintes.TEXTE_ACTION)
	var cachet := _panel(Encre.sceau())
	cachet.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cachet.add_child(dlg_name)
	dlg_text = _label(22)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(840, 0)
	dv.add_child(cachet)
	dv.add_child(dlg_text)
	dlg.add_child(dv)
	dlg.visible = false
	dlg.mouse_filter = Control.MOUSE_FILTER_STOP   # au doigt : toucher la bulle fait avancer le dialogue
	dlg.gui_input.connect(_tap_dialogue)
	add_child(dlg)
	# pause
	pause_box = _panel(Encre.rouleau(56, 60))
	pause_box.set_anchors_preset(Control.PRESET_CENTER)
	pause_box.position = Vector2(-240, -238)
	pause_box.custom_minimum_size = Vector2(480, 500)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 0)
	var pt := _label(44, true)
	pt.text = "Pause"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pt)
	for s in PAUSE_ITEMS:
		var l := _label(24)
		l.text = s
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(380, 100)   # cible au doigt : 44 points sur le plus petit téléphone
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var choix := PanelContainer.new()   # la cible au doigt : le libellé et son lavis
		choix.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		choix.mouse_filter = Control.MOUSE_FILTER_STOP
		choix.gui_input.connect(_tap_pause.bind(pause_btns.size()))
		pause_marques.append(Encre.marque(choix))
		choix.add_child(l)
		pv.add_child(choix)
		pause_btns.append(l)
	pause_box.add_child(pv)
	pause_box.visible = false
	add_child(pause_box)
	carte = Carte.new()
	carte.set_anchors_preset(Control.PRESET_CENTER_TOP)
	carte.position = Vector2(-340, 150)
	carte.custom_minimum_size = Vector2(680, 0)
	add_child(carte)

func _panel(sb: StyleBox = Encre.feuille(24, 14)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _label(size: int, titre := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Teintes.ENCRE)
	if titre:
		l.add_theme_font_override("font", Encre.police(size, true))
	return l

# ------------------------------------------------------------------ messages
func show_hint(text: String, who: Variant) -> void:
	if text == "":
		return
	hint_owner = who
	hint_label.text = text
	var tw := create_tween()
	tw.tween_property(hint_panel, "modulate:a", 1.0, 0.25)

func hide_hint(who: Variant) -> void:
	if who != hint_owner:
		return
	hint_owner = null
	var tw := create_tween()
	tw.tween_property(hint_panel, "modulate:a", 0.0, 0.3)

func banner(top: String, title: String) -> void:
	for c in banner_box.get_children():
		c.queue_free()
	var a := _label(24, true)
	a.text = top
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := _label(52, true)
	b.text = title
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_color_override("font_outline_color", Teintes.PAPIER)
	b.add_theme_constant_override("outline_size", 10)
	a.add_theme_color_override("font_outline_color", Teintes.PAPIER)
	a.add_theme_constant_override("outline_size", 8)
	banner_box.add_child(a)
	banner_box.add_child(b)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(banner_box, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.6)
	tw.tween_property(banner_box, "modulate:a", 0.0, 1.0)

func toast(title: String, text: String, col := Color(0.2, 0.2, 0.3)) -> void:
	toast_title.text = title
	toast_title.add_theme_color_override("font_color", Teintes.lisible(col.darkened(0.2), Teintes.panneau_pire()))
	toast_text.text = text
	var tw := create_tween()
	tw.tween_property(toast_box, "modulate:a", 1.0, 0.3)
	tw.tween_interval(5.0)
	tw.tween_property(toast_box, "modulate:a", 0.0, 0.6)

func say(lines: Array) -> void:
	# Pause ouverte juste avant (pendant le court délai qui précède l'autel, l'arrivée ou la chute du
	# Délaveur) : le dialogue attend que le joueur reprenne, sinon il s'afficherait par-dessus le menu
	# et sa fin relancerait le jeu avec le menu pause encore affiché.
	while paused and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	dlg_lines = lines
	dlg_i = 0
	dlg_active = true
	dlg.visible = true
	dlg_cool = 0.3
	get_tree().paused = true
	_show_line()
	await dialogue_done

func _show_line() -> void:
	var l: Array = dlg_lines[dlg_i]
	dlg_name.text = l[0]
	dlg_text.text = l[1]
	dlg_text.visible_ratio = 0.0
	Game.sfx("blip", -12, 1.0 + randf() * 0.1)

func _advance() -> void:
	if dlg_text.visible_ratio < 1.0:
		dlg_text.visible_ratio = 1.0
		return
	dlg_i += 1
	if dlg_i >= dlg_lines.size():
		dlg_active = false
		dlg.visible = false
		get_tree().paused = false
		dialogue_done.emit()
	else:
		_show_line()

# ------------------------------------------------------------------ boucle
func _process(delta: float) -> void:
	t += delta
	dlg_cool -= delta
	if dlg_active:
		var n := dlg_text.text.length()
		if n > 0:
			dlg_text.visible_ratio = minf(1.0, dlg_text.visible_ratio + delta * 55.0 / n)
		if dlg_cool <= 0 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")):
			dlg_cool = 0.12
			_advance()
	elif paused:
		if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
			pause_i = (pause_i + 2) % 3
			_refresh_pause()
			Game.sfx("blip", -10)
		if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
			pause_i = (pause_i + 1) % 3
			_refresh_pause()
			Game.sfx("blip", -10)
		if Input.is_action_just_pressed("pause"):
			_set_pause(false)
		elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
			_choisir_pause(pause_i)
	elif Input.is_action_just_pressed("pause") and not level.finished:
		_set_pause(true)
	ctl.queue_redraw()

## Fenêtre ou onglet en arrière-plan, application mise en veille : le jeu se met en pause
## (le temps de jeu s'arrête, rien ne bouge) et attend le retour du joueur sur le menu pause.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT and what != NOTIFICATION_APPLICATION_PAUSED:
		return
	if Game.pause_on_focus_loss and not paused and not dlg_active and level and not level.finished and is_inside_tree():
		_set_pause(true)

func _choisir_pause(i: int) -> void:
	match i:
		0:
			_set_pause(false)
		1:
			_set_pause(false)
			if level.player and not level.player.dead and not level.finished:
				level.cause_forcee = "chevalet"
				level.player.die()
		2:
			_set_pause(false)
			Game.timing = false
			Game.main.goto("title")

func _tap_pause(ev: InputEvent, i: int) -> void:
	if paused and TouchControls.tape(ev):
		pause_i = i
		_refresh_pause()
		_choisir_pause(i)

func _tap_dialogue(ev: InputEvent) -> void:
	if dlg_active and dlg_cool <= 0 and TouchControls.tape(ev):
		dlg_cool = 0.12
		_advance()

func _set_pause(on: bool) -> void:
	paused = on
	pause_box.visible = on
	hint_panel.visible = not on   # la consigne se range derrière le rouleau
	pause_i = 0
	_refresh_pause()
	get_tree().paused = on
	Game.sfx("blip", -8, 0.8 if on else 1.1)

## Choix du menu pause : le texte n'est refait que quand la sélection change (pas à chaque image).
func _refresh_pause() -> void:
	for i in 3:
		pause_btns[i].add_theme_color_override("font_color", Teintes.ENCRE)   # sur le lavis, l'encre se lit mieux que le rouge
		pause_btns[i].text = ("›  " if i == pause_i else "") + PAUSE_ITEMS[i]
		pause_marques[i].allumer(i == pause_i and paused)

func _draw_hud() -> void:
	HudDraw.draw(self)
