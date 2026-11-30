extends "res://tests/TestCase.gd"
## Dessin des objets d'un vrai chapitre : seuls ceux qui sont près de l'écran refont leur dessin à chaque
## image (Entity.redraw_if_seen). Avant, les ~100 gouttes, chevalets et ennemis d'un chapitre se
## redessinaient tous à chaque image, même à l'autre bout de la carte.

const LevelGrid := preload("res://scripts/level/LevelGrid.gd")
const ANIMATED := ["Drop.gd", "Checkpoint.gd", "Crystal.gd", "Flower.gd", "Goal.gd", "Pigment.gd", "Shrine.gd",
	"Tache.gd", "Crachin.gd", "Corbac.gd"]

var _draws := {}


func _real_level(n: int) -> Node2D:
	var l: Node2D = LevelScript.new()
	l.num = n
	l.replay = true
	add_child(l)
	l.player.auto_input = {"x": 0.0, "y": 0.0, "jump": false, "dash": false}
	l.player.hp = 99
	await phys(3)
	return l


func _watch(l: Node2D) -> Array:
	var out: Array = []
	_draws.clear()
	for e in l.world.get_children():
		var sc: Script = e.get_script()
		if sc and ANIMATED.has(sc.resource_path.get_file()):
			out.append(e)
			_draws[e] = 0
			e.draw.connect(func() -> void: _draws[e] += 1)
	return out


func test_seuls_les_objets_pres_de_l_ecran_se_redessinent() -> void:
	for n in [1, 2, 3]:
		var l := await _real_level(n)
		var ents := _watch(l)
		await phys(20)
		var seen := 0
		var near_ok := true
		var far_ok := true
		for e in ents:
			if not is_instance_valid(e):
				continue
			var inside: bool = l.view.has_point(e.global_position)
			if inside:
				seen += 1
				near_ok = near_ok and _draws[e] > 0
			elif e.global_position.distance_to(l.cam.get_screen_center_position()) > 2000.0:
				far_ok = far_ok and _draws[e] == 0
		check(seen > 0 and seen < ents.size() / 2, "chapitre %d : %d objets animés sur %d près de l'écran" % [n, seen, ents.size()])
		check(near_ok, "chapitre %d : les objets près de l'écran sont redessinés" % n)
		check(far_ok, "chapitre %d : les objets loin de l'écran ne refont pas leur dessin" % n)
		l.queue_free()
		await phys(2)


func test_un_objet_se_redessine_quand_la_camera_arrive() -> void:
	var l := await _real_level(2)
	var drops := _watch(l).filter(func(e: Node) -> bool: return e.get_script().resource_path.ends_with("Drop.gd"))
	var far: Node2D = null
	for d in drops:
		if d.global_position.distance_to(l.player.global_position) > 3000.0:
			far = d
			break
	check(far != null, "une goutte loin du départ")
	if far == null:
		l.queue_free()
		return
	await phys(10)
	eq(_draws[far], 0, "loin de la caméra : pas redessinée")
	var ground: Vector2 = l.ground_below(far.global_position + Vector2(0, -60))
	l.player.global_position = Vector2(far.global_position.x + 3 * TS, ground.y)
	l.cam.global_position = l.player.global_position
	l.cam.reset_smoothing()
	await phys(10)
	check(l.view.has_point(far.global_position), "la caméra a rejoint la goutte")
	check(_draws[far] > 0, "elle est redessinée dès qu'elle approche de l'écran")
	check(l.view.has_point(l.player.global_position), "Sépia est toujours dans la zone dessinée")
	l.queue_free()
	await phys(2)


func test_dessin_des_objets_sans_allocation() -> void:
	var l := await _real_level(2)
	var ents := _watch(l)
	await phys(6)
	var drawn: Array = ents.filter(func(e: Node) -> bool: return is_instance_valid(e) and _draws[e] > 0)
	var before := {}
	for e in drawn:
		before[e] = e._bufs.duplicate()
	await phys(20)
	var same := true
	for e in drawn:
		if not is_instance_valid(e):
			continue
		same = same and e._bufs.keys() == before[e].keys()
	check(not drawn.is_empty(), "des objets sont dessinés (%d)" % drawn.size())
	check(same, "les tableaux de points sont créés une fois puis réutilisés à chaque image")
	var drop: Node = null
	for e in drawn:
		if is_instance_valid(e) and e.get_script().resource_path.ends_with("Drop.gd"):
			drop = e
	if drop:
		check(drop._bufs.has(8) and drop._bufs.has(9) and drop._bufs[9][8] == drop._bufs[9][0], "goutte : contour fermé dans un tableau réutilisé")
	l.queue_free()
	await phys(2)
