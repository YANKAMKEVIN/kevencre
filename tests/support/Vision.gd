extends RefCounted
## Vérification des couleurs : contraste (scripts/hud/Teintes.gd), simulation du daltonisme
## (matrices de Machado, Oliveira et Fernandes, 2009, sévérité totale) et écart ΔE (CIE76).
## Repris de tests/support/vision.ts de kevnoir.

const Teintes := preload("res://scripts/hud/Teintes.gd")
const TYPES := ["protanopie", "deutéranopie", "tritanopie"]
const CVD := {
	"protanopie": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
	"deutéranopie": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.01182, 0.04294, 0.968881]],
	"tritanopie": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.3039]],
}


static func _srgb(v: float) -> float:
	var c := clampf(v, 0.0, 1.0)
	return c * 12.92 if c <= 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055


## La couleur telle que la perçoit une personne daltonienne (`type` : une clé de CVD).
static func simuler(c: Color, type: String) -> Color:
	var lin := [Teintes._lineaire(c.r), Teintes._lineaire(c.g), Teintes._lineaire(c.b)]
	var m: Array = CVD[type]
	var o := []
	for row in m:
		o.append(_srgb(row[0] * lin[0] + row[1] * lin[1] + row[2] * lin[2]))
	return Color(o[0], o[1], o[2])


static func _lab(c: Color) -> Vector3:
	var r := Teintes._lineaire(c.r)
	var g := Teintes._lineaire(c.g)
	var b := Teintes._lineaire(c.b)
	var xyz := [(0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, 0.2126 * r + 0.7152 * g + 0.0722 * b, (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883]
	var f := []
	for t in xyz:
		f.append(pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0)
	return Vector3(116.0 * f[1] - 16.0, 500.0 * (f[0] - f[1]), 200.0 * (f[1] - f[2]))


## Écart perçu (ΔE CIE76) : en dessous de 10, deux couleurs se confondent facilement.
static func delta_e(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


## Plus petit écart entre a et b, en vision normale et pour les trois daltonismes.
static func delta_e_min(a: Color, b: Color) -> float:
	var m := delta_e(a, b)
	for t in TYPES:
		m = minf(m, delta_e(simuler(a, t), simuler(b, t)))
	return m


## Contraste d'un texte (couleur avec alpha) posé sur un fond lui-même translucide, dans le pire des cas :
## le fond est composé sur du noir puis sur du blanc (ce qu'il y a derrière : peinture, ciel, falaise).
static func contraste_pire(texte: Color, fond: Color) -> float:
	var m := INF
	for base in [Color.BLACK, Color.WHITE]:
		var f := Teintes.composer(fond, base)
		m = minf(m, Teintes.contraste(Teintes.composer(texte, f), f))
	return m
