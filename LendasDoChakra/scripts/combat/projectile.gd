## Projéteis: Lâmina de Vento (atravessa), Esfera de Chakra (persegue e explode)
## e Flecha (inimigos). Colisão manual por distância (leve) + raio contra paredes.
class_name Projectile
extends Node3D

var kind := "wind"
var dir := Vector3.FORWARD
var speed := 18.0
var damage := 10.0
var life := 0.9
var owner_node: Node3D
var target: Node3D
var from_player := true
var _hit: Array = []
var _mesh: MeshInstance3D
var _mat: ShaderMaterial

static func spawn(parent: Node, k: String, pos: Vector3, direction: Vector3, dmg: float, owner: Node3D, tgt: Node3D = null) -> Projectile:
	var p := Projectile.new()
	p.kind = k
	p.dir = direction.normalized()
	p.damage = dmg
	p.owner_node = owner
	p.target = tgt
	p.from_player = owner != null and owner.is_in_group("player")
	parent.add_child(p)
	p.global_position = pos
	p._build()
	return p

func _build() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	match kind:
		"wind":
			speed = 20.0
			life = 0.75
			var tm := TorusMesh.new()
			tm.inner_radius = 0.75
			tm.outer_radius = 0.95
			tm.rings = 16
			tm.ring_segments = 6
			_mesh.mesh = tm
			_mesh.scale = Vector3(1.2, 0.35, 0.55)
			_mat = Visuals.energy(Color(0.55, 0.95, 0.85), 2.0)
		"orb":
			speed = 13.0
			life = 2.2
			var sm := SphereMesh.new()
			sm.radius = 0.32
			sm.height = 0.64
			sm.radial_segments = 14
			sm.rings = 7
			_mesh.mesh = sm
			_mat = Visuals.energy(Color(0.35, 0.65, 1.0), 2.6)
		"arrow":
			speed = 17.0
			life = 1.6
			var bm := BoxMesh.new()
			bm.size = Vector3(0.05, 0.05, 0.7)
			_mesh.mesh = bm
			_mat = Visuals.energy(Color(0.75, 0.45, 1.0), 1.8)
		"ash":
			speed = 11.0
			life = 2.0
			var sm2 := SphereMesh.new()
			sm2.radius = 0.4
			sm2.height = 0.8
			_mesh.mesh = sm2
			_mat = Visuals.energy(Color(1.0, 0.45, 0.15), 2.4)
	_mesh.material_override = _mat
	if absf(dir.dot(Vector3.UP)) < 0.98:
		look_at(global_position + dir, Vector3.UP)

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		if kind == "orb":
			_explode()
		queue_free()
		return
	if kind == "orb" and is_instance_valid(target) and target.get("dead") != true:
		var want := (target.global_position + Vector3(0, 1.0, 0) - global_position).normalized()
		dir = dir.slerp(want, clampf(4.0 * delta, 0, 1)).normalized()
	var step := dir * speed * delta
	# parede?
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	if space.intersect_ray(q):
		if kind == "orb":
			_explode()
		else:
			Fx.burst(global_position, Color(0.6, 0.9, 1.0), 6, 3.0, 0.3)
		queue_free()
		return
	global_position += step
	if step.length() > 0.001 and absf(dir.dot(Vector3.UP)) < 0.98:
		look_at(global_position + dir, Vector3.UP)
	if kind == "wind":
		_mesh.rotation.z += delta * 2.0
	if from_player:
		for e in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(e) or _hit.has(e) or not e.has_method("take_hit"):
				continue
			var r: float = 1.1 if kind == "wind" else 0.8
			if (e.global_position + Vector3(0, 1.0, 0)).distance_to(global_position) < r + float(e.get("radius") if e.get("radius") != null else 0.4):
				if kind == "orb":
					_explode()
					queue_free()
					return
				_hit.append(e)
				e.take_hit(damage, randf() < 0.15, global_position - dir, 2.5)
	else:
		var pl: Node3D = Game.player
		if is_instance_valid(pl) and (pl.global_position + Vector3(0, 1.0, 0)).distance_to(global_position) < 0.75:
			pl.call("take_damage", damage, global_position - dir * 2.0, 2.0)
			Fx.burst(global_position, Color(0.8, 0.5, 1.0), 8, 3.0, 0.3)
			queue_free()

func _explode() -> void:
	Audio.sfx("explosion")
	Fx.explosion(global_position, 1.6, Color(0.35, 0.65, 1.0))
	for e in get_tree().get_nodes_in_group("damageable"):
		if is_instance_valid(e) and e.has_method("take_hit") and (e as Node3D).global_position.distance_to(global_position) < 3.0:
			e.take_hit(damage, randf() < 0.2, global_position, 4.0)
