## Inventário com limite de espaços, pilhas e equipamentos.
## Os dados ficam no perfil (profile.inventory / profile.equipment) para salvar direto.
class_name Inventory
extends RefCounted

const EQUIP_SLOTS := ["weapon", "armor", "accessory"]

var slots: Array = []          # [{ "id": String, "qty": int }]
var equipment: Dictionary = {} # slot -> item id ("" vazio)

func setup(p: Dictionary) -> void:
	slots = p.inventory
	equipment = p.equipment
	for s in EQUIP_SLOTS:
		if not equipment.has(s):
			equipment[s] = ""

func capacity() -> int:
	return int(Db.config.get("inventory_slots", 24))

func stack_max(id: String) -> int:
	var t := str(Db.item(id).get("type", ""))
	return int(Db.config.get("stack_max", 20)) if t in ["consumable", "quest", "material", "scroll"] else 1

func count(id: String) -> int:
	var n := 0
	for s in slots:
		if s.id == id:
			n += int(s.qty)
	return n

## Adiciona itens. Retorna quantos couberam (o resto não entra).
func add(id: String, qty: int = 1) -> int:
	if Db.item(id).is_empty() or qty <= 0:
		return 0
	var left := qty
	var mx := stack_max(id)
	for s in slots:
		if left <= 0:
			break
		if s.id == id and int(s.qty) < mx:
			var put := mini(left, mx - int(s.qty))
			s.qty = int(s.qty) + put
			left -= put
	while left > 0 and slots.size() < capacity():
		var put := mini(left, mx)
		slots.append({ "id": id, "qty": put })
		left -= put
	return qty - left

func remove(id: String, qty: int = 1) -> bool:
	if count(id) < qty or qty <= 0:
		return false
	var left := qty
	for i in range(slots.size() - 1, -1, -1):
		if slots[i].id != id:
			continue
		var take := mini(left, int(slots[i].qty))
		slots[i].qty = int(slots[i].qty) - take
		left -= take
		if int(slots[i].qty) <= 0:
			slots.remove_at(i)
		if left <= 0:
			break
	return true

func free_slots() -> int:
	return capacity() - slots.size()

func slot_for(id: String) -> String:
	match str(Db.item(id).get("type", "")):
		"weapon": return "weapon"
		"armor": return "armor"
		"accessory": return "accessory"
	return ""

## Equipa um item que está na mochila. O item equipado antes volta para a mochila.
func equip(id: String) -> Dictionary:
	var slot := slot_for(id)
	if slot == "":
		return { "ok": false, "msg": "Este item não pode ser equipado" }
	if count(id) <= 0:
		return { "ok": false, "msg": "Você não tem este item" }
	var old: String = equipment.get(slot, "")
	remove(id, 1)
	if old != "":
		add(old, 1)
	equipment[slot] = id
	return { "ok": true, "msg": "" }

func unequip(slot: String) -> Dictionary:
	var id: String = equipment.get(slot, "")
	if id == "":
		return { "ok": false, "msg": "Nada equipado" }
	if free_slots() <= 0:
		return { "ok": false, "msg": "Mochila cheia" }
	equipment[slot] = ""
	add(id, 1)
	return { "ok": true, "msg": "" }

## Soma dos bônus dos equipamentos.
func bonus() -> Dictionary:
	var b := { "atk": 0, "def": 0, "hp": 0, "chakra": 0, "crit": 0.0, "effects": {} }
	for slot in EQUIP_SLOTS:
		var id: String = equipment.get(slot, "")
		if id == "":
			continue
		var it := Db.item(id)
		for k in ["atk", "def", "hp", "chakra"]:
			b[k] += int(it.get(k, 0))
		b.crit += float(it.get("crit", 0.0))
		for e in it.get("effects", {}).keys():
			b.effects[e] = float(b.effects.get(e, 0.0)) + float(it.effects[e])
	return b
