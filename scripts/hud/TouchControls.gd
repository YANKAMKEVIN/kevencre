extends CanvasLayer
class_name TouchControls
## Commandes au doigt (téléphone, tablette) : croix à gauche, saut, élan et action à droite, pause en haut au milieu.
## Chaque bouton est un TouchScreenButton lié à une action du jeu : plusieurs doigts à la fois, glisser
## d'une flèche à l'autre, et les menus marchent comme à la manette (flèches + saut pour valider).
## Les boutons restent hors de l'encoche, des coins arrondis et de la barre d'accueil (zone sûre).

## Rayons des boutons, en pixels de la vue (1280 × 720 de base, étirée en largeur).
const R_GRAND := 66.0
const R_MOYEN := 56.0
const R_PETIT := 50.0
const MARGE := 22.0

## Boutons : action, rayon, symbole dessiné.
const BOUTONS := {
	"move_left": [R_GRAND, "gauche"],
	"move_right": [R_GRAND, "droite"],
	"move_up": [R_PETIT, "haut"],
	"move_down": [R_PETIT, "bas"],
	"jump": [R_GRAND, "saut"],
	"dash": [R_MOYEN, "elan"],
	"interact": [R_MOYEN, "action"],
	"pause": [R_PETIT, "pause"],
}

var boutons := {}   # action -> TouchScreenButton
## Écran courant (Main.goto) : les boutons ne servent qu'en partie ; titre et récits se jouent en touchant.
var ecran := "title":
	set(v):
		ecran = v
		for b in boutons.values():
			b.visible = v == "level"
var force := false  # --touch : visibles même sans écran tactile (tests, captures)


## Les commandes au doigt sont utiles : écran tactile, ou forcé par --touch.
static func voulues() -> bool:
	return DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()


## Un toucher (ou un clic) : Godot émule le doigt en souris pour l'interface (menus, dialogues).
static func tape(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT


## Centre de chaque bouton dans la vue de taille `vue`, en restant dans la zone sûre `sure`.
static func disposition(vue: Vector2, sure: Rect2) -> Dictionary:
	var z := sure.intersection(Rect2(Vector2.ZERO, vue))
	if z.size.x < 1 or z.size.y < 1:
		z = Rect2(Vector2.ZERO, vue)
	var g := z.position + Vector2(MARGE, -MARGE) + Vector2(0, z.size.y)   # coin bas gauche
	var d := z.end - Vector2(MARGE, MARGE)                               # coin bas droit
	var pas := R_GRAND * 1.55
	var croix := g + Vector2(pas + R_GRAND, -pas * 0.92 - R_PETIT)
	var saut := d - Vector2(R_GRAND, R_GRAND)
	return {
		"move_left": croix + Vector2(-pas, 0),
		"move_right": croix + Vector2(pas, 0),
		"move_up": croix + Vector2(0, -pas),
		"move_down": croix + Vector2(0, pas * 0.92),
		"jump": saut,
		"dash": saut + Vector2(-R_GRAND - R_MOYEN - 26, R_GRAND - R_MOYEN),
		"interact": saut + Vector2(R_GRAND - R_MOYEN, -R_GRAND - R_MOYEN - 26),
		"pause": Vector2(z.get_center().x, z.position.y + 12 + R_PETIT),   # en haut au milieu : les coins sont au HUD
	}


## Zone sûre de l'écran ramenée en pixels de la vue (tout l'écran hors appareil mobile).
func zone_sure() -> Rect2:
	var vue := get_viewport().get_visible_rect()
	if not OS.has_feature("mobile"):
		return vue
	var fen := Vector2(DisplayServer.window_get_size())
	if fen.x < 1 or fen.y < 1:
		return vue
	var s := Rect2(DisplayServer.get_display_safe_area())
	var f := vue.size / fen
	return Rect2(s.position * f, s.size * f)


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	force = "--touch" in OS.get_cmdline_user_args()
	for a in BOUTONS:
		var r: float = BOUTONS[a][0]
		var b := TouchScreenButton.new()
		b.name = a
		b.action = a
		b.passby_press = a.begins_with("move_")   # le pouce glisse d'une flèche à l'autre
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS if force else TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		b.texture_normal = _disque(r, 0.42)
		b.texture_pressed = _disque(r, 0.72)
		var forme := CircleShape2D.new()
		forme.radius = r * 1.12   # un peu plus large que le dessin : pas de tapotement perdu au bord
		b.shape = forme
		b.shape_centered = true
		var icone := _Icone.new()
		icone.symbole = BOUTONS[a][1]
		icone.r = r
		icone.position = Vector2(r, r)
		b.add_child(icone)
		add_child(b)
		boutons[a] = b
	get_viewport().size_changed.connect(placer)
	placer()
	ecran = ecran


## Récit (introduction, fin) : toucher l'écran fait avancer, comme le bouton d'action.
func _unhandled_input(ev: InputEvent) -> void:
	if (ecran == "intro" or ecran == "ending") and tape(ev):
		appui("interact")


## Un appui bref sur `action`, comme une vraie touche (relâchée à l'image suivante).
static func appui(action: String) -> void:
	var a := InputEventAction.new()
	a.action = action
	a.pressed = true
	Input.parse_input_event(a)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.call_deferred("parse_input_event", r)


func placer() -> void:
	var pos := disposition(get_viewport().get_visible_rect().size, zone_sure())
	for a in boutons:
		var r: float = BOUTONS[a][0]
		boutons[a].position = pos[a] - Vector2(r, r)


## Disque d'encre aquarelle, bord plus soutenu ; opacité `a` (plus forte quand le bouton est appuyé).
static func _disque(r: float, a: float) -> ImageTexture:
	# Ensō : un cercle tracé d'un seul coup de pinceau (plein en haut à gauche, sec et ouvert en bas à
	# droite) autour d'un lavis clair de papier de riz. Peint une fois, au démarrage.
	var n := int(ceil(r * 2))
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(r, r)
	var papier := Color("#F4F0E6")
	var encre := Color("#111111")
	for y in n:
		for x in n:
			var v := Vector2(x + 0.5, y + 0.5) - c
			var t := v.length() / r
			var ang := fposmod(v.angle() + 2.4, TAU) / TAU   # 0 : début du pinceau, 1 : sa fin
			var epais := lerpf(0.16, 0.05, ang)
			var pinceau := 1.0 if t > 1.0 - epais - 0.04 and t < 0.96 and ang < 0.93 else 0.0
			var alpha := clampf((1.0 - t) * r, 0.0, 1.0)   # bord lissé sur un pixel
			var col := papier.lerp(encre, 0.82 * pinceau)
			col.a = alpha * (a + (0.55 - 0.25 * ang) * pinceau)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Symbole d'un bouton, dessiné à l'encre (aucune police nécessaire).
class _Icone extends Node2D:
	var symbole := ""
	var r := 40.0

	func _draw() -> void:
		var k := r * 0.36
		var encre := Color("#111111")
		match symbole:
			"gauche", "droite", "haut", "bas":
				var dir := {"gauche": Vector2.LEFT, "droite": Vector2.RIGHT, "haut": Vector2.UP, "bas": Vector2.DOWN}[symbole] as Vector2
				var n := dir.orthogonal()
				draw_colored_polygon(PackedVector2Array([dir * k, -dir * k * 0.6 + n * k, -dir * k * 0.6 - n * k]), encre)
			"saut":
				draw_colored_polygon(PackedVector2Array([Vector2(0, -k * 1.1), Vector2(k, 0), Vector2(-k, 0)]), encre)
				draw_rect(Rect2(-k * 0.35, 0, k * 0.7, k * 0.9), encre)
			"elan":
				for i in 2:
					var o := Vector2(-k * 0.55 + i * k * 0.75, 0)
					draw_colored_polygon(PackedVector2Array([o + Vector2(k * 0.55, 0), o + Vector2(-k * 0.35, -k * 0.75), o + Vector2(-k * 0.35, k * 0.75)]), encre)
			"action":
				draw_arc(Vector2.ZERO, k * 0.85, 0, TAU, 28, encre, k * 0.28, true)
				draw_circle(Vector2.ZERO, k * 0.25, encre)
			"pause":
				draw_rect(Rect2(-k * 0.7, -k * 0.8, k * 0.45, k * 1.6), encre)
				draw_rect(Rect2(k * 0.25, -k * 0.8, k * 0.45, k * 1.6), encre)
