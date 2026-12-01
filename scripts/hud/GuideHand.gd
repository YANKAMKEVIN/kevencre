extends CanvasLayer
## Main fantôme du premier geste (voir Guide.gd) : au-dessus des commandes au doigt, elle mime un appui
## sur la flèche « droite » ; la flèche reste éclairée, le reste de l'écran est assombri.
## Rien ne capte le doigt : la main et le voile laissent passer les touchers jusqu'aux boutons.

const Guide := preload("res://scripts/hud/Guide.gd")
const Teintes := preload("res://scripts/hud/Teintes.gd")
const SHADER := "shader_type canvas_item;
uniform vec2 centre;
uniform vec2 taille;
uniform float rayon;
uniform float force;
void fragment() {
	float d = distance(UV * taille, centre);
	COLOR = vec4(COLOR.rgb, force * smoothstep(rayon, rayon + 18.0, d));
}"

var level: Node
var voile: ColorRect
var main: Node2D
var t := 0.0
var depart := Vector2.ZERO
var montre := false   # la main a été affichée au moins une fois
var fini := false
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	voile = ColorRect.new()
	voile.color = Teintes.ENCRE
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	voile.material = _mat
	add_child(voile)
	main = _Main.new()
	main.rotation = PI   # index vers le bas : la main pointe la flèche depuis le dessus
	main.scale = Vector2(1.7, 1.7)
	add_child(main)
	if level and level.player:
		depart = level.player.global_position
	_afficher(false)


func _commandes() -> Node:
	return Game.main.get_node_or_null("TouchControls") if Game.main else null


func _etat() -> Dictionary:
	var tc := _commandes()
	var p: Node = level.player
	return {
		"vu": Game.guide_vu,
		"chapitre": level.num,
		"tactile": tc != null and tc.ecran == "level" and (tc.force or DisplayServer.is_touchscreen_available()),
		"libre": not get_tree().paused and not p.frozen and not p.dead and level.intro_done and not level.finished,
		"geste": Guide.geste_fait(depart, p.global_position, p.velocity),
	}


func _process(delta: float) -> void:
	if fini or level == null or level.player == null:
		return
	var etat := _etat()
	if etat["geste"]:
		_terminer()
		return
	var action := Guide.cible(etat)
	_afficher(action != "")
	if action == "":
		return
	montre = true
	t += delta
	var b: TouchScreenButton = _commandes().boutons[action]
	var r: float = TouchControls.BOUTONS[action][0]
	var c := b.position + Vector2(r, r)
	main.position = c + Vector2(0, -r * 0.55 - 22.0 * (1.0 - Guide.appui(t)))
	_mat.set_shader_parameter("centre", c)
	_mat.set_shader_parameter("taille", voile.size)
	_mat.set_shader_parameter("rayon", r * 1.15)
	_mat.set_shader_parameter("force", 0.5)


func _afficher(oui: bool) -> void:
	voile.visible = oui
	main.visible = oui


## Premier geste fait : la main s'efface et le drapeau est sauvegardé ; elle ne reviendra plus.
func _terminer() -> void:
	fini = true
	Game.marquer_guide()
	var tw := create_tween().set_parallel()
	tw.tween_property(voile, "modulate:a", 0.0, 0.3)
	tw.tween_property(main, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(queue_free)


## Dessin de la main (papier crème, contour d'encre), tableaux faits une seule fois.
class _Main extends Node2D:
	var pts := PackedVector2Array()
	var contour := PackedVector2Array()

	func _ready() -> void:
		for v in Guide.MAIN:
			pts.append(v)
			contour.append(v)
		contour.append(Guide.MAIN[0])

	func _draw() -> void:
		draw_colored_polygon(pts, Color(Teintes.PAPIER, 0.95))
		draw_polyline(contour, Teintes.ENCRE, 2.5, true)
