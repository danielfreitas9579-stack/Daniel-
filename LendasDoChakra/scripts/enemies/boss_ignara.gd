## Chefe do Capítulo 2: Ignara, a Viúva das Brasas — sacerdotisa de fogo da Ordem da Cinza.
## Luta à distância e foge quando o jogador chega perto.
## Padrões: 1) Rajada de Brasas (leque de bolas de fogo)  2) Erupção (círculos de fogo sob o jogador)
##          3) Passo de Fumaça (teleporte quando o jogador encosta, deixa uma explosão para trás)
## Especial: "Véu das Mil Brasas" (cena de ataque + raios de fogo em estrela; fique entre os raios ou pule)
## Fase 2 (<= 50% vida): invoca guardas uma vez, deixa poças de fogo, mais raios e ataques mais rápidos.
extends Enemy

enum P { VOLLEY, ERUPTION, SPECIAL }

var phase := 1
var _pattern := P.VOLLEY
var _active := false
var _special_cd := 12.0
var _blink_cd := 0.0
var _summoned := false
var _spokes_yaw := 0.0
var _arena := Vector3.ZERO

func _ready() -> void:
	super._ready()
	_super_armor = true
	radius = 0.8
	_arena = global_position
	model.set_emission_tint(Color(1.0, 0.45, 0.1))

## Chamado pelo mapa quando o objetivo vira "derrote o chefe".
func activate() -> void:
	if _active or dead:
		return
	_active = true
	Audio.sfx("roar", 0.0, -2.0)
	Audio.music("music_chefe")
	Audio.bark("ignara_inicio", 1.0, true)
	Game.in_combat_lock += 1
	_bar()
	_go(S.RECOVER)

func _bar() -> void:
	Events.boss_bar.emit(_active and not dead, "IGNARA, A VIÚVA DAS BRASAS" + ("  ·  CHAMA NEGRA" if phase == 2 else ""), hp, max_hp)

func _k() -> float:
	return 0.75 if phase == 2 else 1.0

func _brain(delta: float, pl: Player, to_pl: Vector3, dist: float, pl_ok: bool) -> void:
	if not _active or not pl_ok:
		_stop(delta)
		if state != S.ATTACK:
			model.play("idle")
		return
	_special_cd -= delta
	_blink_cd -= delta
	# jogador encostou: Passo de Fumaça
	if dist < 3.6 and _blink_cd <= 0.0 and state in [S.CHASE, S.RECOVER, S.IDLE]:
		_smoke_step(pl)
		return
	match state:
		S.IDLE, S.CHASE, S.RETURN:
			if state != S.CHASE:
				_go(S.CHASE)
			# mantém distância média e anda de lado
			var want := 8.0
			var side := to_pl.cross(Vector3.UP).normalized()
			var mv := side * 0.6 + to_pl.normalized() * clampf(dist - want, -1.0, 1.0)
			if global_position.distance_to(_arena) > 13.0:
				mv = (_arena - global_position).normalized()
			_move_towards(mv, speed * 0.7, delta)
			_face(to_pl)
			if _atk_cd <= 0.0:
				_choose(pl)
		S.WINDUP:
			_stop(delta)
			_face(to_pl)
			if _t >= _wind():
				_go(S.ATTACK)
				_release(pl)
		S.ATTACK:
			_stop(delta)
			if _t > 0.7:
				_atk_cd = float(data.get("attack_cd", 1.7)) * _k() * randf_range(0.8, 1.2)
				_go(S.RECOVER)
		S.RECOVER:
			_stop(delta)
			if _t > 0.6 * _k():
				_go(S.CHASE)
		_:
			_go(S.CHASE)

func _wind() -> float:
	var base := { P.VOLLEY: 0.6, P.ERUPTION: 0.5, P.SPECIAL: 2.2 }
	return float(base[_pattern]) * _k()

func _choose(pl: Player) -> void:
	if _special_cd <= 0.0:
		_pattern = P.SPECIAL
		_special_cd = 13.0 if phase == 2 else 18.0
	else:
		_pattern = [P.VOLLEY, P.VOLLEY, P.ERUPTION].pick_random()
	_go(S.WINDUP)
	match _pattern:
		P.VOLLEY:
			model.play("cast", 0.08, 1.0, true)
			model.flash(0.5)
			Fx.burst(global_position + Vector3(0, 2.6, 0) + _facing, Color(1.0, 0.5, 0.15), 14, 2.0, 0.5)
		P.ERUPTION:
			model.play("special", 0.08, 1.0, true)
		P.SPECIAL:
			model.play("cast", 0.1, 0.6, true)
			Audio.sfx("roar", 0.1, -4.0)
			_spokes_yaw = randf() * TAU
			_spoke_warnings()
			Fx.burst(global_position + Vector3(0, 2.4, 0), Color(1.0, 0.45, 0.1), 40, 3.0, 1.2, 1.5, 3.0)
			Audio.bark("ignara_especial", 1.0, true)
			_boss_cinematic("VÉU DAS MIL BRASAS", "Ignara incendeia o céu — fique entre os raios!", Color(1.0, 0.5, 0.15), 1.4)

func _release(pl: Player) -> void:
	match _pattern:
		P.VOLLEY:
			model.play("attack2", 0.05, 1.1, true)
			Audio.sfx("fire", 0.1, -3.0)
			var n := 5 if phase == 2 else 3
			var origin := global_position + Vector3(0, 2.4, 0)
			var aim := (pl.global_position + Vector3(0, 1.0, 0)) - origin
			for i in n:
				var a := (i - (n - 1) / 2.0) * 0.22
				Projectile.spawn(get_parent(), "ash", origin, aim.rotated(Vector3.UP, a), atk * 0.9, self)
		P.ERUPTION:
			model.play("attack3", 0.05, 1.0, true)
			var n := 5 if phase == 2 else 3
			for i in n:
				var p := pl.global_position + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))
				if i == 0:
					p = pl.global_position + Vector3(pl.velocity.x, 0, pl.velocity.z) * 0.5
				p.y = global_position.y
				_eruption(p, 0.9 + i * 0.3)
		P.SPECIAL:
			_fire_spokes(pl)

# ------------------------------------------------------------------ golpes
func _eruption(p: Vector3, delay: float) -> void:
	Fx.warning(p, 2.0, delay, Color(1.0, 0.45, 0.1))
	await get_tree().create_timer(delay, false).timeout
	if dead:
		return
	Fx.explosion(p + Vector3(0, 0.3, 0), 1.8, Color(1.0, 0.45, 0.1))
	Fx.pillar(p, Color(1.0, 0.55, 0.2), 6.0, 0.9, 0.45)
	Audio.sfx("explosion", 0.15, -9.0)
	var pl := _player()
	if pl and is_instance_valid(pl) and pl.global_position.distance_to(p) < 2.2:
		pl.take_damage(atk * 1.1, p, 6.0, true)
	if phase == 2:
		_fire_pool(p, 3.5)

## Poça de fogo que queima quem fica em cima.
func _fire_pool(p: Vector3, dur: float) -> void:
	var ticks := int(dur / 0.5)
	for i in ticks:
		if i % 2 == 0:
			Fx.burst(p + Vector3(0, 0.2, 0), Color(1.0, 0.45, 0.1), 6, 1.5, 0.5, 0.8, 2.0)
			Fx.shockwave(p, 1.6, Color(1.0, 0.35, 0.05), 0.5)
		await get_tree().create_timer(0.5, false).timeout
		if dead:
			return
		var pl := _player()
		if pl and is_instance_valid(pl) and pl.global_position.distance_to(p) < 1.6 and not pl.is_airborne():
			pl.take_damage(atk * 0.25, p, 0.5, true)

func _smoke_step(pl: Player) -> void:
	_blink_cd = 4.5 * _k()
	var from := global_position
	Fx.burst(from + Vector3(0, 1.2, 0), Color(0.35, 0.3, 0.35), 30, 4.0, 0.8, 1.6, 1.0)
	Fx.warning(from, 2.6, 0.45, Color(1.0, 0.4, 0.1))
	Audio.sfx("blink", 0.1, -2.0)
	# novo lugar: dentro da arena e longe do jogador
	var best := from
	var best_d := 0.0
	for i in 8:
		var a := randf() * TAU
		var c := _arena + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 10.0)
		var d := c.distance_to(pl.global_position)
		if d > best_d:
			best_d = d
			best = c
	best.y = global_position.y
	global_position = best
	velocity = Vector3.ZERO
	Fx.burst(best + Vector3(0, 1.2, 0), Color(1.0, 0.5, 0.15), 24, 3.0, 0.6)
	model.play("idle")
	_go(S.RECOVER)
	await get_tree().create_timer(0.45, false).timeout
	if dead:
		return
	Fx.explosion(from + Vector3(0, 0.4, 0), 2.4, Color(1.0, 0.45, 0.1))
	Audio.sfx("explosion", 0.1, -6.0)
	if pl and is_instance_valid(pl) and pl.global_position.distance_to(from) < 2.8:
		pl.take_damage(atk * 1.2, from, 8.0, true)

func _spoke_count() -> int:
	return 10 if phase == 2 else 7

func _spoke_warnings() -> void:
	var n := _spoke_count()
	for i in n:
		var d := Vector3.FORWARD.rotated(Vector3.UP, _spokes_yaw + TAU * i / n)
		for k in 6:
			Fx.warning(global_position + d * (2.0 + k * 2.2), 1.1, _wind(), Color(1.0, 0.3, 0.05))

func _fire_spokes(pl: Player) -> void:
	model.play("special", 0.05, 0.8, true)
	Audio.sfx("explosion")
	Audio.sfx("slam")
	if pl.rig:
		pl.rig.shake(1.4)
	Fx.explosion(global_position + Vector3(0, 0.8, 0), 2.6, Color(1.0, 0.45, 0.1))
	Fx.pillar(global_position, Color(1.0, 0.5, 0.15), 16.0, 1.8, 0.9)
	var n := _spoke_count()
	var hit := false
	for i in n:
		var d := Vector3.FORWARD.rotated(Vector3.UP, _spokes_yaw + TAU * i / n)
		Fx.beam(global_position + d * 1.5 + Vector3(0, 0.4, 0), global_position + d * 14.0 + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.12), 0.9, 0.6)
		for k in 3:
			Fx.explosion(global_position + d * (4.0 + k * 4.0) + Vector3(0, 0.3, 0), 0.9, Color(1.0, 0.55, 0.2))
		# está em cima deste raio?
		var to := pl.global_position - global_position
		to.y = 0
		var along := to.dot(d)
		var side := (to - d * along).length()
		if not hit and along > 0.5 and along < 14.5 and side < 1.2 and not pl.is_airborne():
			hit = true
	if hit:
		pl.take_damage(atk * 2.0, global_position, 10.0, true)

func _summon() -> void:
	_summoned = true
	Events.toast.emit("Ignara invoca a guarda da Ordem!", "red")
	var map := get_parent()
	if map and map.has_method("spawn_enemy"):
		for t in ["sentinela_brasa", "xama_cinza"]:
			var p := _arena + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
			Fx.pillar(p, Color(1.0, 0.45, 0.1), 8.0, 1.0, 0.6)
			map.spawn_enemy(t, level - 1, p)

# ------------------------------------------------------------------ dano / fases
func take_hit(dmg: float, crit: bool, from_pos: Vector3, knock := 1.5) -> void:
	if not _active:
		activate()
	super.take_hit(dmg, crit, from_pos, knock * 0.15)
	if state == S.HURT:
		_go(S.CHASE)

func _on_damaged() -> void:
	if phase == 1 and hp <= max_hp * 0.5 and hp > 0.0:
		phase = 2
		_enter_phase2()
	_bar()

func _enter_phase2() -> void:
	speed *= 1.15
	atk *= 1.12
	_special_cd = 4.0
	model.set_emission_tint(Color(0.55, 0.1, 1.0))
	Audio.sfx("roar")
	Fx.explosion(global_position + Vector3(0, 1.4, 0), 3.5, Color(0.6, 0.2, 1.0))
	var pl := _player()
	if pl and pl.rig:
		pl.rig.shake(1.2)
	Events.request_dialogue.emit("ignara_fase2", func(): pass)
	if not _summoned:
		_summon()

func _die() -> void:
	if dead:
		return
	Game.in_combat_lock = maxi(0, Game.in_combat_lock - 1)
	Events.boss_bar.emit(false, "", 0, 1)
	Engine.time_scale = 0.3
	var pl := _player()
	if pl and pl.rig:
		pl.rig.shake(1.5)
	Fx.explosion(global_position + Vector3(0, 1.5, 0), 4.0, Color(1.0, 0.5, 0.2))
	Fx.pillar(global_position, Color(1.0, 0.6, 0.3), 18.0, 2.0, 1.2)
	super._die()
	await get_tree().create_timer(1.2, true, false, true).timeout
	Engine.time_scale = 1.0
	Audio.music("music_brasa")
	Events.toast.emit("Ignara foi derrotada!", "gold")
	if pl and is_instance_valid(pl):
		pl.victory()
	Events.boss_defeated.emit("ignara")
