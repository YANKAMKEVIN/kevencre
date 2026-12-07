extends RefCounted
## Matière « encre de Chine » : papier de riz à bord frangé, rouleau suspendu (kakejiku), sceau rouge,
## lavis de pinceau. Textures peintes une seule fois en code (hasard semé, aucune image générée),
## gardées en cache et découpées en neuf (StyleBoxTexture) : rien n'est refait pendant la partie.

const Teintes := preload("res://scripts/hud/Teintes.gd")

static var _cache := {}


static func texture(nom: String) -> ImageTexture:
	if not _cache.has(nom):
		var img: Image
		match nom:
			"papier": img = _papier(192, 160, 0.0, 11)
			"consigne": img = _papier(192, 128, 1.0, 23)
			"rouleau": img = _rouleau(192, 256)
			"sceau": img = _sceau(192, 112)
			"lavis": img = _lavis(256, 64)
			"bande": img = _bande(160, 96)
		_cache[nom] = ImageTexture.create_from_image(img)
	return _cache[nom]


static func _bruit(graine: int, frequence: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = graine
	n.frequency = frequence
	return n


## Distance au bord le plus proche, et bord frangé : le papier de riz se déchire, il ne se coupe pas.
static func _frange(x: int, y: int, w: int, h: int, n: FastNoiseLite, largeur: float) -> float:
	var d := minf(minf(x, w - 1 - x), minf(y, h - 1 - y))
	var le_long := float(x + y * 3) if minf(x, w - 1 - x) > minf(y, h - 1 - y) else float(y + x * 3)
	var seuil := largeur * (0.55 + 0.45 * n.get_noise_1d(le_long * 3.0))
	return clampf((d - seuil) / 1.6, 0.0, 1.0)


## Fibres du papier : traits courts plus clairs ou plus sombres, posés au hasard (semé).
static func _fibres(img: Image, rng: RandomNumberGenerator, nombre: int, marge: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for i in nombre:
		var p := Vector2(rng.randf_range(marge, w - marge), rng.randf_range(marge, h - marge))
		var a := rng.randf() * TAU
		var l := rng.randf_range(4.0, 14.0)
		var ton := -0.05 if rng.randf() < 0.6 else 0.04
		for k in int(l):
			var q := p + Vector2(cos(a + k * 0.08), sin(a + k * 0.08)) * k
			var x := int(q.x)
			var y := int(q.y)
			if x > marge and y > marge and x < w - marge and y < h - marge:
				var c := img.get_pixel(x, y)
				if c.a > 0.99:
					img.set_pixel(x, y, Color(c.r + ton, c.g + ton, c.b + ton * 1.2, c.a))


## Feuille de papier de riz. `filet` : un trait de pinceau à l'encre le long du bord gauche (consignes).
static func _papier(w: int, h: int, filet: float, graine: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bord := _bruit(graine, 0.07)
	var grain := _bruit(graine + 1, 0.35)
	var p := Teintes.PAPIER
	for y in h:
		for x in w:
			var a := _frange(x, y, w, h, bord, 7.0)
			var g := grain.get_noise_2d(x, y) * 0.012
			var c := Color(p.r + g, p.g + g, p.b + g * 1.4, a)
			if a < 1.0 and a > 0.0:   # bord effiloché un peu plus sombre (les fibres se tassent)
				c = Color(c.r - 0.05, c.g - 0.05, c.b - 0.05, a)
			if filet > 0.0 and x >= 12 and x <= 22:
				var sec := absf(grain.get_noise_2d(x * 0.2, y * 3.0))   # pinceau sec : stries
				var couvre := clampf(1.0 - absf(x - 17.0) / 5.5, 0.0, 1.0) * (1.0 - sec * 0.8)
				c = c.lerp(Color(Teintes.ENCRE, a), couvre)
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	_fibres(img, rng, int(w * h / 260.0), 9)
	return img


## Rouleau suspendu : baguettes d'encre en haut et en bas, soie grise autour, papier au centre.
static func _rouleau(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var grain := _bruit(5, 0.3)
	var soie := Teintes.PAPIER.lerp(Teintes.LAVIS, 0.55)
	for y in h:
		for x in w:
			var g := grain.get_noise_2d(x, y) * 0.015
			var c: Color
			if y < 14 or y >= h - 14:   # baguette : bois laqué à l'encre, reflet sur le dessus
				var dy := (y if y < 14 else y - (h - 14)) / 13.0
				c = Teintes.ENCRE.lerp(Color(0.32, 0.31, 0.3), clampf(0.6 - absf(dy - 0.3) * 2.0, 0.0, 0.6))
				var bout := minf(x, w - 1 - x)
				c.a = clampf(bout - 1.0, 0.0, 1.0)
			elif x < 4 or x >= w - 4:
				c = Color(0, 0, 0, 0)
			elif x < 20 or x >= w - 20 or y < 40 or y >= h - 40:
				c = Color(soie.r + g, soie.g + g, soie.b + g, 1.0)   # soie du montage
				if (x + y * 2) % 7 == 0:
					c = c.darkened(0.04)
			else:
				var p := Teintes.PAPIER
				c = Color(p.r + g * 0.7, p.g + g * 0.7, p.b + g, 1.0)
			if (x == 20 or x == w - 21) and y >= 40 and y < h - 40 or (y == 40 or y == h - 41) and x >= 20 and x < w - 20:
				c = c.darkened(0.25)   # filet d'encre entre soie et papier
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_fibres(img, rng, 60, 41)
	return img


## Sceau rouge : encre vermillon pressée (bord irrégulier, manques), filet crème à l'intérieur.
static func _sceau(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bord := _bruit(31, 0.09)
	var manque := _bruit(37, 0.12)
	var m := 6   # marge transparente : le bord frangé respire
	for y in h:
		for x in w:
			var c := Color(0, 0, 0, 0)
			var xi := x - m
			var yi := y - m
			var wi := w - 2 * m
			var hi := h - 2 * m
			if xi >= 0 and yi >= 0 and xi < wi and yi < hi:
				var a := _frange(xi, yi, wi, hi, bord, 3.0)
				c = Color(Teintes.ACTION, a)
				var d := minf(minf(xi, wi - 1 - xi), minf(yi, hi - 1 - yi))
				if d >= 8 and d < 11:   # filet du cachet
					c = Color(Teintes.PAPIER.lerp(Teintes.ACTION, 0.15), a)
				var trou := manque.get_noise_2d(x, y)
				if trou > 0.42:   # encre qui n'a pas pris
					c = c.lerp(Color(Teintes.PAPIER, a), clampf((trou - 0.42) * 2.0, 0.0, 0.22))
			img.set_pixel(x, y, c)
	return img


## Lavis : un coup de pinceau d'encre diluée, tête ronde à gauche, pinceau sec à droite.
static func _lavis(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stries := _bruit(41, 0.04)
	var bord := _bruit(43, 0.05)
	for y in h:
		for x in w:
			var f := x / float(w - 1)
			var demi := (h * 0.5 - 3.0) * (0.75 + 0.25 * sin(f * PI)) + bord.get_noise_1d(x) * 3.0
			var dy := absf(y - h * 0.5)
			var a := clampf((demi - dy) / 3.0, 0.0, 1.0)
			a *= clampf(f * 12.0, 0.0, 1.0)   # tête arrondie
			if f > 0.6:   # pinceau sec : l'encre se sépare en stries
				var s := stries.get_noise_2d(x * 0.15, y * 2.2)
				a *= clampf(1.0 - (f - 0.6) * 2.4 * (0.5 + s), 0.0, 1.0)
			a *= 0.85 + 0.15 * stries.get_noise_2d(x, y)
			img.set_pixel(x, y, Color(Teintes.LAVIS, a * 0.45))
	return img


## Bande de papier collée (titre d'un choix secondaire) : papier un peu plus gris, filet de lavis.
static func _bande(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bord := _bruit(53, 0.08)
	var grain := _bruit(59, 0.35)
	var p := Teintes.BANDE
	for y in h:
		for x in w:
			var a := _frange(x, y, w, h, bord, 4.0)
			var g := grain.get_noise_2d(x, y) * 0.012
			var c := Color(p.r + g, p.g + g, p.b + g, a)
			if y == 9 or y == h - 10:
				c = c.lerp(Color(Teintes.LAVIS, a), 0.55)
			img.set_pixel(x, y, c)
	return img
