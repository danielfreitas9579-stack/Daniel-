## Missões: estado salvo em profile.quests = { active: {id: {stage, progress}}, done: [ids] }.
## O progresso só avança com eventos reais do jogo (inimigos derrotados, conversas,
## locais alcançados...). A recompensa é entregue uma única vez por missão.
class_name QuestManager
extends RefCounted

var state: Dictionary

func setup(p: Dictionary) -> void:
	state = p.quests
	if not state.has("active"):
		state.active = {}
	if not state.has("done"):
		state.done = []
	# descarta missões inexistentes (save antigo/alterado)
	for id in state.active.keys():
		if not Db.quests.has(id):
			state.active.erase(id)

func data(id: String) -> Dictionary:
	return Db.quests.get(id, {})

func is_done(id: String) -> bool:
	return state.done.has(id)

func is_active(id: String) -> bool:
	return state.active.has(id)

func requirements_met(id: String) -> bool:
	for r in data(id).get("requires", []):
		if not is_done(r):
			return false
	return true

func can_start(id: String) -> bool:
	return not data(id).is_empty() and not is_done(id) and not is_active(id) and requirements_met(id)

func start(id: String) -> bool:
	if not can_start(id):
		return false
	state.active[id] = { "stage": 0, "progress": 0 }
	return true

func objective(id: String) -> Dictionary:
	if not is_active(id):
		return {}
	var objs: Array = data(id).get("objectives", [])
	var st := int(state.active[id].stage)
	return objs[st] if st < objs.size() else {}

func progress(id: String) -> int:
	return int(state.active.get(id, {}).get("progress", 0))

## Avança o progresso do objetivo atual. Retorna true se o objetivo foi concluído.
func add_progress(id: String, amount: int = 1) -> bool:
	var o := objective(id)
	if o.is_empty():
		return false
	var need := int(o.get("count", 1))
	state.active[id].progress = mini(need, progress(id) + amount)
	return progress(id) >= need

## Passa para o próximo objetivo. Retorna true se a missão inteira terminou.
func next_stage(id: String) -> bool:
	state.active[id].stage = int(state.active[id].stage) + 1
	state.active[id].progress = 0
	return objective(id).is_empty()

func complete(id: String) -> void:
	state.active.erase(id)
	if not state.done.has(id):
		state.done.append(id)

## Missão principal ativa (para o objetivo do HUD).
func main_quest() -> String:
	for id in state.active.keys():
		if data(id).get("type", "") == "main":
			return id
	return ""

func tracked() -> String:
	var m := main_quest()
	if m != "":
		return m
	return state.active.keys()[0] if state.active.size() > 0 else ""
