extends Node2D
## Le Délaveur : géant de térébenthine grise. Trois phases.
## On le blesse en frappant son cœur (Trait d'encre ou saut) quand il s'ouvre, après un coup de poing.
## L'apparence (corps, mains, vagues, inondation) est dans boss/BossLook.gd.

const BossLook := preload("res://scripts/boss/BossLook.gd")

const FLOOR_Y := 816.0
var level: Node
var hp := 9
var phase := 1
var t := 0.0
var home := Vector2.ZERO
var body_y := 0.0
var sway := 0.0
var exposed := false
var expose_t := 0.0
var flash := 0.0
var started := false
var dying := false
var dead := false
var patches: Array = []        # [offset, couleur, rayon]
var hands: Array = []          # dictionnaires
var markers: Array = []        # [x, temps]
var waves: Array = []          # [x, dir, vitesse]
var flood := 0.0
var flood_target := 0.0
var core_cool := 0.0
var roar_t := 0.0

var haz: Node2D
# tableaux de dessin réutilisés (BossLook)
var blob_pts := PackedVector2Array()
var closed_pts := PackedVector2Array()
var flood_pts := PackedVector2Array()
var foam_pts := PackedVector2Array()
var wave_pts := PackedVector2Array()
var mouth_pts := PackedVector2Array()

func _ready() -> void:
	BossLook.init_buffers(self)
	haz = Node2D.new()
	haz.z_as_relative = false
	haz.z_index = 7
	haz.top_level = true
	add_child(haz)
	haz.draw.connect(_draw_haz)
	home = position
	body_y = position.y
	z_index = -1
	for s in [-1, 1]:
		hands.append({"side": s, "pos": home + Vector2(s * 230, 170), "state": "idle", "timer": 0.0, "target": Vector2.ZERO})

func begin() -> void:
	started = true
	_loop()

func _w(s: float) -> void:
	await get_tree().create_timer(s, false, true).timeout

func _alive() -> bool:
	return not dying and is_inside_tree()

# ------------------------------------------------------------------ déroulé
func _loop() -> void:
	await _w(0.8)
	while _alive():
		match phase:
			1:
				await _slam(_pick_hand())
				if not _alive(): return
				await _expose(2.6)
				if not _alive(): return
				await _rain(6)
				await _w(0.8)
			2:
				_wave(1 if randf() < 0.5 else -1)
				await _w(1.4)
				if not _alive(): return
				await _slam(_pick_hand())
				if not _alive(): return
				await _expose(2.2)
				if not _alive(): return
				_rain(7)
				await _w(0.6)
				_wave(-1 if level.player.global_position.x > position.x else 1)
				await _w(1.6)
			3:
				flood_target = 1.0
				Game.sfx("flood", -2)
				await _w(1.2)
				await _rain(9)
				await _w(2.4)
				flood_target = 0.0
				await _w(1.0)
				if not _alive(): return
				_slam(hands[0])
				await _w(0.45)
				await _slam(hands[1])
				if not _alive(): return
				await _expose(2.0)
				if not _alive(): return
				_wave(1)
				await _w(0.9)
				_wave(-1)
				await _w(1.8)
		await _w(0.3)

func _pick_hand() -> Dictionary:
	var px: float = level.player.global_position.x
	return hands[0] if px < position.x else hands[1]

func _slam(h: Dictionary) -> void:
	h["state"] = "rise"
	h["timer"] = 0.0
	var tele := 0.85 if phase == 1 else (0.7 if phase == 2 else 0.6)
	await _w(tele)
	if not _alive(): return
	h["state"] = "slam"
	await _w(0.28)
	if not _alive(): return
	h["state"] = "stuck"
	level.shake(16)
	Game.sfx("slam", 0, randf_range(0.9, 1.05))
	level.fx.splash(Vector2(h["pos"].x, FLOOR_Y), Color(0.5, 0.5, 0.55, 0.8), 22, 420, 6.0)
	if phase >= 2:
		for d in [-1, 1]:
			level.spawn_projectile(Vector2(h["pos"].x + d * 60, FLOOR_Y - 20), Vector2(d * 330, -420), 1300.0, 10.0)
	await _w(1.0)
	h["state"] = "back"

func _expose(time: float) -> void:
	exposed = true
	expose_t = time
	Game.sfx("open", -3)
	while expose_t > 0.0 and exposed and _alive():
		await get_tree().physics_frame
	exposed = false

func _rain(n: int) -> void:
	var xs: Array = []
	var px: float = level.player.global_position.x
	xs.append(clampf(px, 140, 1490))
	for i in n - 1:
		xs.append(randf_range(140, 1490))
	for x in xs:
		markers.append([x, 0.8])
	Game.sfx("rain", -6)
	await _w(0.8)
	for x in xs:
		if not _alive(): return
		level.spawn_projectile(Vector2(x, 70), Vector2(0, 200), 1500.0, 13.0)
		await _w(0.07)

func _wave(dir: int) -> void:
	var x := 110.0 if dir > 0 else 1522.0
	waves.append([x, dir, 470.0 + phase * 40.0])
	Game.sfx("wave", -3)

# ------------------------------------------------------------------ boucle
func _physics_process(delta: float) -> void:
	t += delta
	flash = maxf(0, flash - delta * 3)
	core_cool -= delta
	roar_t -= delta
	var p: Variant = level.player
	# corps
	var low := home.y + (150.0 if exposed else 0.0)
	body_y = lerpf(body_y, low, 1.0 - exp(-4.0 * delta))
	if not dying:
		sway = sin(t * 0.6) * 120.0
	position = Vector2(home.x + sway, body_y + sin(t * 1.7) * 8.0)
	if exposed:
		expose_t -= delta
	# mains
	for h in hands:
		var rest: Vector2 = position + Vector2(h["side"] * 240, 150 + sin(t * 2 + h["side"]) * 10)
		match h["state"]:
			"idle", "back":
				h["pos"] = h["pos"].lerp(rest, 1.0 - exp(-5.0 * delta))
				if h["state"] == "back" and h["pos"].distance_to(rest) < 10:
					h["state"] = "idle"
			"rise":
				h["target"] = Vector2(clampf(p.global_position.x, 150, 1480), 300)
				h["pos"] = h["pos"].lerp(h["target"], 1.0 - exp(-9.0 * delta))
			"slam":
				h["pos"].y = move_toward(h["pos"].y, FLOOR_Y - 52, 2200 * delta)
			"stuck":
				pass
		if h["state"] in ["slam", "stuck"] and not p.dead:
			var r := Rect2(h["pos"] - Vector2(58, 52), Vector2(116, 104))
			if Rect2(p.global_position - Vector2(12, 40), Vector2(24, 40)).intersects(r):
				p.hurt(h["pos"])
	# repères de pluie
	var km: Array = []
	for m in markers:
		m[1] -= delta
		if m[1] > 0:
			km.append(m)
	markers = km
	# vagues
	var kw: Array = []
	for w in waves:
		w[0] += w[1] * w[2] * delta
		if w[0] > 60 and w[0] < 1580:
			kw.append(w)
			var r := Rect2(w[0] - 40, FLOOR_Y - 70, 80, 70)
			if not p.dead and Rect2(p.global_position - Vector2(12, 40), Vector2(24, 40)).intersects(r):
				p.hurt(Vector2(w[0], FLOOR_Y))
	waves = kw
	# inondation
	flood = move_toward(flood, flood_target, delta * 1.1)
	if flood > 0.2 and not p.dead:
		var top := FLOOR_Y - 120.0 * flood
		if p.global_position.y > top + 6:
			p.hurt(p.global_position + Vector2(0, 40))
			if not p.dead:
				p.bounce(900, true)
	# cœur
	if started and not dying and not p.dead and core_cool <= 0.0:
		var core := core_pos()
		var pc: Vector2 = p.global_position + Vector2(0, -20)
		if pc.distance_to(core) < 52:
			if exposed and (p.is_attacking() or p.velocity.y > 60):
				_hit(p)
			elif p.is_attacking():
				core_cool = 0.4
				Game.sfx("clink", -4)
				p.velocity = (pc - core).normalized() * 500
				p.dashing = 0.0
	queue_redraw()
	haz.queue_redraw()

func core_pos() -> Vector2:
	return position + Vector2(0, 46)

func _hit(p: Variant) -> void:
	hp -= 1
	core_cool = 0.6
	exposed = false
	flash = 1.0
	var c: Color = Game.PALETTE[(9 - hp) % 5]
	patches.append([Vector2(randf_range(-110, 110), randf_range(-150, 80)), c, randf_range(28, 50)])
	level.fx.burst(core_pos(), 40)
	level.hitstop(0.12)
	level.shake(18)
	level.restore_at(core_pos(), 260)
	Game.sfx("bosshit", 0)
	p.dashing = 0.0
	p.velocity = Vector2(signf(p.global_position.x - position.x) * 420, -640)
	p.can_dash = true
	if hp <= 0:
		_die()
		return
	var np := 1 + (9 - hp) / 3
	if np != phase:
		phase = np
		Game.sfx("roar", 0)
		roar_t = 1.2
		level.shake(24)
		level.hud.toast("Le Délaveur s'énerve !", ["", "", "Ses vagues grises balaient le sol. Saute par-dessus !", "Il inonde l'atelier. Reste sur les plateformes et sur tes traits !"][phase], Color(0.4, 0.4, 0.45))

func _die() -> void:
	dying = true
	flood_target = 0.0
	waves.clear()
	for h in hands:
		h["state"] = "idle"
	Game.sfx("roar", 0, 0.8)
	for i in 14:
		level.fx.burst(position + Vector2(randf_range(-150, 150), randf_range(-160, 120)), 24)
		patches.append([Vector2(randf_range(-130, 130), randf_range(-170, 100)), Game.PALETTE[i % 5], randf_range(30, 60)])
		level.shake(10)
		Game.sfx("splat", -2, randf_range(0.7, 1.2))
		await get_tree().create_timer(0.14).timeout
	dead = true
	level.boss_defeated()

func on_player_respawn() -> void:
	flood_target = 0.0
	waves.clear()

# ------------------------------------------------------------------ dessin (boss/BossLook.gd)
func _draw_haz() -> void:
	BossLook.draw_haz(self)

func _draw() -> void:
	BossLook.draw(self)
