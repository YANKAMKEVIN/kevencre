extends Node
## Aiguillage entre l'écran titre, les niveaux et la fin.

var current: Node
var fade: ColorRect
var busy := false

func _ready() -> void:
	Game.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cl := CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	fade = ColorRect.new()
	fade.color = Game.PAPER
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)
	var args := OS.get_cmdline_user_args()
	if "--check" in args:
		var bad := 0
		var files := scripts_in("res://")
		for f in files:
			var sc: Variant = load(f)
			# un script mal écrit se charge quand même (ressource non nulle) : can_instantiate() le dit invalide
			if sc == null or (sc is GDScript and not sc.can_instantiate()):
				print("ECHEC ", f)
				bad += 1
		print("CHECK FINI : %d script(s), %d en erreur" % [files.size(), bad])
		get_tree().quit(1 if bad > 0 or files.is_empty() else 0)
		return
	if "--unit" in args:
		add_child(load("res://tests/Runner.gd").new())
		return
	if "--parcours" in args:
		add_child(load("res://tests/parcours/ParcoursRunner.gd").new())
		return
	if "--metrics" in args:
		var m: Node = load("res://tools/Metrics.gd").new()
		add_child(m)
		return
	for a in args:
		if a.begins_with("--shots") or a.begins_with("--test"):
			var t: Node = load("res://tools/AutoTest.gd").new()
			t.name = "AutoTest"
			add_child(t)
			return
	goto("title")

## Tous les scripts .gd du projet (hors .godot et addons), triés.
static func scripts_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "addons":
			out.append_array(scripts_in(dir.path_join(d)))
	out.sort()
	return out

func goto(what: String, arg: Variant = null, replay := false) -> void:
	if busy:
		return
	busy = true
	get_tree().paused = false
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.35)
	await tw.finished
	if current:
		current.queue_free()
		current = null
		await get_tree().process_frame
	match what:
		"title":
			current = load("res://scripts/Title.gd").new()
		"intro":
			current = load("res://scripts/Intro.gd").new()
		"level":
			current = load("res://scripts/Level.gd").new()
			current.num = int(arg)
			current.replay = replay
		"ending":
			current = load("res://scripts/Ending.gd").new()
	if current is Control:
		var cl := CanvasLayer.new()
		cl.layer = 0
		cl.add_child(current)
		current = cl
	add_child(current)
	move_child(current, 0)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(fade, "modulate:a", 0.0, 0.5)
	busy = false

func flash_fade(time_out := 0.25, time_in := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, time_out)
	await tw.finished
	var tw2 := create_tween()
	tw2.tween_property(fade, "modulate:a", 0.0, time_in)
