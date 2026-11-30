extends RefCounted
## Rejeu dans le vrai moteur : le chemin trouvé par l'analyse d'atteignabilité (suite de programmes
## d'entrées, case après case) est joué par la vraie Sépia, dans le vrai chapitre (collisions,
## papier qui se déchire, cristaux et fleurs compris), d'une traite, sans la téléporter.
##
## Entre deux programmes, Sépia marche jusqu'au milieu de la case de départ et s'arrête, comme le
## modèle qui part toujours immobile du milieu d'une case. Un programme réussit dès que Sépia se tient
## sur la case visée, à un quart de case près (ou touche l'objet visé, pour le dernier). Si elle n'arrive pas à se recaler sur
## la case de départ, elle y est reposée et c'est compté comme un « recalage ».
##
## Le modèle et le moteur concordent à quelques pixels près, ce qui suffit presque toujours ; mais certains
## programmes passent au ras d'un bord (ressaut sur un trait, fleur touchée de justesse). Si le moteur ne
## reproduit pas celui de l'analyse, l'essai est annulé et les autres programmes qui mènent au même endroit
## dans le modèle sont essayés dans le moteur (voir _edge). Le nombre de ces cas est affiché.
##
## Le papier qui se déchire reste actif pendant chaque programme (0,5 s après qu'on s'y pose), mais le
## temps passé à se recaler au milieu d'une case ne compte pas : le modèle part comme si Sépia venait de s'y poser.
##
## L'autel (dialogue) et le cadre de sortie (changement de chapitre) sont retirés. Les ennemis aussi au
## premier rejeu : le modèle les ignore, et on vérifie d'abord les mouvements. Un second rejeu les garde
## (with_enemies) : Sépia ne meurt pas (gouttes de vie remises à chaque étape), mais un coup la repousse et
## fait rater l'étape ; elle revient alors au point de départ de l'étape, attend un peu que l'ennemi passe
## et réessaie, comme un joueur patient. Ce rejeu dit si un ennemi bloque le chemin pour de bon.
## Les traits d'encre de l'étape précédente sont effacés avant chaque programme, comme dans le modèle.

const Driver := preload("res://tests/parcours/Driver.gd")
const Reachability := preload("res://tests/parcours/Reachability.gd")
const TS := 48.0
const ENEMIES := ["Tache.gd", "Corbac.gd", "Crachin.gd"]
const REMOVED := ["Shrine.gd", "Goal.gd"]
const PATIENCE := 8          # essais d'une même étape après un coup reçu
const WAIT_FRAMES := 60      # attente avant de réessayer (images de physique, 0,5 s)
const IDLE := {"x": 0.0, "y": 0.0, "jump": false, "dash": false}

var t: Node              # le lanceur (TestCase) : arbre, place()
var l: Node2D            # le chapitre
var r: Reachability
var edges := 0
var edges_ok := 0
var recalages := 0
var recalage_at: Array[String] = []
var failures: Array[String] = []
var dead_ends: Array[String] = []       # étapes qu'aucun programme du modèle ne reproduit : on a pris un détour
var alternatives := 0                   # étapes réussies avec une autre suite d'entrées que celle de l'analyse
var first_misses: Array[String] = []    # programmes de l'analyse que le moteur ne reproduit pas
var with_enemies := false
var hits := 0                           # coups reçus (rejeu avec les ennemis)
var waits := 0                          # étapes réessayées après un coup
var _hurt := false
const MAX_ALTERNATIVES := 60


func _init(runner: Node, level: Node2D, reach: Reachability, enemies := false) -> void:
	t = runner
	l = level
	r = reach
	with_enemies = enemies
	for n in l.world.get_children():
		var s: Script = n.get_script()
		if s == null:
			continue
		var f := s.resource_path.get_file()
		if REMOVED.has(f) or (ENEMIES.has(f) and not with_enemies):
			n.queue_free()
	l.player.hurt_signal.connect(_on_hurt)


func _on_hurt() -> void:
	hits += 1
	_hurt = true


## Joue la chaîne d'étapes [case, programme, pinceau] ; la dernière vise l'objet de la case obj.
## Renvoie la case de départ de l'étape que le moteur n'a pas pu reproduire (Sépia y est toujours),
## ou Vector2i(-1, -1) si l'objet est atteint. L'appelant peut alors chercher un autre chemin (detours).
func play(chain: Array, obj: Vector2i, obj_kind: String) -> Array:
	var goal_rect := Reachability.contact_rect(obj_kind, obj)
	# si Sépia se tient déjà sur une case du chemin (après l'autel, après un détour), on repart de là
	var first := 0
	var here := r.cell_at(l.player.global_position)
	for i in chain.size():
		if chain[i][0] == here:
			first = i
	for i in range(first, chain.size()):
		var from: Vector2i = chain[i][0]
		var prog: Dictionary = chain[i][1]
		var brush: bool = chain[i][2]
		var last := i == chain.size() - 1
		var to: Vector2i = obj if last else chain[i + 1][0]
		var rect := goal_rect if last else Rect2()
		edges += 1
		if not await _settle_patient(from):
			recalages += 1
			recalage_at.append("%s (Sépia en %s)" % [str(from), str(r.cell_at(l.player.global_position))])
			await t.place(l, from.x, from.y)
		if await _edge(from, prog, brush, to, rect):
			edges_ok += 1
		else:
			dead_ends.append("%s -> %s" % [str(from), str(to)])
			return [from, to]
	return [Vector2i(-1, -1), Vector2i(-1, -1)]


## Une étape : le programme trouvé par l'analyse, puis, s'il échoue dans le moteur, les autres programmes
## qui mènent au même endroit dans le modèle. Un essai raté est annulé (retour à l'état d'avant l'essai :
## position, papier, gouttes de recharge) ; seul l'essai réussi compte pour la suite du parcours.
func _edge(from: Vector2i, prog: Dictionary, brush: bool, to: Vector2i, rect: Rect2) -> bool:
	var snap := _snapshot()
	if await _run_patient(snap, prog, brush, to, rect):
		return true
	var p: CharacterBody2D = l.player
	first_misses.append("%s -> %s : Sépia finit en (%.1f, %.1f) avec %s" % [str(from), str(to),
		p.global_position.x / TS, p.global_position.y / TS, str(prog)])
	var tries := 0
	for alt in Reachability.programs(brush):
		if alt == prog or not r.reaches(from, alt, brush, to, rect):
			continue
		if tries >= MAX_ALTERNATIVES:
			break
		tries += 1
		await _restore(snap)
		if await _run_patient(snap, alt, brush, to, rect):
			alternatives += 1
			return true
	await _restore(snap)
	return false


func _snapshot() -> Dictionary:
	var paper: Array = []
	for c in t.get_tree().get_nodes_in_group("crumble"):
		paper.append([c, c.timer, c.gone, c.shape.disabled])
	var refills: Array = []
	for n in l.world.get_children():
		if "cd" in n:
			refills.append([n, n.cd])
	return {"pos": l.player.global_position, "paper": paper, "refills": refills}


func _restore(snap: Dictionary) -> void:
	await _recover()
	var p: CharacterBody2D = l.player
	p.global_position = snap["pos"]
	p.velocity = Vector2.ZERO
	p.dashing = 0.0
	p.auto_input = IDLE.duplicate()
	for e in snap["paper"]:
		e[0].timer = e[1]
		e[0].gone = e[2]
		e[0].shape.set_deferred("disabled", e[3])
	for e in snap["refills"]:
		e[0].cd = e[1]
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	_rest_paper()


## Joue le programme ; s'il échoue parce qu'un ennemi a frappé Sépia pendant l'essai, revient au départ de l'étape,
## attend WAIT_FRAMES images et réessaie (au plus PATIENCE fois).
func _run_patient(snap: Dictionary, prog: Dictionary, brush: bool, to: Vector2i, rect: Rect2) -> bool:
	for k in PATIENCE + 1:
		_hurt = false
		if await _run(prog, brush, to, rect):
			return true
		if not _hurt or k == PATIENCE:
			return false
		waits += 1
		await _restore(snap)
		for f in WAIT_FRAMES:
			_rest_paper()
			await t.get_tree().physics_frame
		await _restore(snap)
	return false


## Se recale au milieu de la case. Un coup reçu en chemin (qui peut faire tomber Sépia d'un rebord) ne
## compte pas pour un recalage : comme pour une étape, retour au point de départ, attente, nouvel essai.
func _settle_patient(cell: Vector2i) -> bool:
	l.player.hp = 99
	var snap := _snapshot()
	for k in PATIENCE + 1:
		_hurt = false
		if await _settle_on(cell) and not _hurt:
			return true
		if not _hurt:
			return false
		waits += 1
		await _restore(snap)
		for f in WAIT_FRAMES:
			_rest_paper()
			await t.get_tree().physics_frame
		await _restore(snap)
	return false


## Marche jusqu'au milieu de la case et s'arrête. Renvoie faux si Sépia n'y arrive pas.
func _settle_on(cell: Vector2i) -> bool:
	var p: CharacterBody2D = l.player
	var cx := (cell.x + 0.5) * TS
	for f in 240:
		var dx := cx - p.global_position.x
		if absf(dx) < 1.0 and absf(p.velocity.x) < 1.0 and p.is_on_floor():
			break
		p.auto_input = {"x": clampf(dx / 40.0, -1.0, 1.0) if absf(dx) >= 1.0 else 0.0, "y": 0.0, "jump": false, "dash": false}
		_rest_paper()
		await t.get_tree().physics_frame
	p.auto_input = IDLE.duplicate()
	_rest_paper()
	await t.get_tree().physics_frame
	_rest_paper()
	return p.is_on_floor() and not p.dead and r.cell_at(p.global_position) == cell and absf(cx - p.global_position.x) < 3.0


func _run(prog: Dictionary, brush: bool, to: Vector2i, goal_rect: Rect2) -> bool:
	var p: CharacterBody2D = l.player
	for s in l.strokes:
		if is_instance_valid(s):
			s.queue_free()
	l.strokes.clear()
	Game.has_brush = brush
	p.can_dash = brush
	p.facing = 1
	p.hp = 99
	var drv := Driver.new(prog)
	var ok := false
	for f in drv.max_frames:
		var on_stroke := _on_stroke(p)
		var inp := drv.inputs(f, p.is_on_floor(), on_stroke, p.wall_dir, p.wall_coyote, p.velocity.y, p.can_dash)
		p.auto_input = {"x": inp[0], "y": inp[1], "jump": inp[3], "dash": false}
		if inp[2]:
			p.auto_input["jump_p"] = true
		if inp[4]:
			p.auto_input["dash_p"] = true
		await t.get_tree().physics_frame
		if p.dead or l.hazard_lock:
			break
		if goal_rect.has_area():
			if Rect2(p.global_position - Vector2(12, 40), Vector2(24, 40)).intersects(goal_rect):
				ok = true
				break
		elif p.is_on_floor() and not _on_stroke(p) and _arrived(p.global_position, to):
			ok = true
			break
		if drv.finished(f, p.is_on_floor(), _on_stroke(p), p.velocity.x):
			break
	p.auto_input = IDLE.duplicate()
	return ok


## Sépia se tient sur la case visée, ou sur la même rangée à moins d'un quart de case de son bord
## (même tolérance que la confrontation modèle contre moteur ; le recalage suivant la ramène au milieu).
func _arrived(pos: Vector2, to: Vector2i) -> bool:
	var cell := r.cell_at(pos)
	if cell == to:
		return true
	return cell.y == to.y and absf(pos.x - (to.x + 0.5) * TS) <= TS * 0.75


## Papier en train de se déchirer sous Sépia : le compte à rebours repart de zéro.
func _rest_paper() -> void:
	for c in t.get_tree().get_nodes_in_group("crumble"):
		if c.gone <= 0.0 and c.timer >= 0.0:
			c.timer = -1.0


## Après un échec (chute, ronces) : attendre que le jeu ait fini de ramener Sépia.
func _recover() -> void:
	var p: CharacterBody2D = l.player
	for f in 240:
		if not l.hazard_lock and not p.frozen and not p.dead:
			break
		await t.get_tree().physics_frame
	if p.dead:
		p.respawn(p.last_safe)


static func _on_stroke(p: CharacterBody2D) -> bool:
	if not p.is_on_floor():
		return false
	var c := p.get_last_slide_collision()
	var col: Node = c.get_collider() as Node if c else null
	return col != null and col.is_in_group("stroke")
