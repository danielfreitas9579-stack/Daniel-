## Kaito, o protagonista: movimento em 8 direções relativo à câmera, corrida, pulo,
## esquiva, defesa, combo de 3 golpes e as 4 habilidades (com custo e recarga).
class_name Player
extends CharacterBody3D

enum S { NORMAL, ATTACK, DODGE, BLINK, CAST, HURT, BLOCK, DEAD }

const WALK := 3.0
const RUN := 6.4
const GRAVITY := 22.0
const JUMP := 7.6
const COMBO := [
	{ "anim": "attack1", "hit": 0.15, "dur": 0.40, "mult": 1.0, "range": 2.3, "arc": 0.25, "lunge": 3.0, "sfx": "slash" },
	{ "anim": "attack2", "hit": 0.14, "dur": 0.40, "mult": 1.15, "range": 2.4, "arc": 0.1, "lunge": 3.5, "sfx": "slash2" },
	{ "anim": "attack3", "hit": 0.30, "dur": 0.62, "mult": 1.7, "range": 2.9, "arc": -0.2, "lunge": 4.5, "sfx": "slash", "aoe": true },
]

var state := S.NORMAL
var model: CharModel
var rig: CameraRig
var facing := Vector3(0, 0, 1)
var cooldowns := { "skill1": 0.0, "skill2": 0.0, "skill3": 0.0, "special": 0.0, "dodge": 0.0, "secret": 0.0 }
var invuln := 0.0
var _t := 0.0                 # tempo no estado atual
var _combo := 0
var _combo_queued := false
var _hit_done := false
var _block_t := 0.0
var _cast_skill := ""
var _cast_fired := false
var _dodge_dir := Vector3.ZERO
var _was_on_floor := true
var _dust_t := 0.0
var _interact_target: Node = null
var _aura: MeshInstance3D
var _special_hold := -1.0     # >=0 enquanto o botão especial está segurado
var cinematic_running := false
var _step_t := 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 8 | 16
	floor_snap_length = 0.3
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	model = CharModel.new()
	add_child(model)
	model.setup("kaito", 0.014)
	model.play("idle")
	_make_aura()
	Game.player = self
	Events.player_died.connect(_on_died)
	Events.awakened.connect(_apply_form.bind(true))
	Events.level_up.connect(func(_lv, _n): Audio.bark("kaito_levelup", 1.0, true))
	_apply_form(false)

## Forma Desperta: brilho celeste no contorno e rastro leve de chakra (evolução visual).
var _form_trail: CPUParticles3D
func _apply_form(announce: bool) -> void:
	if not Game.has_flag("forma_desperta") or _form_trail:
		return
	model.set_emission_tint(Color(0.45, 0.9, 1.0))
	_form_trail = Fx.trail(self, Color(0.5, 0.9, 1.0), 0.6)
	_form_trail.amount = [6, 10, 16][Settings.quality]
	_form_trail.position.y = 1.0
	if announce:
		Fx.explosion(global_position + Vector3(0, 1.0, 0), 3.0, Color(0.5, 0.9, 1.0))
		Fx.pillar(global_position, Color(0.55, 0.9, 1.0), 16.0, 1.4, 1.2)
		Audio.sfx("pulse")
		Events.toast.emit("FORMA DESPERTA! Técnicas +15% de dano, mais chakra e recuperação mais rápida.", "gold")

func _make_aura() -> void:
	_aura = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.4, 2.4)
	_aura.mesh = pm
	var m := Visuals.ring(Color(0.35, 0.75, 1.0))
	m.set_shader_parameter("fill", 0.6)
	_aura.material_override = m
	_aura.position.y = 0.05
	_aura.visible = false
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aura)

func _physics_process(delta: float) -> void:
	for k in cooldowns.keys():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	invuln = maxf(0.0, invuln - delta)
	_t += delta
	var blocked := Game.ui_blocked > 0
	var input := Vector2.ZERO if blocked else Controls.move_vector()
	var wish := Vector3.ZERO
	if rig:
		wish = rig.flat_right() * input.x + rig.flat_forward() * (-input.y)
	var mag := clampf(input.length(), 0.0, 1.0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	match state:
		S.NORMAL, S.BLOCK:
			_state_free(delta, wish, mag, blocked)
		S.ATTACK:
			_state_attack(delta)
		S.DODGE:
			_state_dodge(delta)
		S.BLINK:
			_state_blink(delta)
		S.CAST:
			_state_cast(delta)
		S.HURT:
			velocity.x = move_toward(velocity.x, 0, 20 * delta)
			velocity.z = move_toward(velocity.z, 0, 20 * delta)
			if _t > 0.32:
				_set_state(S.NORMAL)
		S.DEAD:
			velocity.x = 0
			velocity.z = 0

	move_and_slide()
	# rotação suave do modelo
	if facing.length() > 0.01:
		var target_yaw := atan2(facing.x, facing.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, 1.0 - exp(-14.0 * delta))
	# poeira ao aterrissar / correr
	if is_on_floor() and not _was_on_floor:
		Fx.dust(global_position, 10)
		Audio.sfx("land")
	_was_on_floor = is_on_floor()
	# passos (na neve o som é outro)
	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hs > 1.5 and state == S.NORMAL:
		_step_t -= delta * hs
		if _step_t <= 0.0:
			_step_t = 2.6
			Audio.sfx("step_snow" if Game.current_map == "neve" else "step", 0.12, -14.0)
	if global_position.y < -30.0:
		global_position = get_parent().call("spawn_point", "salvo") if get_parent().has_method("spawn_point") else Vector3.ZERO
		velocity = Vector3.ZERO
	if not blocked:
		_check_interact()

# ------------------------------------------------------------------ estados
func _state_free(delta: float, wish: Vector3, mag: float, blocked: bool) -> void:
	var blocking := not blocked and Controls.held("block") and is_on_floor()
	if blocking and state != S.BLOCK:
		_set_state(S.BLOCK)
		_block_t = 0.0
		model.play("block", 0.08)
	elif not blocking and state == S.BLOCK:
		_set_state(S.NORMAL)
	_block_t += delta
	var spd := (WALK if mag < 0.62 else RUN) * float(Game.d.get("speed_mult", 1.0))
	if state == S.BLOCK:
		spd = WALK * 0.4
	var target := wish.normalized() * spd * minf(1.0, mag * 1.4) if mag > 0.08 else Vector3.ZERO
	var accel := 14.0 if is_on_floor() else 5.0
	velocity.x = lerpf(velocity.x, target.x, 1.0 - exp(-accel * delta))
	velocity.z = lerpf(velocity.z, target.z, 1.0 - exp(-accel * delta))
	if mag > 0.08 and state != S.BLOCK:
		facing = wish.normalized()
	if blocked:
		Controls.consume("attack")
		if state != S.BLOCK:
			model.play("idle")
		return
	if is_on_floor() and state != S.BLOCK:
		var hs := Vector2(velocity.x, velocity.z).length()
		if hs < 0.4:
			model.play("idle")
		elif hs < 4.0:
			model.play("walk", 0.15, clampf(hs / 2.6, 0.7, 1.5))
		else:
			model.play("run", 0.15, clampf(hs / 6.0, 0.8, 1.4))
			_dust_t -= delta
			if _dust_t <= 0:
				_dust_t = 0.28
				Fx.dust(global_position, 3)
	elif not is_on_floor():
		model.play("jump", 0.12)
	# ações
	if Controls.consume("jump") and is_on_floor() and state != S.BLOCK:
		velocity.y = JUMP
		Audio.sfx("jump")
		Fx.dust(global_position, 6)
	if Controls.consume("attack"):
		_start_attack(0)
	elif Controls.consume("dodge"):
		_start_dodge(wish if mag > 0.1 else facing)
	elif Controls.consume("skill1"):
		_try_skill("lamina_vento", "skill1")
	elif Controls.consume("skill2"):
		_try_skill("esfera_chakra", "skill2")
	elif Controls.consume("skill3"):
		_try_skill("lanca_celeste", "skill3")
	elif Controls.consume("special"):
		_special_hold = 0.0
	# segurar o especial com chakra cheio = técnica secreta
	if _special_hold >= 0.0:
		_special_hold += delta
		var can_secret: bool = Game.skill_level("ceu_partido") > 0 and Game.chakra >= float(Game.d.max_chakra) - 0.5 and cooldowns.get("secret", 0.0) <= 0.0
		_aura.visible = can_secret
		if can_secret and _special_hold > 0.0 and _special_hold - delta <= 0.0:
			Audio.sfx("charge", 0.0, -4.0)
		if can_secret and _special_hold >= 0.55:
			_special_hold = -1.0
			_try_secret()
		elif not Controls.held("special"):
			_special_hold = -1.0
			_aura.visible = false
			_try_skill("pulso_celeste", "special")
	if Controls.consume("interact") and _interact_target:
		_interact_target.call("interact")

func _set_state(s: S) -> void:
	state = s
	_t = 0.0

# ------------------------------------------------------------------ combo
func _start_attack(i: int) -> void:
	_combo = i
	_combo_queued = false
	Audio.bark(["kaito_atk1", "kaito_atk2", "kaito_atk3"][i % 3], 0.3 if i < 2 else 0.6)
	_hit_done = false
	_set_state(S.ATTACK)
	var step: Dictionary = COMBO[i]
	var tgt := _auto_target(4.5)
	if tgt:
		var dir := (tgt.global_position - global_position)
		dir.y = 0
		facing = dir.normalized()
	model.play(step.anim, 0.06, float(Game.d.get("atk_speed", 1.0)) * 1.1, true)
	velocity.x = facing.x * float(step.lunge)
	velocity.z = facing.z * float(step.lunge)

func _state_attack(delta: float) -> void:
	var step: Dictionary = COMBO[_combo]
	var spd := float(Game.d.get("atk_speed", 1.0))
	var t := _t * spd
	velocity.x = move_toward(velocity.x, 0, 18 * delta)
	velocity.z = move_toward(velocity.z, 0, 18 * delta)
	if Controls.consume("attack"):
		_combo_queued = true
	if Controls.consume("dodge"):
		_start_dodge(facing)
		return
	if not _hit_done and t >= float(step.hit):
		_hit_done = true
		Audio.sfx(step.sfx)
		_melee_hit(step)
	if t >= float(step.dur):
		if _combo_queued and _combo < COMBO.size() - 1:
			_start_attack(_combo + 1)
		else:
			_set_state(S.NORMAL)

func _melee_hit(step: Dictionary) -> void:
	var hit_any := false
	for e in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or not e.has_method("take_hit"):
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist > float(step.range) + float(e.get("radius") if e.get("radius") != null else 0.4):
			continue
		if not step.get("aoe", false) and dist > 0.5 and facing.dot(to.normalized()) < float(step.arc):
			continue
		var crit := randf() < float(Game.d.get("crit", 0.08))
		var dmg := float(Game.d.atk) * float(step.mult) * randf_range(0.9, 1.1) * (1.8 if crit else 1.0)
		e.take_hit(dmg, crit, global_position, 3.0 if step.get("aoe", false) else 1.5)
		hit_any = true
		if float(Game.d.get("lifesteal", 0.0)) > 0.0:
			Game.heal(dmg * float(Game.d.lifesteal))
	if hit_any:
		_hitstop(0.045)
		if rig:
			rig.shake(0.5 if step.get("aoe", false) else 0.25)
	Fx.slash_arc(global_position + Vector3(0, 1.0, 0) + facing * 0.7, atan2(facing.x, facing.z), Color(0.7, 0.85, 1.0), 1.3 if not step.get("aoe", false) else 2.0, 0.18)
	if step.get("aoe", false):
		Fx.shockwave(global_position + facing * 1.2, 2.2, Color(0.6, 0.8, 1.0), 0.3)
		Fx.dust(global_position + facing * 1.2, 10)

func _hitstop(sec: float) -> void:
	if cinematic_running:
		return
	Engine.time_scale = 0.08
	await get_tree().create_timer(sec, true, false, true).timeout
	if not cinematic_running:
		Engine.time_scale = 1.0

func _auto_target(max_d: float) -> Node3D:
	var best: Node3D = null
	var bd := max_d
	for e in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or e.get("dead") == true:
			continue
		var dd: float = (e as Node3D).global_position.distance_to(global_position)
		if dd < bd:
			bd = dd
			best = e
	return best

# ------------------------------------------------------------------ esquiva
func _start_dodge(dir: Vector3) -> void:
	if cooldowns.dodge > 0.0 or not is_on_floor():
		return
	dir.y = 0
	_dodge_dir = dir.normalized() if dir.length() > 0.1 else facing
	facing = _dodge_dir
	Events.dodged.emit()
	# Passo Relâmpago (se aprendido e houver chakra)
	if Game.skill_level("passo_relampago") > 0 and Game.chakra >= float(Db.abilities.passo_relampago.cost):
		Game.use_chakra(float(Db.abilities.passo_relampago.cost))
		cooldowns.dodge = float(Db.abilities.passo_relampago.cooldown)
		Events.skill_used.emit("passo_relampago")
		_set_state(S.BLINK)
		invuln = 0.35
		Audio.sfx("blink")
		_blink_hits.clear()
		_blink_start = global_position
		model.play("dodge", 0.04, 2.0, true)
		return
	cooldowns.dodge = 0.55
	invuln = 0.32
	_set_state(S.DODGE)
	model.play("dodge", 0.05, 1.3, true)
	Audio.sfx("dodge")
	Fx.dust(global_position, 6)

func _state_dodge(_delta: float) -> void:
	var spd := lerpf(10.0, 2.0, clampf(_t / 0.4, 0, 1))
	velocity.x = _dodge_dir.x * spd
	velocity.z = _dodge_dir.z * spd
	if _t > 0.42:
		_set_state(S.NORMAL)

var _blink_hits: Array = []
var _blink_start := Vector3.ZERO
func _state_blink(_delta: float) -> void:
	velocity.x = _dodge_dir.x * 30.0
	velocity.z = _dodge_dir.z * 30.0
	velocity.y = 0
	if int(_t * 60) % 2 == 0:
		Fx.afterimage(global_position, model.rotation.y, Color(0.5, 0.85, 1.0))
	# fere inimigos atravessados
	for e in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or _blink_hits.has(e) or not e.has_method("take_hit"):
			continue
		if (e as Node3D).global_position.distance_to(global_position) < 2.4:
			_blink_hits.append(e)
			var dmg := float(Game.d.atk) * Game.skill_power("passo_relampago")
			e.take_hit(dmg, randf() < 0.35, global_position, 3.0)
			Fx.lightning(global_position + Vector3(0, 1.0, 0), (e as Node3D).global_position + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0))
	if _t > 0.2:
		velocity.x *= 0.1
		velocity.z *= 0.1
		Fx.lightning(_blink_start + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.0, 0), Color(0.55, 0.85, 1.0), 8)
		Fx.explosion(global_position + Vector3(0, 0.6, 0), 1.6, Color(0.5, 0.85, 1.0))
		Audio.sfx("hit", 0.1, -4.0)
		if not _blink_hits.is_empty():
			_hitstop(0.06)
			if rig:
				rig.shake(0.6)
		# dano elétrico em área no ponto de chegada
		for e in get_tree().get_nodes_in_group("damageable"):
			if is_instance_valid(e) and e.has_method("take_hit") and not _blink_hits.has(e) and (e as Node3D).global_position.distance_to(global_position) < 2.6:
				e.take_hit(float(Game.d.atk) * Game.skill_power("passo_relampago") * 0.6, false, global_position, 3.0)
		_set_state(S.NORMAL)

# ------------------------------------------------------------------ habilidades
func _try_skill(id: String, slot: String) -> void:
	var a: Dictionary = Db.abilities.get(id, {})
	if Game.skill_level(id) <= 0:
		Events.toast.emit("Você ainda não aprendeu esta técnica.", "red")
		Audio.sfx("error")
		return
	if cooldowns[slot] > 0.0:
		return
	if not Game.use_chakra(float(a.cost)):
		Events.toast.emit("Chakra insuficiente!", "red")
		Audio.sfx("error")
		return
	cooldowns[slot] = float(a.cooldown)
	_cast_skill = id
	_cast_fired = false
	_set_state(S.CAST)
	var tgt := _auto_target(16.0)
	if tgt:
		var dir := tgt.global_position - global_position
		dir.y = 0
		facing = dir.normalized()
	_aura.visible = true
	model.play("special" if id == "pulso_celeste" else "cast", 0.06, 1.4, true)
	Audio.bark("kaito_" + id, 1.0, true)
	Events.skill_used.emit(id)
	if id == "pulso_celeste":
		_attack_cinematic("PULSO CELESTE", "Técnica rara de Kaito", Color(0.45, 0.8, 1.0), 1.1)
	Fx.burst(global_position + Vector3(0, 0.3, 0), Color(0.4, 0.8, 1.0), 14, 3.0, 0.5, 1.0, 3.0)

func _state_cast(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0, 20 * delta)
	velocity.z = move_toward(velocity.z, 0, 20 * delta)
	var fire_t := 0.22
	var end_t := 0.45
	if _cast_skill == "pulso_celeste":
		fire_t = 0.5; end_t = 0.85
	elif _cast_skill == "ceu_partido":
		fire_t = 0.62; end_t = 1.0
	if cinematic_running and _t >= fire_t - 0.02:
		return  # espera a cena terminar para disparar
	if _cast_skill == "ceu_partido" and not _cast_fired and _t > 0.3:
		Fx.burst(global_position + Vector3(0, 1.6, 0), Color(1.0, 0.95, 0.7), 4, 2.0, 0.3)
	if not _cast_fired and _t >= fire_t:
		_cast_fired = true
		_fire_skill(_cast_skill)
	if _t >= end_t:
		_aura.visible = false
		_set_state(S.NORMAL)

func _fire_skill(id: String) -> void:
	var dmg := float(Game.d.atk) * Game.skill_power(id)
	var origin := global_position + Vector3(0, 1.0, 0) + facing * 0.6
	match id:
		"ceu_partido":
			_fire_secret(dmg)
		"lamina_vento":
			Audio.sfx("wind")
			Audio.sfx("slash2", 0.1, -4.0)
			Fx.slash_arc(global_position + Vector3(0, 1.0, 0) + facing * 0.8, atan2(facing.x, facing.z), Color(0.55, 1.0, 0.85), 1.8, 0.25)
			if rig:
				rig.shake(0.3)
			# nível 3+: três lâminas em leque
			var angles := [0.0] if Game.skill_level(id) < 3 else [-0.3, 0.0, 0.3]
			for a in angles:
				Projectile.spawn(get_parent(), "wind", origin, facing.rotated(Vector3.UP, a), dmg, self)
		"esfera_chakra":
			Audio.sfx("orb")
			Fx.burst(origin, Color(0.4, 0.7, 1.0), 20, 4.0, 0.4, 1.3, 0.0)
			Projectile.spawn(get_parent(), "orb", origin, facing, dmg, self, _auto_target(20.0))
		"pulso_celeste":
			_pulse_waves(dmg)
		"lanca_celeste":
			Audio.sfx("lance")
			_celestial_lance(dmg, origin)

## Lança Celeste: feixe que perfura tudo em linha reta (16 m) e explode no fim.
func _celestial_lance(dmg: float, origin: Vector3) -> void:
	var length := 16.0
	var end := origin + facing * length
	# para na primeira parede
	var q := PhysicsRayQueryParameters3D.create(origin, end, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		end = hit.position
		length = origin.distance_to(end)
	Audio.sfx("orb", 0.05, -2.0)
	Audio.sfx("wind", 0.1, -6.0)
	Fx.beam(origin, end, Color(0.55, 0.85, 1.0), 0.7, 0.45)
	Fx.beam(origin, end, Color(0.95, 0.98, 1.0), 0.25, 0.3)
	Fx.burst(origin, Color(0.6, 0.9, 1.0), 16, 4.0, 0.3)
	Fx.explosion(end, 1.8, Color(0.5, 0.85, 1.0))
	if rig:
		rig.shake(0.6)
	var any := false
	for e in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or not e.has_method("take_hit"):
			continue
		var to: Vector3 = (e as Node3D).global_position + Vector3(0, 1.0, 0) - origin
		var along := to.dot(facing)
		var side := (to - facing * along)
		side.y = 0
		if along > -0.5 and along < length + 1.0 and side.length() < 1.4:
			any = true
			e.take_hit(dmg, randf() < 0.3, global_position, 5.0)
		elif (e as Node3D).global_position.distance_to(end) < 2.2:
			e.take_hit(dmg * 0.6, false, end, 5.0)
	if any:
		_hitstop(0.06)

## Pulso Celeste: pilar de luz + três ondas que lançam os inimigos para o alto.
func _pulse_waves(dmg: float) -> void:
	var center := global_position
	Audio.sfx("pulse")
	Audio.sfx("explosion", 0.0, -3.0)
	Fx.pillar(center, Color(0.5, 0.85, 1.0), 14.0, 1.2, 0.7)
	Fx.explosion(center + Vector3(0, 0.8, 0), 1.8, Color(0.45, 0.8, 1.0))
	Fx.burst(center + Vector3(0, 1.0, 0), Color(0.7, 0.95, 1.0), 60, 9.0, 0.9, 1.6, 2.0)
	if rig:
		rig.shake(1.3)
	var hit: Array = []
	for wave in 3:
		var r := 3.5 + wave * 2.5
		Fx.shockwave(center, r, Color(0.6, 0.9, 1.0) if wave != 1 else Color(0.75, 0.6, 1.0), 0.5)
		for i in 8:
			var a := TAU * i / 8.0 + wave * 0.3
			Fx.burst(center + Vector3(cos(a) * r, 0.3, sin(a) * r), Color(0.6, 0.9, 1.0), 6, 3.0, 0.4)
		for e in get_tree().get_nodes_in_group("damageable"):
			if is_instance_valid(e) and e.has_method("take_hit") and not hit.has(e) and (e as Node3D).global_position.distance_to(center) < r + 0.5:
				hit.append(e)
				e.take_hit(dmg * (1.0 - wave * 0.15), randf() < 0.35, center, 9.0)
		if wave == 0 and not hit.is_empty():
			_hitstop(0.08)
		await get_tree().create_timer(0.14, false).timeout

# ------------------------------------------------------------------ técnica secreta e cenas de ataque
func _try_secret() -> void:
	Game.use_chakra(Game.chakra)  # usa todo o chakra
	cooldowns["secret"] = float(Db.abilities.ceu_partido.cooldown)
	_cast_skill = "ceu_partido"
	_cast_fired = false
	_set_state(S.CAST)
	var tgt := _auto_target(14.0)
	if tgt:
		var dir := tgt.global_position - global_position
		dir.y = 0
		facing = dir.normalized()
	_aura.visible = true
	model.play("attack3", 0.05, 0.9, true)
	Events.skill_used.emit("ceu_partido")
	Audio.sfx("secret")
	Audio.bark("kaito_ceu_partido", 1.0, true)
	_attack_cinematic("LÂMINA DO CÉU PARTIDO", "Técnica secreta", Color(1.0, 0.85, 0.45), 1.6)

func _fire_secret(dmg: float) -> void:
	Audio.sfx("slash2")
	Audio.sfx("explosion")
	if rig:
		rig.shake(1.4)
	# corte gigante: meia-lua dourada enorme, feixe no chão e explosões em sequência
	var yaw := atan2(facing.x, facing.z)
	Fx.slash_arc(global_position + Vector3(0, 1.2, 0) + facing * 2.0, yaw, Color(1.0, 0.85, 0.45), 6.0, 0.5)
	Fx.slash_arc(global_position + Vector3(0, 1.0, 0) + facing * 3.0, yaw, Color(0.6, 0.9, 1.0), 4.5, 0.45)
	Fx.beam(global_position + facing * 1.5 + Vector3(0, 0.3, 0), global_position + facing * 13.0 + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.45), 0.8, 0.6)
	_hitstop(0.12)
	for i in 6:
		var p := global_position + facing * (1.5 + i * 2.1)
		if i > 0:
			Fx.explosion(p + Vector3(0, 0.4, 0), 1.1 + i * 0.15, Color(1.0, 0.85, 0.45) if i % 2 == 0 else Color(0.5, 0.85, 1.0))
		if i % 2 == 1:
			Fx.pillar(p, Color(1.0, 0.85, 0.45), 9.0, 0.6, 0.6)
	Fx.shockwave(global_position, 6.0, Color(1.0, 0.9, 0.6), 0.6)
	for e in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or not e.has_method("take_hit"):
			continue
		var to: Vector3 = (e as Node3D).global_position - global_position
		to.y = 0
		var along := to.dot(facing)
		var side := (to - facing * along).length()
		if along > -1.0 and along < 13.5 and side < 3.2:
			e.take_hit(dmg, true, global_position, 8.0)

## Cena cinematográfica curta para golpes especiais. Respeita a opção do jogador.
func _attack_cinematic(title: String, subtitle: String, color: Color, dur: float) -> void:
	var mode := Settings.attack_cinematics
	if mode == 0 or cinematic_running:
		return
	cinematic_running = true
	invuln = maxf(invuln, dur + 0.6)
	Events.attack_cinematic.emit(title, subtitle, color, dur if mode == 2 else 0.7)
	if mode == 1:
		Engine.time_scale = 0.4
		await get_tree().create_timer(0.35, true, false, true).timeout
		Engine.time_scale = 1.0
		cinematic_running = false
		return
	Engine.time_scale = 0.25
	if rig:
		var side := facing.cross(Vector3.UP).normalized()
		var front := global_position + facing * 2.4 + side * 1.1 + Vector3(0, 1.25, 0)
		rig.cinematic(front, global_position + Vector3(0, 1.1, 0), dur * 0.45)
	Fx.burst(global_position + Vector3(0, 1.0, 0), color, 26, 3.5, 0.9, 1.3, 2.0)
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0
	if rig:
		rig.end_cinematic()
	cinematic_running = false

# ------------------------------------------------------------------ dano
## Chamado por inimigos. Retorna o dano realmente recebido.
func take_damage(raw: float, from_pos: Vector3, knock := 3.0, unblockable := false) -> float:
	if state == S.DEAD or Game.ui_blocked > 0:
		return 0.0
	if invuln > 0.0:
		Fx.number(global_position + Vector3(0, 2, 0), "ESQUIVOU", Color(0.6, 0.9, 1.0))
		return 0.0
	var to_att := from_pos - global_position
	to_att.y = 0
	if state == S.BLOCK and not unblockable and facing.dot(to_att.normalized()) > 0.1:
		if _block_t < 0.25:
			Fx.number(global_position + Vector3(0, 2, 0), "DEFESA PERFEITA!", Color(1.0, 0.9, 0.4), true)
			Fx.hit(global_position + Vector3(0, 1.2, 0) + to_att.normalized() * 0.6, true)
			Audio.sfx("block")
			return 0.0
		raw *= 0.3
		Audio.sfx("block")
		Fx.hit(global_position + Vector3(0, 1.2, 0) + to_att.normalized() * 0.6)
		velocity += -to_att.normalized() * knock * 0.4
	else:
		_set_state(S.HURT)
		model.play("hurt", 0.05, 1.2, true)
		velocity += -to_att.normalized() * knock
		_aura.visible = false
		Audio.sfx("hurt")
		Audio.bark("kaito_hurt", 0.35)
	invuln = 0.3
	model.flash()
	var dealt := Game.damage_player(raw)
	Fx.number(global_position + Vector3(0, 2, 0), str(int(dealt)), Color(1.0, 0.45, 0.5))
	if rig:
		rig.shake(0.6)
	return dealt

func is_airborne() -> bool:
	return not is_on_floor()

func _on_died() -> void:
	_set_state(S.DEAD)
	_aura.visible = false
	model.play("death", 0.1, 1.0, true)

func revive() -> void:
	_set_state(S.NORMAL)
	model.play("idle")
	invuln = 1.5

func victory() -> void:
	model.play("victory", 0.1, 1.0, true)
	Audio.bark("kaito_vitoria", 1.0, true)

# ------------------------------------------------------------------ interação
func _check_interact() -> void:
	var best: Node = null
	var bd := 2.4
	for n in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(n) or not (n is Node3D) or not n.visible:
			continue
		var dd: float = (n as Node3D).global_position.distance_to(global_position)
		if dd < bd:
			bd = dd
			best = n
	if best != _interact_target:
		_interact_target = best
		Events.interact_hint.emit(str(best.call("prompt")) if best else "")
