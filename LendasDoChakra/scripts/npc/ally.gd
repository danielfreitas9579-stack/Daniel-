## Aliado que acompanha o protagonista (ex.: Isuzu, arqueira do Clã Hayari).
## Segue o jogador, mira no inimigo mais próximo e dispara flechas de chakra.
## Não recebe dano (os inimigos miram no jogador), então nunca atrapalha a luta.
class_name Ally
extends CharacterBody3D

var ally_id := "isuzu"
var model: CharModel
var _cd := 1.0
var _bark_cd := 20.0
var _facing := Vector3.FORWARD
const RANGE := 15.0

func setup(id: String, model_name: String) -> Ally:
	ally_id = id
	model = CharModel.new()
	add_child(model)
	model.setup(model_name, 0.014)
	model.play("idle")
	return self

func _ready() -> void:
	add_to_group("allies")
	collision_layer = 0          # não bloqueia o jogador nem a câmera
	collision_mask = 1 | 16
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.5
	col.shape = cap
	col.position.y = 0.75
	add_child(col)
	var l := Label3D.new()
	l.text = str(Db.speakers.get(ally_id, {}).get("name", ally_id))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 30
	l.pixel_size = 0.006
	l.outline_size = 8
	l.modulate = Color(1.0, 0.75, 0.45)
	l.position.y = 2.1
	add_child(l)

func _physics_process(delta: float) -> void:
	var pl := Game.player as Player
	if pl == null or not is_instance_valid(pl):
		return
	velocity.y = velocity.y - 22.0 * delta if not is_on_floor() else -0.5
	var to_pl := pl.global_position - global_position
	to_pl.y = 0
	var d := to_pl.length()
	# lugar preferido: ao lado do jogador (nunca entre ele e a câmera)
	var side := pl.facing.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var spot := pl.global_position + side * 2.6 + pl.facing * 0.8
	var to_spot := spot - global_position
	to_spot.y = 0
	# muito longe (troca de mapa, queda, teleporte): reaparece ao lado do jogador
	if d > 22.0:
		global_position = spot + Vector3(0, 0.3, 0)
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.4), 14, 2.0, 0.5)
		return
	var target := _target()
	_cd -= delta
	if Game.ui_blocked > 0:
		_halt(delta)
		model.play("idle")
	elif target and _cd <= 0.0:
		_shoot(target)
	elif to_spot.length() > 1.2:
		var spd := clampf(to_spot.length() * 1.8, 3.0, 9.5)
		var dir := to_spot.normalized()
		velocity.x = lerpf(velocity.x, dir.x * spd, 1.0 - exp(-8.0 * delta))
		velocity.z = lerpf(velocity.z, dir.z * spd, 1.0 - exp(-8.0 * delta))
		_facing = dir
		model.play("run" if spd > 5.0 else "walk", 0.15, clampf(spd / 4.5, 0.8, 1.5))
	else:
		_halt(delta)
		if target:
			var tv: Vector3 = target.global_position - global_position
			tv.y = 0
			if tv.length() > 0.1:
				_facing = tv.normalized()
		model.play("idle")
	move_and_slide()
	model.rotation.y = lerp_angle(model.rotation.y, atan2(_facing.x, _facing.z), 1.0 - exp(-10.0 * delta))
	_bark_cd -= delta

func _halt(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0, 1.0 - exp(-12.0 * delta))
	velocity.z = lerpf(velocity.z, 0, 1.0 - exp(-12.0 * delta))

func _target() -> Node3D:
	var best: Node3D = null
	var bd := RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var dd: float = e.global_position.distance_to(global_position)
		if dd < bd:
			bd = dd
			best = e
	return best

func _shoot(target: Node3D) -> void:
	_cd = randf_range(1.3, 1.8)
	var origin := global_position + Vector3(0, 1.3, 0)
	var aim := target.global_position + Vector3(0, 1.0, 0) - origin
	_facing = Vector3(aim.x, 0, aim.z).normalized()
	model.play("attack2", 0.05, 1.2, true)
	Audio.sfx("arrow", 0.1, -6.0)
	var p := Projectile.spawn(get_parent(), "arrow", origin, aim, float(Game.d.atk) * 0.55, self)
	p.from_player = true           # a flecha dela fere os inimigos
	if _bark_cd <= 0.0 and randf() < 0.3:
		_bark_cd = 25.0
		var k := randi() % 3
		Fx.number(global_position + Vector3(0, 2.5, 0), ["Te cubro, Kaito!", "Na mira!", "Fica atrás de mim!"][k], Color(1.0, 0.75, 0.45))
		Audio.bark("isuzu_tiro%d" % (k + 1), 1.0)
