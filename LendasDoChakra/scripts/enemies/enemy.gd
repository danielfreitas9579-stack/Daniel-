## Inimigo genérico com comportamentos próprios por tipo (dados em data/enemies.json):
##  thief   — Ladrão de Recursos: ataca rápido, ROUBA moedas e foge; devolve ao morrer
##  warrior — Guerreiro da Cinza: combo de 2 golpes e às vezes se defende
##  archer  — Arqueiro Sombrio: mantém distância, mira e atira flechas
##  ninja   — Ninja Renegado: circula o jogador, avança rápido e esquiva golpes
##  elite   — Guardião de Elite: lento, resistente, golpe pesado e impacto em área
class_name Enemy
extends CharacterBody3D

enum S { IDLE, CHASE, WINDUP, ATTACK, RECOVER, RETREAT, STRAFE, HURT, BLOCK, DODGE, DEAD, RETURN }

var type_id := "ladrao"
var data: Dictionary
var level := 1
var tag := ""
var map_id := ""
var max_hp := 50.0
var hp := 50.0
var atk := 8.0
var def := 0.0
var speed := 4.0
var radius := 0.4
var dead := false
var model: CharModel
var state := S.IDLE
var home := Vector3.ZERO
var _t := 0.0
var _think := 0.0
var _wander := Vector3.ZERO
var _atk_cd := 0.0
var _combo := 0
var _stolen := 0
var _strafe_dir := 1.0
var _hp_bar: MeshInstance3D
var _hp_mat: ShaderMaterial
var _name_lbl: Label3D
var _super_armor := false
var _knock := Vector3.ZERO
var _facing := Vector3.FORWARD

static func create(t: String, lvl: int, map: String, enemy_tag := "") -> Enemy:
	var e: Enemy = load("res://scripts/enemies/enemy.gd").new() if t != "varkun" else load("res://scripts/enemies/boss_varkun.gd").new()
	e.type_id = t
	e.level = lvl
	e.map_id = map
	e.tag = enemy_tag
	return e

func _ready() -> void:
	data = Db.enemies.get(type_id, {})
	add_to_group("enemies")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1 | 4 | 16
	var k := 1.0 + 0.18 * (level - 1)
	max_hp = float(data.get("hp", 50)) * k
	hp = max_hp
	atk = float(data.get("atk", 8)) * (1.0 + 0.12 * (level - 1))
	def = float(data.get("def", 0))
	speed = float(data.get("speed", 4.0))
	_super_armor = data.get("behavior", "") in ["elite", "boss"]
	var scale_k := 1.9 if type_id == "varkun" else (1.15 if type_id == "guardiao" else 1.0)
	radius = 0.4 * scale_k
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38 * scale_k
	cap.height = 1.6 * scale_k
	col.shape = cap
	col.position.y = 0.8 * scale_k
	add_child(col)
	model = CharModel.new()
	add_child(model)
	model.setup(str(data.get("model", type_id)), 0.014 if scale_k < 1.5 else 0.02)
	model.play("idle")
	home = global_position
	_build_bar(scale_k)
	_atk_cd = randf_range(0.5, 1.5)
	_strafe_dir = 1.0 if randf() < 0.5 else -1.0

func _build_bar(k: float) -> void:
	if type_id == "varkun":
		return
	_hp_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.11)
	_hp_bar.mesh = q
	_hp_mat = ShaderMaterial.new()
	_hp_mat.shader = load("res://assets/shaders/hpbar.gdshader")
	_hp_mat.set_shader_parameter("color", Color(1.0, 0.82, 0.3) if _super_armor else Color(1.0, 0.3, 0.4))
	_hp_bar.material_override = _hp_mat
	_hp_bar.position.y = 2.05 * k
	_hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar.visible = false
	add_child(_hp_bar)
	_name_lbl = Label3D.new()
	_name_lbl.text = "%s  Nv %d" % [data.get("name", type_id), level]
	_name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_lbl.no_depth_test = true
	_name_lbl.font_size = 34
	_name_lbl.pixel_size = 0.006
	_name_lbl.outline_size = 8
	_name_lbl.modulate = Color(1, 0.85, 0.85)
	_name_lbl.position.y = 2.25 * k
	_name_lbl.visible = false
	add_child(_name_lbl)

func _player() -> Player:
	return Game.player as Player

func _physics_process(delta: float) -> void:
	_t += delta
	_atk_cd = maxf(0.0, _atk_cd - delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	if dead:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
	var pl := _player()
	var to_pl := Vector3.ZERO
	var dist := 999.0
	var pl_ok := pl != null and is_instance_valid(pl) and pl.state != Player.S.DEAD and Game.ui_blocked == 0
	if pl_ok:
		to_pl = pl.global_position - global_position
		to_pl.y = 0
		dist = to_pl.length()
	var near := pl != null and is_instance_valid(pl) and pl.global_position.distance_to(global_position) < 22.0
	if _hp_bar:
		_hp_bar.visible = hp < max_hp and near
		_name_lbl.visible = (hp < max_hp or state in [S.CHASE, S.WINDUP, S.ATTACK, S.STRAFE]) and near
	_brain(delta, pl, to_pl, dist, pl_ok)
	# empurrão
	velocity.x += _knock.x
	velocity.z += _knock.z
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	move_and_slide()
	if _facing.length() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(_facing.x, _facing.z), 1.0 - exp(-10.0 * delta))

func _go(s: S) -> void:
	state = s
	_t = 0.0

func _move_towards(dir: Vector3, spd: float, delta: float) -> void:
	dir.y = 0
	var target := dir.normalized() * spd if dir.length() > 0.05 else Vector3.ZERO
	velocity.x = lerpf(velocity.x, target.x, 1.0 - exp(-10.0 * delta))
	velocity.z = lerpf(velocity.z, target.z, 1.0 - exp(-10.0 * delta))
	if target.length() > 0.1:
		_facing = target.normalized()
		var hs := Vector2(velocity.x, velocity.z).length()
		model.play("run" if hs > 3.6 else "walk", 0.15, clampf(hs / 4.0, 0.7, 1.4))

func _stop(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0, 1.0 - exp(-12.0 * delta))
	velocity.z = lerpf(velocity.z, 0, 1.0 - exp(-12.0 * delta))

func _face(v: Vector3) -> void:
	v.y = 0
	if v.length() > 0.01:
		_facing = v.normalized()

# ------------------------------------------------------------------ cérebro
func _brain(delta: float, pl: Player, to_pl: Vector3, dist: float, pl_ok: bool) -> void:
	var beh := str(data.get("behavior", "warrior"))
	var aggro := float(data.get("aggro", 14.0))
	var rng := float(data.get("attack_range", 1.8))
	match state:
		S.IDLE:
			_stop(delta)
			model.play("idle")
			_think -= delta
			if _think <= 0.0:
				_think = randf_range(2.0, 4.0)
				_wander = home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			if global_position.distance_to(_wander) > 0.8:
				_move_towards(_wander - global_position, speed * 0.35, delta)
			if pl_ok and dist < aggro:
				_go(S.CHASE)
		S.RETURN:
			_move_towards(home - global_position, speed, delta)
			hp = minf(max_hp, hp + max_hp * 0.3 * delta)
			if global_position.distance_to(home) < 1.5:
				_go(S.IDLE)
		S.CHASE:
			if not pl_ok or dist > aggro * 1.8 or global_position.distance_to(home) > 30.0:
				_go(S.RETURN)
				return
			match beh:
				"archer":
					if dist < 5.0:
						_go(S.RETREAT)
					elif dist > rng:
						_move_towards(to_pl, speed, delta)
					else:
						_stop(delta)
						_face(to_pl)
						model.play("idle")
						if _atk_cd <= 0.0:
							_go(S.WINDUP)
				"ninja":
					if dist > 5.0:
						_move_towards(to_pl, speed, delta)
					else:
						_go(S.STRAFE)
				_:
					if dist > rng:
						_move_towards(to_pl, speed, delta)
					else:
						_stop(delta)
						_face(to_pl)
						model.play("idle")
						if _atk_cd <= 0.0:
							_go(S.WINDUP)
		S.STRAFE:
			# ninja circula o jogador e avança quando a recarga acaba
			var side := to_pl.cross(Vector3.UP).normalized() * _strafe_dir
			_move_towards(side * 1.0 + to_pl.normalized() * (dist - 3.2) * 0.6, speed * 0.7, delta)
			_face(to_pl)
			if _atk_cd <= 0.0 and _t > 0.6:
				_go(S.WINDUP)
			elif dist > 7.0:
				_go(S.CHASE)
			if _t > 2.5:
				_strafe_dir *= -1.0
				_t = 0.0
		S.WINDUP:
			_stop(delta)
			_face(to_pl)
			var wind := _windup_time(beh)
			if _t < 0.05:
				model.flash(0.5)
				if beh == "archer":
					model.play("cast", 0.08, 0.8, true)
				elif beh == "elite" and dist < 4.5 and randf() < 0.4:
					_combo = 99  # golpe em área
					Fx.warning(global_position, 3.6, wind, Color(1.0, 0.35, 0.1))
					model.play("special", 0.08, 0.9, true)
				else:
					_combo = 0
					model.play("block", 0.1, 1.0, true)  # postura de preparo
			if _t >= wind:
				_go(S.ATTACK)
				_do_attack(beh, pl, to_pl, dist)
		S.ATTACK:
			velocity.x = move_toward(velocity.x, 0, 14 * delta)
			velocity.z = move_toward(velocity.z, 0, 14 * delta)
			if _t > 0.45:
				if beh == "warrior" and _combo == 0 and dist < rng + 0.8:
					_combo = 1
					_go(S.ATTACK)
					_do_attack(beh, pl, to_pl, dist)
				else:
					_atk_cd = float(data.get("attack_cd", 1.5)) * randf_range(0.85, 1.25)
					_go(S.RETREAT if beh in ["thief"] and _stolen > 0 and randf() < 0.7 else S.RECOVER)
		S.RECOVER:
			_stop(delta)
			if _t > 0.35:
				_go(S.CHASE)
		S.RETREAT:
			_move_towards(-to_pl, speed * 1.1, delta)
			if _t > (1.4 if beh == "thief" else 0.9) or dist > 9.0:
				_go(S.CHASE)
		S.HURT:
			_stop(delta)
			if _t > 0.35:
				_go(S.CHASE)
		S.BLOCK:
			_stop(delta)
			_face(to_pl)
			if _t > 0.8:
				_go(S.CHASE)
		S.DODGE:
			if _t > 0.35:
				_go(S.STRAFE if beh == "ninja" else S.CHASE)

func _windup_time(beh: String) -> float:
	match beh:
		"archer": return 0.75
		"elite": return 1.0 if _combo == 99 else 0.7
		"thief": return 0.3
		"ninja": return 0.25
	return 0.45

func _do_attack(beh: String, pl: Player, to_pl: Vector3, dist: float) -> void:
	if pl == null or not is_instance_valid(pl):
		return
	match beh:
		"archer":
			model.play("attack2", 0.05, 1.2, true)
			Audio.sfx("arrow")
			var aim := pl.global_position + pl.velocity * 0.35 + Vector3(0, 1.0, 0)
			Projectile.spawn(get_parent(), "arrow", global_position + Vector3(0, 1.3, 0), aim - (global_position + Vector3(0, 1.3, 0)), atk, self)
		"elite":
			if _combo == 99:
				Audio.sfx("slam")
				Fx.shockwave(global_position, 3.6, Color(1.0, 0.5, 0.2), 0.4)
				Fx.dust(global_position, 16)
				if dist < 3.8 and not pl.is_airborne():
					pl.take_damage(atk * 1.4, global_position, 7.0, true)
				_combo = 0
			else:
				model.play("attack1", 0.05, 0.9, true)
				_lunge(to_pl, 3.0)
				_melee(pl, atk * 1.2, float(data.attack_range) + 0.4, 5.0)
		"ninja":
			model.play("attack2", 0.04, 1.4, true)
			_lunge(to_pl, 11.0)
			_melee(pl, atk, float(data.attack_range) + 1.6, 3.0, 0.15)
		"thief":
			model.play("attack1", 0.04, 1.5, true)
			_lunge(to_pl, 5.0)
			var got: float = await _melee(pl, atk, float(data.attack_range) + 0.5, 2.0)
			if got > 0.0 and not dead:
				var take := mini(int(Game.profile.coins), randi_range(3, 7))
				if take > 0 and Game.spend_coins(take):
					_stolen += take
					Fx.number(pl.global_position + Vector3(0, 2.4, 0), "-%d moedas!" % take, Color(1.0, 0.8, 0.3))
		_:
			model.play("attack1" if _combo == 0 else "attack2", 0.05, 1.2, true)
			_lunge(to_pl, 3.5)
			_melee(pl, atk, float(data.attack_range) + 0.4, 3.0)

func _lunge(to_pl: Vector3, force: float) -> void:
	var d := to_pl.normalized()
	velocity.x = d.x * force
	velocity.z = d.z * force

## Golpe corpo a corpo com pequeno atraso (sincroniza com a animação).
func _melee(pl: Player, dmg: float, reach: float, knock: float, delay := 0.12) -> float:
	await get_tree().create_timer(delay, false).timeout
	if dead or not is_instance_valid(pl):
		return 0.0
	Audio.sfx("slash", 0.1, -4.0)
	var to := pl.global_position - global_position
	to.y = 0
	if to.length() <= reach and _facing.dot(to.normalized()) > 0.2:
		return pl.take_damage(dmg * randf_range(0.9, 1.1), global_position, knock)
	return 0.0

# ------------------------------------------------------------------ receber dano
func take_hit(dmg: float, crit: bool, from_pos: Vector3, knock := 1.5) -> void:
	if dead:
		return
	var beh := str(data.get("behavior", ""))
	var to_att := from_pos - global_position
	to_att.y = 0
	# ninja pode esquivar, guerreiro pode defender
	if beh == "ninja" and state in [S.STRAFE, S.CHASE] and randf() < 0.25:
		_go(S.DODGE)
		model.play("dodge", 0.05, 1.4, true)
		var side := to_att.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
		velocity.x = side.x * 9.0
		velocity.z = side.z * 9.0
		Fx.number(global_position + Vector3(0, 2.2, 0), "ESQUIVOU", Color(0.8, 0.8, 0.9))
		return
	if beh == "warrior" and state in [S.CHASE, S.RECOVER] and randf() < 0.22 and _facing.dot(to_att.normalized()) > 0.3:
		_go(S.BLOCK)
		model.play("block", 0.05, 1.0, true)
		dmg *= 0.25
		Audio.sfx("block")
		Fx.number(global_position + Vector3(0, 2.2, 0), "BLOQUEOU", Color(0.8, 0.8, 0.9))
	dmg = maxf(1.0, dmg * 100.0 / (100.0 + def * 4.0))
	hp -= dmg
	model.flash()
	Fx.hit(global_position + Vector3(0, 1.1, 0), crit)
	Fx.number(global_position + Vector3(0, 2.0, 0), ("%d!" % int(dmg)) if crit else str(int(dmg)), Color(1.0, 0.85, 0.3) if crit else Color.WHITE, crit)
	if _hp_mat:
		_hp_mat.set_shader_parameter("fill", clampf(hp / max_hp, 0, 1))
	_on_damaged()
	if hp <= 0.0:
		_die()
		return
	var away := -to_att.normalized()
	if not _super_armor and state != S.BLOCK:
		_knock = away * knock * 2.0
		if knock >= 6.0 and is_on_floor():
			velocity.y = minf(9.0, knock * 0.9)   # lançado para o alto
		if state != S.ATTACK or crit:
			_go(S.HURT)
			model.play("hurt", 0.05, 1.2, true)
	elif crit:
		_knock = away * knock * 0.6
	if state == S.IDLE or state == S.RETURN:
		_go(S.CHASE)

func _on_damaged() -> void:
	pass

func _die() -> void:
	dead = true
	hp = 0
	_go(S.DEAD)
	remove_from_group("damageable")
	collision_layer = 0
	if _hp_bar:
		_hp_bar.visible = false
		_name_lbl.visible = false
	model.play("death", 0.08, 1.0, true)
	Audio.sfx("enemy_die")
	Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.6, 0.5, 0.8), 18, 4.0, 0.6)
	_give_rewards()
	Events.enemy_killed.emit(type_id, map_id, tag)
	await get_tree().create_timer(1.8, false).timeout
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 1.5, 1.0)
	tw.tween_callback(queue_free)

func _give_rewards() -> void:
	var xp := int(float(data.get("xp", 10)) * (1.0 + 0.25 * (level - 1)))
	var c: Array = data.get("coins", [1, 3])
	var coins := randi_range(int(c[0]), int(c[1])) + _stolen
	Game.add_xp(xp)
	Game.add_coins(coins)
	Fx.number(global_position + Vector3(0, 2.6, 0), "+%d XP" % xp, Color(0.75, 0.55, 1.0))
	if coins > 0:
		Audio.sfx("coin", 0.05, -6.0)
	for it in Game.roll_drops(data.get("drops", [])):
		Events.toast.emit("Item obtido: " + Db.item_name(it), "info")
