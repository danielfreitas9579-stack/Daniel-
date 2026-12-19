## Item coletável no mapa (ervas, pergaminhos). Coletado uma vez (salvo).
## cond: se definido, o item só aparece quando a condição é verdadeira (ex.: missão ativa).
class_name Pickup
extends Node3D

var pickup_id := ""
var item := ""
var cond := Callable()
var _mesh: MeshInstance3D

func _ready() -> void:
	var it := Db.item(item)
	var col := Db.rarity_color(str(it.get("rarity", "comum")))
	if item == "erva_lunar":
		col = Color(0.6, 1.0, 0.85)
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 8
	sm.rings = 4
	_mesh.mesh = sm
	_mesh.material_override = Visuals.toon(col, col * 0.9, 0.5)
	_mesh.position.y = 0.6
	add_child(_mesh)
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.55
	hm.height = 1.1
	halo.mesh = hm
	var em := Visuals.energy(col, 0.7)
	em.set_shader_parameter("fade", 0.3)
	halo.material_override = em
	halo.position.y = 0.6
	add_child(halo)
	Events.quests_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	var show := not Game.has_flag("item_" + pickup_id) and (not cond.is_valid() or bool(cond.call()))
	visible = show
	if show:
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")

func _process(delta: float) -> void:
	if visible:
		_mesh.position.y = 0.6 + sin(Time.get_ticks_msec() * 0.003) * 0.12
		_mesh.rotation.y += delta * 2.0

func prompt() -> String:
	return "Pegar " + Db.item_name(item)

func interact() -> void:
	if Game.has_flag("item_" + pickup_id):
		return
	if Game.give_item(item, 1) <= 0:
		return
	Game.set_flag("item_" + pickup_id)
	Audio.sfx("pickup")
	Fx.burst(global_position + Vector3(0, 0.6, 0), Color(0.7, 1.0, 0.9), 14, 3.0, 0.5)
	Events.toast.emit("Coletado: " + Db.item_name(item), "info")
	_refresh()
