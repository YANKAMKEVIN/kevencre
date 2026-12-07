extends Control
## Marque du choix courant : un lavis de pinceau sous le libellé. Mouvement signature au repos :
## l'encre s'imbibe (le lavis s'étire et se resserre lentement, échelle seulement, aucun redessin).

const DEBORD := Vector2(26, 6)
const HAUTEUR := 62.0
var _sb: StyleBox
var _tw: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_sb = load("res://scripts/encre/Encre.gd").lavis()
	resized.connect(func() -> void: pivot_offset = size / 2)


func _draw() -> void:
	var h := minf(size.y, HAUTEUR)   # un coup de pinceau, pas un aplat : hauteur bornée, centré
	draw_style_box(_sb, Rect2(-DEBORD.x, (size.y - h) / 2 - DEBORD.y, size.x + DEBORD.x * 2, h + DEBORD.y * 2))


## Allume ou éteint la marque ; allumée, elle respire (sauf mouvement réduit).
func allumer(on: bool) -> void:
	if on == visible:
		return
	visible = on
	if _tw:
		_tw.kill()
		_tw = null
	scale = Vector2.ONE
	if on and is_inside_tree() and load("res://scripts/encre/Encre.gd").mouvement:
		scale = Vector2(0.94, 1.0)
		_tw = create_tween().set_loops()
		_tw.tween_property(self, "scale:x", 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_property(self, "scale:x", 0.94, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
