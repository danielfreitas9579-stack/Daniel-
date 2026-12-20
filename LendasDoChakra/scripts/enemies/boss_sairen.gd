## Chefe do Capítulo 3 (primeira batalha): Sairen, a discípula perdida de Hoshin.
## Rápida e cruel: luta de perto e some na sombra.
## Padrões: 1) Combo Sombrio (3 golpes rápidos)  2) Corte Fantasma (avanço em linha com aviso; 2–3 seguidos na fase 2)
##          3) Anel Duplo (explosão interna e depois externa: saia e volte)  4) Sombras (invoca 2 cópias de sombra)
## Especial: "Eclipse de Cinzas" (cena de ataque + colunas de cinza em volta do jogador)
## Fase 2 (<= 60%): mais rápida, avanços em sequência, cópias mais frequentes.
## Aos 25% de vida ela recua: a história continua no Capítulo 4.
extends Enemy

enum P { COMBO, DASH, RINGS, CLONES, SPECIAL }

var phase := 1
var _pattern := P.COMBO
var _active := false
var _step := 0
var _dashes := 0
var _dash_dir := Vector3.ZERO
var _dash_hit := false
var _special_cd := 14.0
var _clone_cd := 9.0
var _escaped := false
var _last := -1

func _ready() -> void:
	super._ready()
	_super_armor = true
	radius = 0.6
	model.set_emission_tint(Color(0.7, 0.55, 1.0))

func activate() -> void:
	if _active or dead:
		return
	_active = true
	Audio.sfx("roar", 0.2, -6.0)
	Audio.music("music_chefe")
	Audio.bark("sairen_inicio", 1.0, true)
	Game.in_combat_lock += 1
	_bar()
	_go(S.RECOVER)

func _bar() -> void:
	Events.boss_bar.emit(_active and not dead and not _escaped, "SAIREN, A DISCÍPULA PERDIDA" + ("  ·  ECLIPSE" if phase == 2 else ""), hp, max_hp)

func _k() -> float:
	return 0.75 if phase == 2 else 1.0

func _brain(delta: float, pl: Player, to_pl: Vector3, dist: float, pl_ok: bool) -> void:
	if not _active or _escaped or not pl_ok:
		_stop(delta)
		if state != S.ATTACK:
			model.play("idle")
		return
	_special_cd -= delta
	_clone_cd -= delta
	match state:
		S.IDLE, S.CHASE, S.RETURN:
			if state != S.CHASE:
				_go(S.CHASE)
			if dist > 2.6:
				_move_towards(to_pl, speed * (1.15 if phase == 2 else 1.0), delta)
			else:
				_stop(delta)
				_face(to_pl)
				model.play("idle")
			if _atk_cd <= 0.0:
				_choose(dist)
		S.WINDUP:
			_stop(delta)
			if _pattern != P.RINGS:
				_face(to_pl)
			if _pattern == P.DASH and _t < 0.05:
				_dash_dir = to_pl.normalized()
				for i in 5:
					Fx.warning(global_position + _dash_dir * (1.5 + i * 2.2), 1.1, _wind(), Color(0.7, 0.4, 1.0))
			if _t >= _wind():
				_go(S.ATTACK)
				_release(pl, to_pl)
		S.ATTACK:
			_attacking(delta, pl, to_pl, dist)
		S.RECOVER:
			_stop(delta)
			if _t > 0.55 * _k():
				_go(S.CHASE)
		_:
			_go(S.CHASE)

func _wind() -> float:
	var base := { P.COMBO: 0.4, P.DASH: 0.6, P.RINGS: 0.4, P.CLONES: 0.6, P.SPECIAL: 2.0 }
	return float(base[_pattern]) * _k()

func _choose(dist: float) -> void:
	var options: Array
	if _special_cd <= 0.0:
		options = [P.SPECIAL]
	elif _clone_cd <= 0.0 and _clones_alive() < 2:
		options = [P.CLONES]
	elif dist > 6.0:
		options = [P.DASH, P.DASH, P.RINGS]
	else:
		options = [P.COMBO, P.COMBO, P.RINGS, P.DASH]
	_pattern = options.pick_random()
	if _pattern == _last and options.size() > 1:
		_pattern = options.pick_random()
	_last = _pattern
	_step = 0
	_go(S.WINDUP)
	match _pattern:
		P.COMBO:
			model.play("block", 0.08, 1.2, true)
			model.flash(0.5)
		P.DASH:
			_dashes = 3 if phase == 2 else 1
			model.play("block", 0.08, 0.9, true)
		P.RINGS:
			model.play("cast", 0.08, 1.0, true)
			Fx.warning(global_position, 3.6, 0.9 * _k(), Color(0.7, 0.4, 1.0))
		P.CLONES:
			_clone_cd = 12.0 if phase == 2 else 18.0
			model.play("cast", 0.08, 0.9, true)
		P.SPECIAL:
			_special_cd = 14.0 if phase == 2 else 20.0
			model.play("special", 0.1, 0.6, true)
			Audio.sfx("roar", 0.1, -4.0)
			Fx.burst(global_position + Vector3(0, 2.0, 0), Color(0.6, 0.4, 1.0), 40, 3.0, 1.2, 1.5, 3.0)
			Audio.bark("sairen_especial", 1.0, true)
			_boss_cinematic("ECLIPSE DE CINZAS", "Sairen apaga a luz do céu", Color(0.7, 0.5, 1.0), 1.4)

func _release(pl: Player, to_pl: Vector3) -> void:
	match _pattern:
		P.COMBO:
			_combo_hit(pl, to_pl)
		P.DASH:
			_dash_hit = false
			model.play("attack2", 0.04, 1.5, true)
			Audio.sfx("dodge", 0.1, -2.0)
		P.RINGS:
			_double_ring(pl)
		P.CLONES:
			_summon_clones()
		P.SPECIAL:
			_eclipse(pl)

func _attacking(delta: float, pl: Player, to_pl: Vector3, dist: float) -> void:
	match _pattern:
		P.COMBO:
			_stop(delta)
			if _t > 0.32 * _k():
				_step += 1
				if _step < 3:
					_face(to_pl)
					_t = 0.0
					_combo_hit(pl, to_pl)
				else:
					_end_attack()
		P.DASH:
			velocity.x = _dash_dir.x * 24.0
			velocity.z = _dash_dir.z * 24.0
			_facing = _dash_dir
			if int(_t * 30) % 2 == 0:
				Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.55, 0.4, 0.9), 3, 1.0, 0.3)
			if not _dash_hit and dist < 1.9:
				_dash_hit = true
				pl.take_damage(atk * 1.2, global_position, 8.0)
			if _t > 0.45 or is_on_wall():
				_dashes -= 1
				if _dashes > 0:
					# próximo avanço já mira de novo
					_dash_dir = to_pl.normalized()
					for i in 4:
						Fx.warning(global_position + _dash_dir * (1.5 + i * 2.2), 1.0, 0.35, Color(0.7, 0.4, 1.0))
					_go(S.WINDUP)
					_t = _wind() - 0.35
				else:
					_end_attack()
		_:
			_stop(delta)
			if _t > 0.8:
				_end_attack()

func _end_attack() -> void:
	_atk_cd = float(data.get("attack_cd", 1.4)) * _k() * randf_range(0.8, 1.2)
	_go(S.RECOVER)

func _combo_hit(pl: Player, to_pl: Vector3) -> void:
	model.play(["attack1", "attack2", "attack3"][_step], 0.04, 1.4, true)
	_lunge(to_pl, 8.0)
	Audio.sfx("slash2", 0.1, -3.0)
	Fx.slash_arc(global_position + Vector3(0, 1.0, 0) + _facing * 0.8, atan2(_facing.x, _facing.z), Color(0.7, 0.5, 1.0), 1.6, 0.2)
	await get_tree().create_timer(0.12, false).timeout
	if dead or not is_instance_valid(pl):
		return
	var to := pl.global_position - global_position
	to.y = 0
	if to.length() < 3.0 and _facing.dot(to.normalized()) > 0.0:
		pl.take_damage(atk * (0.8 if _step < 2 else 1.3), global_position, 3.0 if _step < 2 else 8.0)

func _double_ring(pl: Player) -> void:
	var c := global_position
	model.play("special", 0.05, 1.0, true)
	Audio.sfx("explosion", 0.1, -4.0)
	Fx.explosion(c + Vector3(0, 0.5, 0), 2.0, Color(0.7, 0.4, 1.0))
	Fx.shockwave(c, 3.6, Color(0.7, 0.45, 1.0), 0.35)
	var to := pl.global_position - c
	to.y = 0
	if to.length() < 3.6 and not pl.is_airborne():
		pl.take_damage(atk * 1.2, c, 8.0, true)
	# aviso do anel externo: quem fugiu para longe precisa voltar
	Fx.warning(c, 7.5, 0.7 * _k(), Color(0.55, 0.3, 1.0))
	await get_tree().create_timer(0.7 * _k(), false).timeout
	if dead or _escaped:
		return
	Fx.shockwave(c, 7.5, Color(0.6, 0.35, 1.0), 0.45)
	for i in 10:
		var a := TAU * i / 10.0
		Fx.burst(c + Vector3(cos(a) * 5.6, 0.4, sin(a) * 5.6), Color(0.65, 0.4, 1.0), 6, 3.0, 0.4)
	Audio.sfx("slam", 0.1, -6.0)
	var p2 := _player()
	if p2 and is_instance_valid(p2):
		var d2 := Vector2(p2.global_position.x - c.x, p2.global_position.z - c.z).length()
		if d2 > 3.6 and d2 < 7.5 and not p2.is_airborne():
			p2.take_damage(atk * 1.1, c, 6.0, true)

func _clones_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead and e.tag == "sombra_sairen":
			n += 1
	return n

func _summon_clones() -> void:
	var map := get_parent()
	if not map or not map.has_method("spawn_enemy"):
		return
	Events.toast.emit("Sairen se divide em sombras!", "red")
	Audio.bark("sairen_sombras", 1.0, true)
	Audio.sfx("shadow")
	for i in 2:
		var a := randf() * TAU
		var p := global_position + Vector3(cos(a) * 3.5, 0, sin(a) * 3.5)
		Fx.burst(p + Vector3(0, 1.0, 0), Color(0.45, 0.3, 0.8), 24, 3.0, 0.6)
		var e: Enemy = map.spawn_enemy("sombra_cinza", maxi(1, level - 3), p, "sombra_sairen")
		e.max_hp *= 0.45
		e.hp = e.max_hp
		e.model.set_emission_tint(Color(0.6, 0.4, 1.0))

func _eclipse(pl: Player) -> void:
	model.play("attack3", 0.05, 0.8, true)
	Audio.sfx("explosion")
	if pl.rig:
		pl.rig.shake(1.4)
	Fx.explosion(global_position + Vector3(0, 0.8, 0), 2.4, Color(0.55, 0.35, 1.0))
	Fx.pillar(global_position, Color(0.5, 0.35, 0.95), 16.0, 1.4, 0.9)
	for i in 6:
		var p := pl.global_position + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
		if i == 0:
			p = pl.global_position
		p.y = global_position.y
		_column(p, 0.6 + i * 0.25)

func _column(p: Vector3, delay: float) -> void:
	Fx.warning(p, 1.8, delay, Color(0.6, 0.35, 1.0))
	await get_tree().create_timer(delay, false).timeout
	if dead or _escaped:
		return
	Fx.explosion(p + Vector3(0, 0.3, 0), 1.8, Color(0.6, 0.4, 1.0))
	Fx.pillar(p, Color(0.65, 0.45, 1.0), 9.0, 0.8, 0.45)
	Audio.sfx("explosion", 0.15, -10.0)
	var pl := _player()
	if pl and is_instance_valid(pl) and pl.global_position.distance_to(p) < 2.0:
		pl.take_damage(atk * 1.0, p, 5.0, true)

# ------------------------------------------------------------------ dano / fases / fuga
func take_hit(dmg: float, crit: bool, from_pos: Vector3, knock := 1.5) -> void:
	if _escaped:
		return
	if not _active:
		activate()
	# nesta batalha ela não morre: recua aos 25%
	var floor_hp := max_hp * 0.25
	dmg = minf(dmg, maxf(0.0, (hp - floor_hp) * (100.0 + def * 4.0) / 100.0))
	super.take_hit(maxf(dmg, 0.01), crit, from_pos, knock * 0.15)
	if state == S.HURT:
		_go(S.CHASE)
	if hp <= floor_hp + 1.0 and not _escaped:
		_escape()

func _on_damaged() -> void:
	if phase == 1 and hp <= max_hp * 0.6 and hp > 0.0:
		phase = 2
		_enter_phase2()
	_bar()

func _enter_phase2() -> void:
	speed *= 1.15
	atk *= 1.1
	_special_cd = 4.0
	_clone_cd = 2.0
	model.set_emission_tint(Color(0.45, 0.25, 1.0))
	Fx.explosion(global_position + Vector3(0, 1.2, 0), 3.0, Color(0.5, 0.3, 1.0))
	Audio.sfx("roar")
	Events.request_dialogue.emit("sairen_fase2", func(): pass)

func _escape() -> void:
	_escaped = true
	hp = maxf(hp, 1.0)
	Game.in_combat_lock = maxi(0, Game.in_combat_lock - 1)
	Events.boss_bar.emit(false, "", 0, 1)
	_go(S.IDLE)
	velocity = Vector3.ZERO
	model.play("hurt", 0.05, 0.6, true)
	Engine.time_scale = 0.4
	var pl := _player()
	if pl and pl.rig:
		pl.rig.shake(1.2)
	Fx.explosion(global_position + Vector3(0, 1.2, 0), 3.0, Color(0.6, 0.4, 1.0))
	# as sombras somem junto
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead and e.tag == "sombra_sairen":
			e.queue_free()
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	_give_rewards()
	remove_from_group("damageable")
	remove_from_group("enemies")
	Fx.burst(global_position + Vector3(0, 1.2, 0), Color(0.5, 0.4, 0.8), 60, 5.0, 1.2, 1.6, 2.0)
	Fx.pillar(global_position, Color(0.55, 0.4, 1.0), 18.0, 1.6, 1.0)
	Audio.music("music_neve")
	Events.toast.emit("Sairen recuou para as sombras!", "gold")
	Audio.bark("sairen_fuga", 1.0, true)
	if pl and is_instance_valid(pl):
		pl.victory()
	Events.boss_defeated.emit("sairen")
	visible = false
	collision_layer = 0
	await get_tree().create_timer(1.0, false).timeout
	queue_free()
