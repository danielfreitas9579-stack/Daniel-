## Objetos interativos dos mapas: boneco de treino, baú, item coletável e armadilha.
class_name Props
extends RefCounted

static func dummy(map: MapBase, pos: Vector3) -> Node3D:
	var d := TrainingDummy.new()
	d.position = pos
	map.add_child(d)
	return d

static func chest(map: MapBase, id: String, pos: Vector3, rot_y: float, reward: Dictionary) -> Node3D:
	var c := Chest.new()
	c.chest_id = map.map_id + "_" + id
	c.reward = reward
	c.position = pos
	c.rotation.y = rot_y
	map.add_child(c)
	return c

static func pickup(map: MapBase, id: String, item: String, pos: Vector3, cond := Callable()) -> Node3D:
	var p := Pickup.new()
	p.pickup_id = map.map_id + "_" + id
	p.item = item
	p.cond = cond
	p.position = pos
	map.add_child(p)
	return p

static func trap(map: MapBase, pos: Vector3, offset := 0.0) -> Node3D:
	var t := SpikeTrap.new()
	t.position = pos
	t.offset = offset
	map.add_child(t)
	return t
