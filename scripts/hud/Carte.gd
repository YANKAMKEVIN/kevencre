extends PanelContainer
## Carte de victoire ou d'échec du HUD : les lignes arrivent en file (Praise.delai), chacune avec un
## petit rebond (0,35 s). Elle ne capte pas le doigt et ne bloque rien.

const Praise := preload("res://scripts/hud/Praise.gd")
const Teintes := preload("res://scripts/hud/Teintes.gd")

var boite: VBoxContainer
var _tw: Tween
var mouvement_reduit := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Teintes.PANNEAU
	sb.border_color = Color(Teintes.ENCRE, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	add_theme_stylebox_override("panel", sb)
	boite = VBoxContainer.new()
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.add_theme_constant_override("separation", 6)
	add_child(boite)
	visible = false


## lignes : [texte, taille, police (ou null), couleur].
func montrer(lignes: Array) -> void:
	for c in boite.get_children():
		c.queue_free()
	if _tw:
		_tw.kill()
	visible = true
	modulate.a = 1.0
	_tw = create_tween().set_parallel()
	for i in lignes.size():
		var d: Array = lignes[i]
		var l := Label.new()
		l.text = d[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		l.add_theme_font_size_override("font_size", d[1])
		if d[2]:
			l.add_theme_font_override("font", d[2])
		l.add_theme_color_override("font_color", Teintes.lisible(d[3], Teintes.panneau_pire()))
		l.modulate.a = 0.0
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boite.add_child(l)
		var at := Praise.delai(i, mouvement_reduit)
		_tw.tween_property(l, "modulate:a", 1.0, 0.2).set_delay(at)
		l.pivot_offset = Vector2(310, 20)
		l.scale = Vector2(0.85, 0.85)
		_tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cacher(duree := 0.3) -> void:
	if not visible:
		return
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, duree)
	_tw.tween_callback(func() -> void: visible = false)
