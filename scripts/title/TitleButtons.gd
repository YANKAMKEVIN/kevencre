extends RefCounted
## Boutons de l'écran titre : un seul bouton d'action (vermillon, texte crème en gras), les autres discrets
## (papier crème, texte à l'encre). Le choix courant se voit à son bord épais et au soulignement d'encre,
## pas seulement à sa couleur.

const Teintes := preload("res://scripts/hud/Teintes.gd")
## Taille d'une cible au doigt : le plus petit téléphone couché fait 320 points de haut pour 720 px de
## vue, donc 44 points = 99 px. Le bouton principal fait au moins 240 × 52 points (540 × 117 px).
const CIBLE := 100.0
const PRINCIPAL := Vector2(540, 118)
const POINTS_PAR_PX := 320.0 / 720.0


static func _style(action: bool, choisi: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Teintes.ACTION if action else Color(Teintes.PAPIER, 0.72)
	sb.border_color = Teintes.ENCRE if choisi else (Teintes.ACTION_BORD if action else Color(Teintes.ENCRE, 0.4))
	sb.set_border_width_all(6 if choisi else (3 if action else 2))
	sb.set_corner_radius_all(22 if action else 16)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 6 if action else 0
	return sb


## Un bouton : un panneau (la cible) qui contient son libellé ; `sous_titre` ajoute une 2e ligne.
static func creer(texte: String, action: bool, police: Font, sous_titre := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size = PRINCIPAL if action else Vector2(CIBLE * 1.4, CIBLE)
	p.add_theme_stylebox_override("panel", _style(action, false))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var l := Label.new()
	l.text = texte
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if action:
		l.add_theme_font_override("font", police)
		l.add_theme_font_size_override("font_size", 46)
		l.add_theme_color_override("font_color", Teintes.TEXTE_ACTION)
		l.add_theme_color_override("font_outline_color", Teintes.ACTION_BORD)
		l.add_theme_constant_override("outline_size", 8)
	else:
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Teintes.ENCRE)
	v.add_child(l)
	if sous_titre != "":
		var s := Label.new()
		s.text = sous_titre
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_font_size_override("font_size", 21)
		s.add_theme_color_override("font_color", Teintes.TEXTE_ACTION)
		s.add_theme_color_override("font_outline_color", Teintes.ACTION_BORD)
		s.add_theme_constant_override("outline_size", 5)
		v.add_child(s)
	p.set_meta("label", l)
	p.set_meta("action", action)
	return p


## Marque le bouton choisi (bord épais) ; les autres reprennent leur bord fin.
static func marquer(p: PanelContainer, choisi: bool) -> void:
	p.add_theme_stylebox_override("panel", _style(p.get_meta("action", false), choisi))
