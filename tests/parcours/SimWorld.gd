extends RefCounted
## Le monde de MoveSim : la grille de cases d'un chapitre, ses ressorts, cristaux et ronces,
## et les traits d'encre posés par Sépia (murs et marches, chacun avec son heure d'expiration).
## Répond aux questions de collision ; l'état de Sépia et ses mouvements restent dans MoveSim.

const LevelGrid := preload("res://scripts/level/LevelGrid.gd")
const TS := 48.0
const HALF_W := 12.0

enum { EMPTY, SOLID, ONEWAY, CRUMBLE, THORNS }

var W := 0
var H := 0
var cells := PackedByteArray()
var springs: Array[Rect2] = []
var crystals: Array[Rect2] = []
var thorns: Array[Rect2] = []

# traits d'encre : murs (traits verticaux) et marches (autres traits), [Rect2, expiration]
var wall_strokes: Array = []
var step_strokes: Array = []


func _init(grid: Array) -> void:
	H = grid.size()
	W = grid[0].length()
	cells.resize(W * H)
	for y in H:
		var row: String = grid[y]
		for x in W:
			var c := row[x]
			var code := EMPTY
			match c:
				"#": code = SOLID
				"=": code = ONEWAY
				"c": code = CRUMBLE
				"^": code = THORNS
			cells[y * W + x] = code
			var foot := Vector2((x + 0.5) * TS, (y + 1) * TS)
			var mid := Vector2((x + 0.5) * TS, (y + 0.5) * TS)
			if c == "O":
				springs.append(Rect2(foot + Vector2(-26, -26), Vector2(52, 26)))
			elif c == "D":
				crystals.append(Rect2(mid - Vector2(22, 22), Vector2(44, 44)))
			elif c == "^" and (x == 0 or row[x - 1] != "^"):
				var x2 := x
				while x2 + 1 < W and row[x2 + 1] == "^":
					x2 += 1
				var ceiling := LevelGrid.cell(grid, x, y - 1) == "#" and LevelGrid.cell(grid, x, y + 1) != "#"
				thorns.append(Rect2(Vector2(x * TS + 4, y * TS + (0 if ceiling else 20)), Vector2((x2 - x + 1) * TS - 8, 28)))


## Nature de la case (x, y) : les côtés sont pleins, le haut et le bas sont vides.
func code(x: int, y: int) -> int:
	if x < 0 or x >= W:
		return SOLID
	if y < 0 or y >= H:
		return EMPTY
	return cells[y * W + x]


## Efface les traits d'encre (nouvel essai).
func clear_strokes() -> void:
	wall_strokes.clear()
	step_strokes.clear()


## Sol plein ou trait vertical encore là à l'instant now, dans le rectangle r ?
func solid_in(r: Rect2, now: float) -> bool:
	var x0 := floori(r.position.x / TS)
	var x1 := floori((r.end.x - 0.001) / TS)
	var y0 := floori(r.position.y / TS)
	var y1 := floori((r.end.y - 0.001) / TS)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if code(x, y) == SOLID:
				return true
	for s in wall_strokes:
		if s[1] > now and (s[0] as Rect2).intersects(r):
			return true
	return false


## Dessus de plateforme (case = / c, ou trait horizontal) franchi en descendant de y_from à y_to,
## sous les pieds entre x - 12 et x + 12. Renvoie [hauteur, est_un_trait] ou [] si rien.
func oneway_hit(x: float, y_from: float, y_to: float, now: float) -> Array:
	var best := INF
	var is_stroke := false
	var x0 := floori((x - HALF_W) / TS)
	var x1 := floori((x + HALF_W - 0.001) / TS)
	var ty0 := floori(y_from / TS)
	var ty1 := floori(y_to / TS)
	for ty in range(ty0, ty1 + 1):
		var top := ty * TS
		if top < y_from - 8.0 or top > y_to:
			continue
		for tx in range(x0, x1 + 1):
			var c := code(tx, ty)
			if (c == ONEWAY or c == CRUMBLE) and top < best:
				best = top
				is_stroke = false
	for s in step_strokes:
		if s[1] <= now:
			continue
		var r: Rect2 = s[0]
		var top := r.position.y
		if top >= y_from - 12.0 and top <= y_to and r.position.x < x + HALF_W and r.end.x > x - HALF_W and top < best:
			best = top
			is_stroke = true
	return [] if best == INF else [best, is_stroke]


## Pose le trait d'encre tracé par les points pts (pieds de Sépia pendant le Trait), jusqu'à until_t.
## Même géométrie que Stroke.finish() : un mur de 12 px pour un trait vertical,
## sinon des marches de 16 × 10 px tous les 9 px le long du trajet (traversables par-dessous).
func add_stroke(pts_in: PackedVector2Array, vertical: bool, facing: int, until_t: float) -> void:
	if pts_in.size() < 2:
		return
	if vertical:
		var a := pts_in[0] + Vector2(-facing * 19, -20)
		var b := pts_in[pts_in.size() - 1] + Vector2(-facing * 19, -20)
		var top := minf(a.y, b.y) - 14
		var bot := maxf(a.y, b.y) + 14
		wall_strokes.append([Rect2(a.x - 6, top, 12, bot - top), until_t])
		return
	var pts := PackedVector2Array()
	for p in pts_in:
		pts.append(p + Vector2(0, -2))
	var total := 0.0
	for i in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	var dist := 0.0
	var i := 0
	var acc := 0.0
	while dist <= total and i < pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if acc + seg < dist:
			acc += seg
			i += 1
			continue
		var p := pts[i].lerp(pts[i + 1], (dist - acc) / maxf(seg, 0.001))
		step_strokes.append([Rect2(p.x - 8, p.y, 16, 10), until_t])
		dist += 9.0
