## Boneco de treino: recebe golpes (missão 1), balança e mostra o dano. Não dá XP.
class_name TrainingDummy
extends StaticBody3D

var radius := 0.45
var dead := false
var _mesh: Node3D
var _cd := 0.0

func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 16
	var cs := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_mesh = Node3D.new()
	add_child(_mesh)
	var wood := Visuals.toon(Color(0.55, 0.38, 0.24), Color.BLACK, 0.1, 0.012)
	var straw := Visuals.toon(Color(0.86, 0.72, 0.42), Color.BLACK, 0.2, 0.012)
	_part(CylinderMesh.new(), wood, Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12))
	_part(CylinderMesh.new(), straw, Vector3(0, 1.2, 0), Vector3(0.36, 0.8, 0.36))
	_part(SphereMesh.new(), straw, Vector3(0, 1.8, 0), Vector3(0.28, 0.32, 0.28))
	_part(CylinderMesh.new(), wood, Vector3(0, 1.35, 0), Vector3(0.07, 1.1, 0.07)).rotation.z = PI * 0.5
	_part(BoxMesh.new(), Visuals.toon(Color(0.2, 0.3, 0.6), Color.BLACK, 0.1), Vector3(0, 1.82, 0.0), Vector3(0.6, 0.1, 0.6))

func _part(m: PrimitiveMesh, mat: Material, pos: Vector3, sc: Vector3) -> MeshInstance3D:
	if m is CylinderMesh:
		(m as CylinderMesh).top_radius = 1.0
		(m as CylinderMesh).bottom_radius = 1.0
		(m as CylinderMesh).height = 1.0
		(m as CylinderMesh).radial_segments = 8
	elif m is SphereMesh:
		(m as SphereMesh).radius = 1.0
		(m as SphereMesh).height = 2.0
		(m as SphereMesh).radial_segments = 8
		(m as SphereMesh).rings = 4
	elif m is BoxMesh:
		(m as BoxMesh).size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = sc
	_mesh.add_child(mi)
	return mi

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	_mesh.rotation.x = lerpf(_mesh.rotation.x, 0.0, 1.0 - exp(-6.0 * delta))
	_mesh.rotation.z = lerpf(_mesh.rotation.z, 0.0, 1.0 - exp(-6.0 * delta))

func take_hit(dmg: float, crit: bool, from_pos: Vector3, _knock := 1.5) -> void:
	var away := global_position - from_pos
	away.y = 0
	away = away.normalized()
	_mesh.rotation.x = away.z * 0.35
	_mesh.rotation.z = -away.x * 0.35
	Fx.hit(global_position + Vector3(0, 1.3, 0), crit)
	Fx.number(global_position + Vector3(0, 2.2, 0), ("%d!" % int(dmg)) if crit else str(int(dmg)), Color(1.0, 0.85, 0.3) if crit else Color.WHITE, crit)
	Audio.sfx("hit", 0.1, -4.0)
	if _cd <= 0.0:
		_cd = 0.15
		Events.dummy_hit.emit()
