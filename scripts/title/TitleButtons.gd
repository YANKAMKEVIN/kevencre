extends RefCounted
## Boutons des écrans (titre, conte, fin) : un seul bouton d'action, le sceau rouge (texte papier de riz),
## les autres sont des bandes de papier collées, écrites à l'encre. Le choix courant se voit à sa forme,
## pas seulement à sa couleur : un lavis de pinceau passe sous le sceau (posé par l'écran) ou sous la bande.

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Encre := preload("res://scripts/encre/Encre.gd")
## Taille d'une cible au doigt : le plus petit téléphone couché fait 320 points de haut pour 720 px de
## vue, donc 44 points = 99 px. Le bouton principal fait au moins 240 × 52 points (540 × 117 px).
const CIBLE := 100.0
const PRINCIPAL := Vector2(540, 118)
const POINTS_PAR_PX := 320.0 / 720.0


static func _style(action: bool) -> StyleBox:
	return Encre.sceau() if action else Encre.bande()


## Un bouton : un panneau (la cible) qui contient son libellé ; `sous_titre` ajoute une 2e ligne.
## `police` : laissée vide, le lettrage Yuji Syuku de l'habillage.
static func creer(texte: String, action: bool, police: Font = null, sous_titre := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size = PRINCIPAL if action else Vector2(CIBLE * 1.4, CIBLE)
	p.add_theme_stylebox_override("panel", _style(action))
	if not action:
		p.set_meta("marque", Encre.marque(p))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var l := Encre.libelle(texte, 50 if action else 25, Teintes.TEXTE_ACTION if action else Teintes.ENCRE, action)
	if police:
		l.add_theme_font_override("font", police)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(l)
	if sous_titre != "":
		var s := Encre.libelle(sous_titre, 20, Teintes.TEXTE_ACTION)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	p.set_meta("label", l)
	p.set_meta("action", action)
	return p


## Marque la bande choisie d'un lavis ; les autres l'effacent. (Le lavis du sceau est posé par l'écran.)
static func marquer(p: PanelContainer, choisi: bool) -> void:
	if p.has_meta("marque"):
		p.get_meta("marque").allumer(choisi)
