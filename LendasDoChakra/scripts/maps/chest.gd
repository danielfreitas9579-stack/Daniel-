## Baú: abre uma única vez (salvo no perfil) e dá moedas/itens.
class_name Chest
extends Node3D

var chest_id := ""
var reward: Dictionary = {}
var _lid: Node3D
var _glow: MeshInstance3D

func _ready() -> void:
	var opened := Game.has_flag("bau_" + chest_id)
	var wood := Visuals.toon(Color(0.5, 0.3, 0.18), Color.BLACK, 0.15, 0.012)
	var gold := Visuals.toon(Color(0.95, 0.75, 0.3), Color(0.3, 0.2, 0.05), 0.4)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.55, 0.65)
	base.mesh = bm
	base.material_override = wood
	base.position.y = 0.28
	add_child(base)
	var band := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(1.04, 0.1, 0.69)
	band.mesh = bb
	band.material_override = gold
	band.position.y = 0.45
	add_child(band)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.55, -0.32)
	add_child(_lid)
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.0, 0.22, 0.65)
	lid.mesh = lm
	lid.material_override = wood
	lid.position = Vector3(0, 0.11, 0.32)
	_lid.add_child(lid)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.0, 0.8, 0.65)
	cs.shape = bs
	cs.position.y = 0.4
	body.add_child(cs)
	add_child(body)
	if opened:
		_lid.rotation.x = -1.9
	else:
		add_to_group("interactable")
		_glow = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.9
		sm.height = 1.8
		_glow.mesh = sm
		var em := Visuals.energy(Color(1.0, 0.8, 0.35), 0.5)
		em.set_shader_parameter("fade", 0.35)
		_glow.material_override = em
		_glow.position.y = 0.5
		add_child(_glow)

func prompt() -> String:
	return "Abrir baú"

func interact() -> void:
	if Game.has_flag("bau_" + chest_id):
		return
	Game.set_flag("bau_" + chest_id)
	remove_from_group("interactable")
	if _glow:
		_glow.queue_free()
	Audio.sfx("chest")
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.4), 24, 4.0, 0.7)
	var parts: Array = []
	var coins := int(reward.get("coins", 0))
	if coins > 0:
		Game.add_coins(coins)
		parts.append("%d moedas" % coins)
		Audio.sfx("coin")
	for it in reward.get("items", {}).keys():
		var n := Game.give_item(str(it), int(reward.items[it]))
		if n > 0:
			parts.append("%s x%d" % [Db.item_name(str(it)), n])
	Events.toast.emit("Baú: " + ", ".join(parts), "gold")
	Game.save_game("baú")
