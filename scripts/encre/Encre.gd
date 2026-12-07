extends RefCounted
## Habillage « encre de Chine » : lettrage Yuji Syuku, et les boîtes de l'interface tirées de la matière
## (papier de riz, rouleau suspendu, sceau rouge, bande de papier). Chaque boîte porte en méta « fond »
## la couleur sur laquelle son texte se lit (tests de contraste).

const Teintes := preload("res://scripts/hud/Teintes.gd")
const Matiere := preload("res://scripts/encre/Matiere.gd")
const Marque := preload("res://scripts/encre/Marque.gd")

## Mouvement au repos (le lavis du choix courant s'imbibe) : coupé pour qui préfère moins de mouvement.
static var mouvement := true
static var _polices := {}
## Approche resserrée, en fraction de la taille du texte.
const APPROCHE := 0.1


## Yuji Syuku, pinceau et gravure : titres, boutons, textes de l'interface. Ses lettres latines sont
## très espacées : l'approche est resserrée selon la taille (une variante par taille, gardée en cache).
static func police(taille := 22, grasse := false) -> Font:
	var cle := "%d%s" % [taille, "g" if grasse else ""]
	if not _polices.has(cle):
		var f := FontVariation.new()
		f.base_font = load("res://fonts/YujiSyuku.ttf")
		f.spacing_glyph = -int(round(taille * APPROCHE))
		f.spacing_space = int(round(taille * APPROCHE))   # l'espace entre les mots, lui, reste large
		f.variation_embolden = 0.45 if grasse else 0.0
		_polices[cle] = f
	return _polices[cle]


## Yuji Syuku un peu plus chargée d'encre (bouton d'action, titres).
static func police_grasse(taille := 24) -> Font:
	return police(taille, true)


static func _boite(nom: String, marges: Vector4, decoupe: Vector4, fond: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = Matiere.texture(nom)
	sb.texture_margin_left = decoupe.x
	sb.texture_margin_top = decoupe.y
	sb.texture_margin_right = decoupe.z
	sb.texture_margin_bottom = decoupe.w
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.content_margin_left = marges.x
	sb.content_margin_top = marges.y
	sb.content_margin_right = marges.z
	sb.content_margin_bottom = marges.w
	sb.set_meta("fond", fond)
	return sb


## Feuille de papier de riz à bord frangé (fenêtres, cartes, dialogues).
static func feuille(mx := 30.0, my := 18.0) -> StyleBoxTexture:
	return _boite("papier", Vector4(mx, my, mx, my), Vector4(24, 24, 24, 24), Teintes.PAPIER)


## Consigne : feuille marquée d'un trait de pinceau à gauche.
static func consigne() -> StyleBoxTexture:
	return _boite("consigne", Vector4(44, 14, 26, 14), Vector4(32, 24, 24, 24), Teintes.PAPIER)


## Rouleau suspendu (titre, pause) : baguettes en haut et en bas, soie grise, papier au centre.
static func rouleau(mx := 48.0, my := 54.0) -> StyleBoxTexture:
	var sb := _boite("rouleau", Vector4(mx, my, mx, my), Vector4(28, 48, 28, 48), Teintes.PAPIER)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH   # baguettes d'une pièce
	return sb


## Sceau rouge, le seul bouton d'action d'un écran.
static func sceau() -> StyleBoxTexture:
	return _boite("sceau", Vector4(34, 14, 34, 14), Vector4(36, 36, 36, 36), Teintes.ACTION)


## Bande de papier collée : les choix secondaires.
static func bande() -> StyleBoxTexture:
	return _boite("bande", Vector4(22, 8, 22, 8), Vector4(20, 20, 20, 20), Teintes.BANDE)


## Lavis du choix courant (dessiné un peu plus grand que le libellé).
static func lavis() -> StyleBoxTexture:
	var sb := _boite("lavis", Vector4.ZERO, Vector4(40, 0, 60, 0), Teintes.BANDE)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


## Pose une marque de choix (lavis) dans un conteneur, derrière son texte.
static func marque(parent: Control) -> Control:
	var m: Control = Marque.new()
	parent.add_child(m)
	parent.move_child(m, 0)
	return m


## Un libellé à l'encre, en Yuji Syuku.
static func libelle(texte: String, taille: int, couleur := Teintes.ENCRE, grasse := false) -> Label:
	var l := Label.new()
	l.text = texte
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", police(taille, grasse))
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l
