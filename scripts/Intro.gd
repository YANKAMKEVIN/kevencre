extends Control
## Le conte d'ouverture : trois pages courtes, et un bouton « Passer » toujours à portée de doigt
## (au plus deux touchers entre l'écran titre et le premier geste de jeu).

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Bouton := preload("res://scripts/title/TitleButtons.gd")

var pages := [
	"Il était une fois un monde peint à la main.\nLes rivières étaient d'outremer, les coquelicots de vermillon,\net chaque matin un vieux peintre ajoutait une touche de lumière au ciel.",
	"Puis le peintre s'endormit.\nEt du fond de son atelier sortit le Délaveur, un géant de térébenthine grise.\nIl but les couleurs de tout ce qu'il touchait.",
	"Il ne resta qu'une seule goutte d'encre,\ntombée du pinceau au moment où le peintre fermait les yeux.\nElle s'appelait Sépia.",
]
var i := 0
var label: Label
var hint: Label
var t := 0.0
var cool := 0.5
var passer: PanelContainer
var parti := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_deferred("size", get_viewport_rect().size)
	get_viewport().size_changed.connect(_on_vp)
	var bg := TextureRect.new()
	if ResourceLoader.exists("res://art/intro.png"):
		bg.texture = load("res://art/intro.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1, 1, 1, 0.55)
	add_child(bg)
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var gras := FontVariation.new()   # traits plus épais : l'encre se lit mieux que son contour
	gras.base_font = load("res://fonts/Cinzel.ttf")
	gras.variation_embolden = 0.6
	label.add_theme_font_override("font", gras)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Game.INK)
	label.add_theme_color_override("font_outline_color", Color(0.97, 0.94, 0.87, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_constant_override("line_spacing", 10)
	add_child(label)
	hint = Label.new()
	hint.text = "Touche l'écran pour continuer" if TouchControls.voulues() else "Espace ou (A) pour continuer · Échap pour passer"
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-300, -70)
	hint.custom_minimum_size = Vector2(600, 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 21)
	hint.add_theme_color_override("font_color", Teintes.ENCRE)
	hint.add_theme_color_override("font_outline_color", Color(Teintes.PAPIER, 0.9))
	hint.add_theme_constant_override("outline_size", 4)
	var nunito_gras := FontVariation.new()
	nunito_gras.base_font = load("res://fonts/Nunito.ttf")
	nunito_gras.variation_embolden = 0.8
	hint.add_theme_font_override("font", nunito_gras)
	add_child(hint)
	passer = Bouton.creer("Passer  ›", false, load("res://fonts/Cinzel.ttf"))
	passer.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	passer.position = Vector2(-Bouton.CIBLE * 1.4 - 40, 24)
	passer.gui_input.connect(func(ev: InputEvent) -> void:
		if TouchControls.tape(ev):
			passer.accept_event()
			_jouer())
	add_child(passer)
	Game.music("music_title")
	_show()

func _show() -> void:
	label.text = pages[i]
	label.modulate.a = 0
	var tw := create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.8)

func _process(delta: float) -> void:
	t += delta
	cool -= delta
	hint.modulate.a = 0.9 + 0.1 * sin(t * 3)   # pulsation douce : le texte reste lisible
	if cool <= 0 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")):
		cool = 0.5
		i += 1
		Game.sfx("blip", -8)
		if i >= pages.size():
			_jouer()
		else:
			_show()
	if Input.is_action_just_pressed("pause"):
		_jouer()

## Fin du conte (dernière page ou « Passer ») : le premier chapitre, une seule fois.
func _jouer() -> void:
	if parti:
		return
	parti = true
	Game.main.goto("level", 1)

func _on_vp() -> void:
	set_deferred("size", get_viewport_rect().size)
