## Armadilha de espinhos do templo: brilha vermelho antes de subir. Pular por cima evita.
class_name SpikeTrap
extends Node3D

const CYCLE := 3.0
var offset := 0.0
var _spikes: Node3D
var _plate_mat: ShaderMaterial
var _hit := false

func _ready() -> void:
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.08, 2.4)
	plate.mesh = bm
	_plate_mat = Visuals.toon(Color(0.3, 0.27, 0.33), Color.BLACK, 0.1, 0.0, true)
	plate.material_override = _plate_mat
	plate.position.y = 0.04
	add_child(plate)
	_spikes = Node3D.new()
	add_child(_spikes)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.12
	cm.height = 0.8
	cm.radial_segments = 5
	cm.rings = 1
	var mat := Visuals.toon(Color(0.75, 0.78, 0.85), Color.BLACK, 0.4)
	for x in 4:
		for z in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = cm
			mi.material_override = mat
			mi.position = Vector3(-0.9 + x * 0.6, 0.4, -0.9 + z * 0.6)
			_spikes.add_child(mi)
	_spikes.position.y = -0.85

func _process(_delta: float) -> void:
	var t := fmod(Time.get_ticks_msec() / 1000.0 + offset, CYCLE)
	var warn := t > 1.4 and t < 2.0
	var up := t >= 2.0 and t < 2.8
	_plate_mat.set_shader_parameter("emission", Color(0.9, 0.15, 0.1) * (0.6 + 0.4 * sin(t * 30.0)) if warn else Color.BLACK)
	_spikes.position.y = lerpf(_spikes.position.y, 0.0 if up else -0.85, 0.35)
	if not up:
		_hit = false
		return
	var pl := Game.player as Player
	if _hit or pl == null:
		return
	var d := pl.global_position - global_position
	if absf(d.x) < 1.25 and absf(d.z) < 1.25 and pl.global_position.y < global_position.y + 0.6:
		_hit = true
		pl.take_damage(18.0 + 3.0 * float(Game.profile.level), global_position, 5.0, true)
