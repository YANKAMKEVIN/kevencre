extends RefCounted
## Couleurs de l'interface (titre, HUD, fins) et calcul du contraste (WCAG), en logique pure.
## Une seule couleur d'action (le vermillon des boutons principaux) ; texte à l'encre sur papier crème.

const ENCRE := Color(0.16, 0.15, 0.27)
const PAPIER := Color(0.97, 0.94, 0.87)
const PANNEAU := Color(0.97, 0.94, 0.87, 0.92)
## Le seul bouton d'action d'un écran : fond vermillon, texte crème en gras, contour sombre.
const ACTION := Color(0.68, 0.19, 0.17)
const ACTION_BORD := Color(0.33, 0.08, 0.07)
const TEXTE_ACTION := Color(1.0, 0.98, 0.94)
## Choix courant d'une liste (avec un repère de forme en plus : « › », soulignement, bord épais).
const CHOIX := Color(0.66, 0.18, 0.16)
## Trait d'encre chargé ou vide (HUD) : la forme change aussi (pointe pleine ou creuse).
const TRAIT_PRET := Color(0.86, 0.25, 0.22)
const TRAIT_VIDE := Color(0.6, 0.58, 0.62)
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
