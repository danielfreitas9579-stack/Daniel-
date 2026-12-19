## Chefe: Varkun, o Carrasco Cinzento.
## Padrões: 1) combo de machado (3 golpes)  2) Impacto Sísmico (área com aviso — pule ou esquive)
##          3) Investida (corrida em linha com aviso)
## Especial: "Sentença das Cinzas" (cena de ataque + anel de explosões)
## Fase 2 (<= 50% vida): mais rápido, chuva de cinzas, recua com saltos e usa o especial mais vezes.
extends Enemy

enum P { COMBO, SLAM, CHARGE, SPECIAL, ASHRAIN }

var phase := 1
var _pattern := P.COMBO
var _step := 0
var _charge_dir := Vector3.ZERO
var _charge_hit := false
var _special_cd := 14.0
var _rain_cd := 6.0
var _active := false
var _last := -1
var _intro_done := false

func _ready() -> void:
	super._ready()
	_super_armor = true
	radius = 0.9
	model.set_emission_tint(Color(1.0, 0.35, 0.1))

## Chamado pelo mapa quando o jogador entra na arena (depois do diálogo).
func activate() -> void:
	if _active or dead:
		return
	_active = true
	Audio.sfx("roar")
	Audio.music("music_chefe")
	Game.in_combat_lock += 1
	_bar()
	_go(S.RECOVER)

func _bar() -> void:
	Events.boss_bar.emit(_active and not dead, "VARKUN, O CARRASCO CINZENTO" + ("  ·  FÚRIA" if phase == 2 else ""), hp, max_hp)

func _brain(delta: float, pl: Player, to_pl: Vector3, dist: float, pl_ok: bool) -> void:
	if not _active:
		_stop(delta)
		model.play("idle")
		return
	if not pl_ok:
		_stop(delta)
		if state != S.ATTACK:
			model.play("idle")
		return
	var spd_k := 1.25 if phase == 2 else 1.0
	_special_cd -= delta
	_rain_cd -= delta
	if phase == 2 and _rain_cd <= 0.0:
		_rain_cd = randf_range(5.0, 7.5)
		_ash_rain(pl)
	match state:
		S.IDLE, S.CHASE, S.RETURN:
			if state != S.CHASE:
				_go(S.CHASE)
			if dist > 3.0:
				_move_towards(to_pl, speed * spd_k, delta)
			else:
				_stop(delta)
				_face(to_pl)
				model.play("idle")
			if _atk_cd <= 0.0:
				_choose(dist)
		S.WINDUP:
			_stop(delta)
			_windup(delta, pl, to_pl, dist)
		S.ATTACK:
			_attacking(delta, pl, to_pl, dist)
		S.RECOVER:
			_stop(delta)
			if _t > (0.55 if phase == 2 else 0.9):
				_go(S.CHASE)
		S.RETREAT:
			# salto para trás (fase 2)
			if _t > 0.45:
				_go(S.CHASE)
		_:
			_go(S.CHASE)

func _choose(dist: float) -> void:
	var options: Array = []
	if _special_cd <= 0.0:
		options = [P.SPECIAL]
	elif dist > 7.5:
		options = [P.CHARGE, P.CHARGE, P.SLAM]
	elif dist < 3.8:
		options = [P.COMBO, P.COMBO, P.SLAM]
	else:
		options = [P.CHARGE, P.SLAM, P.COMBO]
	_pattern = options.pick_random()
	if _pattern == _last and options.size() > 1 and _pattern != P.SPECIAL:
		_pattern = options.pick_random()
	_last = _pattern
	_step = 0
	_go(S.WINDUP)
	match _pattern:
		P.COMBO:
			model.play("block", 0.1, 1.0, true)
			model.flash(0.4)
		P.SLAM:
			model.play("special", 0.1, 0.8, true)
			Fx.warning(global_position, 5.0, _wind(), Color(1.0, 0.3, 0.1))
			if _intro_slam():
				Events.toast.emit("Varkun ergue o machado — PULE ou ESQUIVE!", "red")
		P.CHARGE:
			model.play("block", 0.1, 0.7, true)
			Audio.sfx("roar", 0.15, -8.0)
		P.SPECIAL:
			_special_cd = 11.0 if phase == 2 else 16.0
			_start_special()

var _slam_hinted := false
func _intro_slam() -> bool:
	if _slam_hinted:
		return false
	_slam_hinted = true
	return true

func _wind() -> float:
	var base := { P.COMBO: 0.55, P.SLAM: 1.15, P.CHARGE: 0.85, P.SPECIAL: 2.2 }
	return float(base[_pattern]) * (0.8 if phase == 2 else 1.0)

func _windup(_delta: float, pl: Player, to_pl: Vector3, _dist: float) -> void:
	if _pattern != P.SLAM:
		_face(to_pl)
	if _pattern == P.CHARGE:
		_charge_dir = to_pl.normalized()
		if _t < 0.05:
			_line_warning(_charge_dir, 14.0)
	if _t >= _wind():
		_go(S.ATTACK)
		match _pattern:
			P.COMBO:
				_combo_hit(pl, to_pl)
			P.SLAM:
				_slam(pl)
			P.CHARGE:
				_charge_hit = false
				model.play("run", 0.05, 1.6, true)
				Audio.sfx("dodge", 0.0, -2.0)
			P.SPECIAL:
				_fire_special(pl)

func _attacking(delta: float, pl: Player, to_pl: Vector3, dist: float) -> void:
	match _pattern:
		P.COMBO:
			_stop(delta)
			if _t > (0.42 if phase == 2 else 0.55):
				_step += 1
				if _step < 3:
					_face(to_pl)
					_t = 0.0
					_combo_hit(pl, to_pl)
				else:
					_end_attack()
		P.CHARGE:
			velocity.x = _charge_dir.x * 15.0
			velocity.z = _charge_dir.z * 15.0
			_facing = _charge_dir
			if int(_t * 20) % 2 == 0:
				Fx.dust(global_position, 3)
			if not _charge_hit and dist < 2.2:
				_charge_hit = true
				pl.take_damage(atk * 1.3, global_position, 9.0)
			if _t > 0.85 or (is_on_wall() and _t > 0.15):
				if is_on_wall():
					Audio.sfx("slam")
					Fx.shockwave(global_position, 2.5, Color(1.0, 0.5, 0.2), 0.3)
					_stun_after_wall()
				_end_attack()
		_:
			_stop(delta)
			if _t > 0.9:
				_end_attack()

func _stun_after_wall() -> void:
	# bateu na parede: fica atordoado (janela para o jogador)
	_atk_cd = 2.2
	model.play("hurt", 0.05, 0.6, true)
	Fx.number(global_position + Vector3(0, 4.0, 0), "ATORDOADO!", Color(1.0, 0.9, 0.4), true)

func _end_attack() -> void:
	_atk_cd = maxf(_atk_cd, float(data.get("attack_cd", 1.6)) * (0.7 if phase == 2 else 1.0) * randf_range(0.8, 1.2))
	if phase == 2 and randf() < 0.3:
		# salto para trás
		var back := -_facing
		velocity.x = back.x * 10.0
		velocity.z = back.z * 10.0
		velocity.y = 5.0
		model.play("jump", 0.05, 1.2, true)
		_go(S.RETREAT)
	else:
		_go(S.RECOVER)

func _combo_hit(pl: Player, to_pl: Vector3) -> void:
	model.play(["attack1", "attack2", "attack3"][_step], 0.05, 1.0 if phase == 1 else 1.25, true)
	_lunge(to_pl, 6.0)
	Audio.sfx("slash2", 0.1, -3.0)
	await get_tree().create_timer(0.18, false).timeout
	if dead or not is_instance_valid(pl):
		return
	var to := pl.global_position - global_position
	to.y = 0
	var reach := 3.6 if _step < 2 else 4.2
	if to.length() < reach and _facing.dot(to.normalized()) > 0.0:
		pl.take_damage(atk * (1.0 if _step < 2 else 1.4), global_position, 4.0 if _step < 2 else 8.0)
	if _step == 2:
		Fx.shockwave(global_position + _facing * 2.0, 2.0, Color(1.0, 0.5, 0.2), 0.3)
		Fx.dust(global_position + _facing * 2.0, 10)

func _slam(pl: Player) -> void:
	Audio.sfx("slam")
	Audio.sfx("explosion", 0.1, -6.0)
	Fx.shockwave(global_position, 5.0, Color(1.0, 0.45, 0.15), 0.45)
	Fx.dust(global_position, 24)
	if pl.rig:
		pl.rig.shake(1.0)
	var to := pl.global_position - global_position
	to.y = 0
	if to.length() < 5.0 and not pl.is_airborne():
		pl.take_damage(atk * 1.6, global_position, 10.0, true)

func _line_warning(dir: Vector3, length: float) -> void:
	for i in 5:
		Fx.warning(global_position + dir * (2.0 + i * length / 5.0), 1.4, _wind(), Color(1.0, 0.3, 0.1))

func _ash_rain(pl: Player) -> void:
	# 4 colunas de cinzas caem perto do jogador, com aviso no chão
	for i in 4:
		var p := pl.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
		if i == 0:
			p = pl.global_position + Vector3(pl.velocity.x, 0, pl.velocity.z) * 0.6
		p.y = global_position.y
		_ash_column(p, 1.2 + i * 0.25)

func _ash_column(p: Vector3, delay: float) -> void:
	Fx.warning(p, 1.7, delay, Color(0.9, 0.4, 0.9))
	await get_tree().create_timer(delay, false).timeout
	if dead:
		return
	Fx.explosion(p + Vector3(0, 0.3, 0), 1.7, Color(0.75, 0.4, 0.95))
	Audio.sfx("explosion", 0.15, -10.0)
	var pl := _player()
	if pl and is_instance_valid(pl) and pl.global_position.distance_to(p) < 1.9:
		pl.take_damage(atk * 0.9, p, 5.0, true)

# ------------------------------------------------------------------ especial com cena
func _start_special() -> void:
	model.play("cast", 0.1, 0.7, true)
	Audio.sfx("roar")
	Fx.warning(global_position, 7.5, _wind(), Color(1.0, 0.2, 0.1))
	Fx.burst(global_position + Vector3(0, 2.0, 0), Color(1.0, 0.4, 0.15), 30, 3.0, 1.0, 1.4, 3.0)
	_boss_cinematic("SENTENÇA DAS CINZAS", "Varkun libera o poder do Núcleo roubado", Color(1.0, 0.4, 0.15), 1.4)

func _boss_cinematic(title: String, sub: String, color: Color, dur: float) -> void:
	var mode := Settings.attack_cinematics
	var pl := _player()
	if mode == 0 or pl == null or pl.cinematic_running:
		return
	pl.cinematic_running = true
	pl.invuln = maxf(pl.invuln, 0.3)
	Events.attack_cinematic.emit(title, sub, color, dur if mode == 2 else 0.7)
	if mode == 1:
		Engine.time_scale = 0.5
		await get_tree().create_timer(0.35, true, false, true).timeout
		Engine.time_scale = 1.0
		pl.cinematic_running = false
		return
	Engine.time_scale = 0.35
	if pl.rig:
		var f := _facing if _facing.length() > 0.1 else Vector3.FORWARD
		var side := f.cross(Vector3.UP).normalized()
		pl.rig.cinematic(global_position + f * 5.0 + side * 2.5 + Vector3(0, 1.6, 0), global_position + Vector3(0, 2.6, 0), dur * 0.5)
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0
	if pl and is_instance_valid(pl):
		if pl.rig:
			pl.rig.end_cinematic()
		pl.cinematic_running = false

func _fire_special(pl: Player) -> void:
	model.play("attack3", 0.05, 0.8, true)
	Audio.sfx("explosion")
	Audio.sfx("slam")
	if pl.rig:
		pl.rig.shake(1.6)
	Fx.explosion(global_position + Vector3(0, 0.5, 0), 3.0, Color(1.0, 0.4, 0.15))
	Fx.shockwave(global_position, 7.5, Color(1.0, 0.35, 0.1), 0.6)
	# anel de explosões em duas ondas
	for ring in 2:
		var r := 3.5 + ring * 3.0
		for i in 8:
			var a := TAU * i / 8.0 + ring * 0.4
			Fx.explosion(global_position + Vector3(cos(a) * r, 0.4, sin(a) * r), 1.2, Color(1.0, 0.55, 0.2))
	var to := pl.global_position - global_position
	to.y = 0
	if to.length() < 7.5:
		pl.take_damage(atk * 2.2, global_position, 12.0, true)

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
	speed *= 1.2
	atk *= 1.15
	_special_cd = 3.0
	_rain_cd = 2.0
	model.set_emission_tint(Color(1.0, 0.15, 0.05))
	Audio.sfx("roar")
	Fx.explosion(global_position + Vector3(0, 1.0, 0), 3.5, Color(0.9, 0.3, 1.0))
	var pl := _player()
	if pl and pl.rig:
		pl.rig.shake(1.2)
	Events.request_dialogue.emit("varkun_fase2", func(): pass)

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
	super._die()
	await get_tree().create_timer(1.2, true, false, true).timeout
	Engine.time_scale = 1.0
	Audio.music("music_templo")
	Events.toast.emit("Varkun foi derrotado!", "gold")
	if pl and is_instance_valid(pl):
		pl.victory()
	Events.boss_defeated.emit("varkun")
