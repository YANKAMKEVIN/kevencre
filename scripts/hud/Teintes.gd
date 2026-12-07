extends RefCounted
## Couleurs de l'interface (titre, HUD, fins) et calcul du contraste (WCAG), en logique pure.
## Palette « encre de Chine » : papier de riz, encre, sceau rouge, lavis. Une seule couleur d'action
## (le rouge du sceau) ; texte à l'encre sur papier de riz.

const ENCRE := Color("#111111")
const PAPIER := Color("#F4F0E6")
const PANNEAU := Color("#F4F0E6")
## Lavis (encre diluée) : décor seulement, jamais pour un texte (3,1:1 sur le papier).
const LAVIS := Color("#8C8C86")
## Bande de papier collée des choix secondaires, un ton sous le papier de riz.
const BANDE := Color("#E6E1D5")
## Le seul bouton d'action d'un écran : le sceau rouge, texte papier de riz.
const ACTION := Color("#C3272B")
const ACTION_BORD := Color("#5E1013")
const TEXTE_ACTION := Color("#F4F0E6")
## Choix courant et titres en rouge : le rouge du sceau un peu plus chargé (lisible sur papier translucide).
const CHOIX := Color("#A11E22")
## Trait d'encre chargé ou vide (HUD) : la forme change aussi (pointe pleine ou creuse).
const TRAIT_PRET := Color("#C3272B")
const TRAIT_VIDE := Color("#8C8C86")
const CONTRASTE_MIN := 4.5


static func _lineaire(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


## Luminance relative (0 = noir, 1 = blanc).
static func luminance(c: Color) -> float:
	return 0.2126 * _lineaire(c.r) + 0.7152 * _lineaire(c.g) + 0.0722 * _lineaire(c.b)


## Rapport de contraste WCAG entre deux couleurs opaques (de 1 à 21).
static func contraste(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Couleur `dessus` (avec son alpha) posée sur un fond opaque.
static func composer(dessus: Color, fond: Color) -> Color:
	var a := dessus.a
	return Color(dessus.r * a + fond.r * (1.0 - a), dessus.g * a + fond.g * (1.0 - a), dessus.b * a + fond.b * (1.0 - a), 1.0)


## Le panneau crème translucide dans le pire des cas (posé sur du noir).
static func panneau_pire() -> Color:
	return composer(PANNEAU, Color.BLACK)


## `c` assombrie juste assez pour se lire sur `fond` (contraste d'au moins 4,5:1).
static func lisible(c: Color, fond: Color) -> Color:
	var out := Color(c, 1.0)
	for i in 20:
		if contraste(out, fond) >= CONTRASTE_MIN:
			break
		out = out.darkened(0.08)
	return out
