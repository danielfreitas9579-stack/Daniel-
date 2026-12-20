## Estado do jogo: perfil do jogador, vida/chakra atuais, inventário, missões e regras.
## É o ÚNICO lugar que altera XP, moedas, atributos, habilidades e recompensas.
extends Node

var profile: Dictionary = {}
var inv := Inventory.new()
var quests := QuestManager.new()
var d: Dictionary = {}            # valores derivados (Stats.derive)
var hp := 100.0
var chakra := 50.0
var playing := false
var in_combat_lock := 0           # >0 enquanto há chefe/emboscada (bloqueia anúncios futuros etc.)
var ui_blocked := 0               # >0 durante diálogos/cenas (pausa controles)
var player: Node3D = null         # registrado pelo jogador
var current_map := ""
var pending_spawn := ""
var _autosave_t := 0.0
var load_source := ""
var _pending_after: Dictionary = {}   # cena -> o que fazer quando ela terminar

const SKILLS := ["lamina_vento", "esfera_chakra", "passo_relampago", "pulso_celeste", "lanca_celeste", "ceu_partido"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.marker_reached.connect(_on_marker_reached)
	Events.map_entered.connect(_on_map_entered)
	Events.skill_used.connect(func(id): _progress_type("use_skill", id))
	Events.dodged.connect(func(): _progress_type("dodge", ""))
	Events.dummy_hit.connect(func(): _progress_type("train", ""))
	Events.boss_defeated.connect(func(id): _progress_type("boss", id))
	Events.cutscene_finished.connect(_on_cutscene_done)
	Events.inventory_changed.connect(_refresh_collect)

# ------------------------------------------------------------------ perfil
func new_profile() -> Dictionary:
	var st: Dictionary = Db.config.get("start", {})
	return {
		"name": "Kaito",
		"level": int(st.get("level", 1)), "xp": int(st.get("xp", 0)), "coins": int(st.get("coins", 100)),
		"points": 0,
		"attrs": { "forca": 0, "defesa": 0, "vida": 0, "chakra": 0, "velocidade": 0 },
		"skills": { "lamina_vento": 1, "esfera_chakra": 0, "passo_relampago": 0, "pulso_celeste": 0, "lanca_celeste": 0, "ceu_partido": 0 },
		"inventory": [{ "id": "pocao_vida", "qty": 2 }],
		"equipment": { "weapon": "katana_treino", "armor": "", "accessory": "" },
		"quests": { "active": {}, "done": [] },
		"chapter": 1,
		"flags": {},
		"location": { "map": "vila", "pos": [] },
		"time": 9.0,
		"hp": -1, "chakra": -1,
		"stats": { "kills": 0, "deaths": 0, "playtime": 0.0, "discovered": ["vila"] },
	}

func start_new_game() -> void:
	SaveSystem.delete_all()
	profile = new_profile()
	_bind()
	hp = d.max_hp
	chakra = d.max_chakra
	current_map = "vila"
	pending_spawn = "inicio"
	playing = true
	quests.start("m1")
	save_game("novo jogo")

func continue_game() -> bool:
	var r := SaveSystem.load_data()
	if r.is_empty():
		return false
	profile = _sanitize(r.data)
	load_source = r.source
	_bind()
	hp = clampf(float(profile.get("hp", -1)), 1.0, d.max_hp) if float(profile.get("hp", -1)) > 0 else float(d.max_hp)
	chakra = clampf(float(profile.get("chakra", -1)), 0.0, d.max_chakra) if float(profile.get("chakra", -1)) >= 0 else float(d.max_chakra)
	current_map = str(profile.location.get("map", "vila"))
	if not current_map in ["vila", "bosque", "templo"]:
		current_map = "vila"
	pending_spawn = "salvo"
	playing = true
	if quests.state.active.is_empty() and not quests.is_done("m5"):
		_ensure_main_quest()
	if r.source != "main":
		toast_later("Save principal danificado: progresso recuperado da cópia de segurança.", "red")
	return true

func _bind() -> void:
	inv.setup(profile)
	quests.setup(profile)
	recalc()

## Corrige tipos e limites de um perfil carregado.
func _sanitize(raw: Dictionary) -> Dictionary:
	var p := new_profile()
	p.name = str(raw.get("name", "Kaito")).substr(0, 16)
	p.level = clampi(int(raw.get("level", 1)), 1, Stats.max_level())
	p.xp = clampi(int(raw.get("xp", 0)), 0, maxi(0, Stats.xp_to_next(p.level) - 1))
	p.coins = clampi(int(raw.get("coins", 0)), 0, 99999999)
	p.points = clampi(int(raw.get("points", 0)), 0, 100000)
	var ra: Dictionary = raw.get("attrs", {}) if typeof(raw.get("attrs")) == TYPE_DICTIONARY else {}
	for k in Stats.ATTRS:
		p.attrs[k] = clampi(int(ra.get(k, 0)), 0, 100000)
	if Stats.repair(p):
		toast_later("Atributos inválidos no save: pontos devolvidos.", "red")
	var rs: Dictionary = raw.get("skills", {}) if typeof(raw.get("skills")) == TYPE_DICTIONARY else {}
	for s in SKILLS:
		var mx := int(Db.abilities.get(s, {}).get("max_level", 5))
		p.skills[s] = clampi(int(rs.get(s, p.skills[s])), 0, mx)
	p.inventory = []
	if typeof(raw.get("inventory")) == TYPE_ARRAY:
		for s in raw.inventory:
			if typeof(s) == TYPE_DICTIONARY and Db.items.has(str(s.get("id", ""))) and int(s.get("qty", 0)) > 0:
				p.inventory.append({ "id": str(s.id), "qty": mini(int(s.qty), 99) })
	var re: Dictionary = raw.get("equipment", {}) if typeof(raw.get("equipment")) == TYPE_DICTIONARY else {}
	for slot in Inventory.EQUIP_SLOTS:
		var id := str(re.get(slot, ""))
		p.equipment[slot] = id if (id == "" or Db.items.has(id)) else ""
	var rq: Dictionary = raw.get("quests", {}) if typeof(raw.get("quests")) == TYPE_DICTIONARY else {}
	p.quests = { "active": {}, "done": [] }
	if typeof(rq.get("done")) == TYPE_ARRAY:
		for q in rq.done:
			if Db.quests.has(str(q)) and not p.quests.done.has(str(q)):
				p.quests.done.append(str(q))
	if typeof(rq.get("active")) == TYPE_DICTIONARY:
		for q in rq.active.keys():
			var a: Variant = rq.active[q]
			if Db.quests.has(q) and typeof(a) == TYPE_DICTIONARY and not p.quests.done.has(q):
				p.quests.active[q] = { "stage": maxi(0, int(a.get("stage", 0))), "progress": maxi(0, int(a.get("progress", 0))) }
	p.chapter = clampi(int(raw.get("chapter", 1)), 1, 10)
	p.flags = raw.get("flags", {}) if typeof(raw.get("flags")) == TYPE_DICTIONARY else {}
	var loc: Variant = raw.get("location", {})
	if typeof(loc) == TYPE_DICTIONARY:
		p.location.map = str(loc.get("map", "vila"))
		if typeof(loc.get("pos")) == TYPE_ARRAY and loc.pos.size() == 3:
			p.location.pos = [float(loc.pos[0]), float(loc.pos[1]), float(loc.pos[2])]
	p.time = fposmod(float(raw.get("time", 9.0)), 24.0)
	p.hp = float(raw.get("hp", -1))
	p.chakra = float(raw.get("chakra", -1))
	var rst: Variant = raw.get("stats", {})
	if typeof(rst) == TYPE_DICTIONARY:
		p.stats.kills = maxi(0, int(rst.get("kills", 0)))
		p.stats.deaths = maxi(0, int(rst.get("deaths", 0)))
		p.stats.playtime = maxf(0.0, float(rst.get("playtime", 0.0)))
		if typeof(rst.get("discovered")) == TYPE_ARRAY:
			for x in rst.discovered:
				p.stats.discovered.append(str(x))
	return p

func _ensure_main_quest() -> void:
	# saves antigos: garante que a próxima missão principal esteja ativa
	for id in Db.quests.keys():
		if Db.quests[id].get("type", "") != "main" or quests.is_done(id):
			continue
		if quests.is_active(id):
			return
		if quests.requirements_met(id):
			quests.start(id)
			return

# ------------------------------------------------------------------ salvar
func save_game(reason: String = "") -> bool:
	if not playing:
		return false
	profile.hp = hp
	profile.chakra = chakra
	profile.location.map = current_map
	if is_instance_valid(player) and player.is_inside_tree():
		var p: Vector3 = player.global_position
		profile.location.pos = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	var ok := SaveSystem.save_data(profile)
	if not ok:
		Events.toast.emit("Não foi possível salvar: " + SaveSystem.last_error, "red")
	return ok

func _process(delta: float) -> void:
	if not playing or get_tree().paused:
		return
	profile.stats.playtime += delta
	if not has_flag("noite_forcada"):
		profile.time = fposmod(float(profile.time) + delta / 40.0, 24.0)  # 1 hora = 40 s
	# regeneração
	if chakra < d.max_chakra:
		chakra = minf(d.max_chakra, chakra + d.chakra_regen * delta)
		Events.vitals_changed.emit()
	_autosave_t += delta
	if _autosave_t >= float(Db.config.get("autosave_seconds", 60)):
		_autosave_t = 0.0
		save_game("automático")

func _notification(what: int) -> void:
	# celular: salva quando o app vai para segundo plano ou fecha
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_game("saindo")

# ------------------------------------------------------------------ progressão
func recalc() -> void:
	d = Stats.derive(profile, inv.bonus())
	hp = minf(hp, d.max_hp)
	chakra = minf(chakra, d.max_chakra)
	Events.stats_changed.emit()
	Events.vitals_changed.emit()

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var levels := Stats.add_xp(profile, amount)
	if levels > 0:
		recalc()
		hp = d.max_hp
		chakra = d.max_chakra
		Events.level_up.emit(profile.level, levels)
		save_game("nível")
	Events.stats_changed.emit()
	Events.vitals_changed.emit()

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	profile.coins = mini(99999999, int(profile.coins) + amount)
	Events.stats_changed.emit()

func spend_coins(amount: int) -> bool:
	if amount <= 0 or int(profile.coins) < amount:
		return false
	profile.coins = int(profile.coins) - amount
	Events.stats_changed.emit()
	return true

func allocate(alloc: Dictionary) -> Dictionary:
	var old_max: float = d.max_hp
	var r := Stats.allocate(profile, alloc)
	if r.ok:
		recalc()
		hp = minf(d.max_hp, hp + maxf(0.0, d.max_hp - old_max))
		save_game("atributos")
	return r

func has_flag(f: String) -> bool:
	return bool(profile.get("flags", {}).get(f, false))

func set_flag(f: String, v: bool = true) -> void:
	profile.flags[f] = v
	if f == "forma_desperta":
		recalc()
		Events.awakened.emit()

## Recompensa por descobrir uma região (uma única vez).
func discover(area_id: String, title: String) -> void:
	if profile.stats.discovered.has(area_id):
		return
	profile.stats.discovered.append(area_id)
	var rw: Dictionary = Db.config.get("discover_reward", {})
	add_xp(int(rw.get("xp", 20)))
	add_coins(int(rw.get("coins", 10)))
	Events.area_discovered.emit(title)

# ------------------------------------------------------------------ vida / dano
func damage_player(raw: float) -> float:
	var dmg := maxf(1.0, raw * d.dmg_taken_mult)
	hp = maxf(0.0, hp - dmg)
	Events.vitals_changed.emit()
	if hp <= 0.0:
		profile.stats.deaths += 1
		Events.player_died.emit()
	return dmg

func heal(amount: float) -> void:
	hp = minf(d.max_hp, hp + amount)
	Events.vitals_changed.emit()

func use_chakra(cost: float) -> bool:
	if chakra < cost:
		return false
	chakra -= cost
	Events.vitals_changed.emit()
	return true

# ------------------------------------------------------------------ habilidades
func skill_level(id: String) -> int:
	return int(profile.skills.get(id, 0))

func skill_power(id: String) -> float:
	var a: Dictionary = Db.abilities.get(id, {})
	var lv := maxi(1, skill_level(id))
	return (float(a.get("power", 1.0)) + float(a.get("power_per_level", 0.0)) * (lv - 1)) * float(d.get("skill_dmg", 1.0))

func unlock_skill(id: String) -> void:
	if skill_level(id) == 0 and Db.abilities.has(id):
		profile.skills[id] = 1
		Events.toast.emit("Nova habilidade: " + str(Db.abilities[id].name) + "!", "blue")
		Events.stats_changed.emit()

func upgrade_cost(id: String) -> int:
	return int(Db.abilities.get(id, {}).get("upgrade_cost", 100)) * skill_level(id)

## Melhora uma habilidade com moedas ou com um Pergaminho de Habilidade.
func upgrade_skill(id: String, use_scroll: bool = false) -> Dictionary:
	if not Db.abilities.has(id):
		return { "ok": false, "msg": "Habilidade inválida" }
	var lv := skill_level(id)
	if lv <= 0:
		return { "ok": false, "msg": "Habilidade ainda não aprendida" }
	if lv >= int(Db.abilities[id].get("max_level", 5)):
		return { "ok": false, "msg": "Nível máximo" }
	if lv >= int(profile.level):
		return { "ok": false, "msg": "Suba de nível para melhorar (precisa Nv %d)" % (lv + 1) }
	if use_scroll:
		if not inv.remove("pergaminho_habilidade", 1):
			return { "ok": false, "msg": "Sem Pergaminho de Habilidade" }
		Events.inventory_changed.emit()
	elif not spend_coins(upgrade_cost(id)):
		return { "ok": false, "msg": "Moedas insuficientes" }
	profile.skills[id] = lv + 1
	Events.stats_changed.emit()
	save_game("habilidade")
	return { "ok": true, "msg": "" }

# ------------------------------------------------------------------ itens
func give_item(id: String, qty: int = 1) -> int:
	var n := inv.add(id, qty)
	if n < qty:
		Events.toast.emit("Mochila cheia: %s não coube." % Db.item_name(id), "red")
	if n > 0:
		Events.inventory_changed.emit()
	return n

func use_item(id: String) -> Dictionary:
	var it := Db.item(id)
	if it.is_empty() or inv.count(id) <= 0:
		return { "ok": false, "msg": "Item indisponível" }
	if it.type != "consumable":
		return { "ok": false, "msg": "Este item não pode ser usado assim" }
	if it.has("heal_hp") or it.has("heal_hp_pct"):
		if hp >= d.max_hp:
			return { "ok": false, "msg": "Vida já está cheia" }
		heal(float(it.get("heal_hp", 0)) + float(it.get("heal_hp_pct", 0.0)) * d.max_hp)
	if it.has("heal_chakra"):
		chakra = minf(d.max_chakra, chakra + float(it.heal_chakra))
		Events.vitals_changed.emit()
	inv.remove(id, 1)
	Events.inventory_changed.emit()
	return { "ok": true, "msg": "" }

func equip(id: String) -> Dictionary:
	var r := inv.equip(id)
	if r.ok:
		recalc()
		Events.inventory_changed.emit()
	return r

func unequip(slot: String) -> Dictionary:
	var r := inv.unequip(slot)
	if r.ok:
		recalc()
		Events.inventory_changed.emit()
	return r

func buy(id: String) -> Dictionary:
	var it := Db.item(id)
	var price := int(it.get("price", 0))
	if it.is_empty() or price <= 0:
		return { "ok": false, "msg": "Item não está à venda" }
	if inv.free_slots() <= 0 and (inv.count(id) == 0 or inv.stack_max(id) == 1):
		return { "ok": false, "msg": "Mochila cheia" }
	if not spend_coins(price):
		return { "ok": false, "msg": "Moedas insuficientes" }
	give_item(id, 1)
	return { "ok": true, "msg": "" }

func sell_price(id: String) -> int:
	return int(int(Db.item(id).get("price", 0)) / 2)

func sell(id: String) -> Dictionary:
	var it := Db.item(id)
	if it.get("type", "") == "quest":
		return { "ok": false, "msg": "Itens de missão não podem ser vendidos" }
	var price := sell_price(id)
	if price <= 0 or not inv.remove(id, 1):
		return { "ok": false, "msg": "Não é possível vender" }
	add_coins(price)
	Events.inventory_changed.emit()
	return { "ok": true, "msg": "" }

## Saque de inimigos e baús.
func roll_drops(drops: Array) -> Array:
	var got: Array = []
	for dr in drops:
		if randf() < float(dr.get("chance", 0.0)):
			if give_item(str(dr.item), 1) > 0:
				got.append(str(dr.item))
	return got

# ------------------------------------------------------------------ missões
func tracked_objective() -> Dictionary:
	if profile.is_empty():
		return {}
	var id := quests.tracked()
	if id == "":
		return {}
	var o := quests.objective(id)
	return { "quest": id, "title": quests.data(id).get("title", ""), "objective": o, "progress": quests.progress(id) }

func _progress_type(type: String, target: String, amount: int = 1) -> void:
	for id in quests.state.active.keys().duplicate():
		var o := quests.objective(id)
		if o.get("type", "") != type:
			continue
		var t := str(o.get("target", ""))
		if t != "" and t != "any" and t != target:
			continue
		if quests.add_progress(id, amount):
			_advance(id)
		else:
			Events.objective_changed.emit()

func _on_enemy_killed(type_id: String, map_id: String, tag: String) -> void:
	profile.stats.kills += 1
	for id in quests.state.active.keys().duplicate():
		var o := quests.objective(id)
		if o.get("type", "") != "kill":
			continue
		var t := str(o.get("target", "any"))
		if t != "any" and t != type_id:
			continue
		if o.has("map") and str(o.map) != map_id:
			continue
		if o.has("tag") and str(o.tag) != tag:
			continue
		if quests.add_progress(id):
			_advance(id)
		else:
			Events.objective_changed.emit()

func _on_marker_reached(marker: String) -> void:
	for id in quests.state.active.keys().duplicate():
		var o := quests.objective(id)
		if o.get("type", "") == "reach" and str(o.get("target", "")) == marker:
			if o.has("dialogue"):
				Events.request_dialogue.emit(str(o.dialogue), func(): _advance(id))
			else:
				_advance(id)

func _on_map_entered(map_id: String) -> void:
	current_map = map_id
	_progress_type("reach_map", map_id)
	_refresh_collect()

func _refresh_collect() -> void:
	for id in quests.state.active.keys().duplicate():
		var o := quests.objective(id)
		if o.get("type", "") == "collect":
			var have := inv.count(str(o.target))
			quests.state.active[id].progress = mini(have, int(o.get("count", 1)))
			if have >= int(o.get("count", 1)):
				_advance(id)
	Events.objective_changed.emit()

## O objetivo atual foi concluído: vai para o próximo ou finaliza a missão.
func _advance(id: String) -> void:
	if not quests.is_active(id):
		return
	if quests.next_stage(id):
		_finish_quest(id)
		return
	_on_stage_started(id)
	Events.objective_changed.emit()
	Events.quests_changed.emit()
	save_game("objetivo")

func _on_stage_started(id: String) -> void:
	var o := quests.objective(id)
	match str(o.get("type", "")):
		"cutscene":
			Events.request_cutscene.emit(str(o.target))
		"collect":
			_refresh_collect.call_deferred()
		"reach_map":
			if current_map == str(o.target):
				_advance.call_deferred(id)

## Conversa com NPC: decide o diálogo e o que acontece depois.
func npc_interaction(npc_id: String) -> Dictionary:
	# 1) objetivo "fale com" ativo
	for id in quests.state.active.keys():
		var o := quests.objective(id)
		if o.get("type", "") == "talk" and str(o.get("target", "")) == npc_id:
			var objs: Array = quests.data(id).objectives
			var is_last: bool = int(quests.state.active[id].stage) == objs.size() - 1
			var dlg := str(o.get("dialogue", quests.data(id).get("end_dialogue", "") if is_last else ""))
			return { "dialogue": dlg, "after": func():
				if o.get("consume", false):
					var prev: Dictionary = objs[int(quests.state.active[id].stage) - 1]
					if prev.get("type", "") == "collect":
						inv.remove(str(prev.target), int(prev.get("count", 1)))
						Events.inventory_changed.emit()
				Events.npc_talked.emit(npc_id)
				_advance(id) }
	# 2) missão disponível com este NPC
	for id in Db.quests.keys():
		var q: Dictionary = Db.quests[id]
		if str(q.get("giver", "")) == npc_id and not q.get("auto_start", false) and quests.can_start(id):
			return { "dialogue": str(q.get("start_dialogue", "")), "after": func():
				quests.start(id)
				Events.toast.emit("Nova missão: " + str(q.title), "blue")
				_on_stage_started(id)
				Events.quests_changed.emit()
				Events.objective_changed.emit()
				save_game("missão") }
	return {}

func _finish_quest(id: String) -> void:
	var q := quests.data(id)
	quests.complete(id)
	var after := func():
		var rw: Dictionary = q.get("rewards", {})
		add_coins(int(rw.get("coins", 0)))
		for it in rw.get("items", {}).keys():
			give_item(it, int(rw.items[it]))
		if rw.has("unlock"):
			unlock_skill(str(rw.unlock))
		if rw.has("unlock2"):
			unlock_skill(str(rw.unlock2))
		if rw.has("flag"):
			set_flag(str(rw.flag))
		Events.toast.emit("Missão concluída: %s  (+%d XP, +%d moedas)" % [q.title, int(rw.get("xp", 0)), int(rw.get("coins", 0))], "gold")
		add_xp(int(rw.get("xp", 0)))
		if q.get("night", false):
			set_flag("noite_forcada", false)
			profile.time = 8.0
		var nxt := str(q.get("next", ""))
		if nxt != "" and quests.start(nxt):
			_begin_quest(nxt)
		if q.has("chapter_end"):
			profile.chapter = int(q.chapter_end) + 1
			Events.chapter_completed.emit(int(q.chapter_end))
		Events.quests_changed.emit()
		Events.objective_changed.emit()
		save_game("missão concluída")
	if q.has("end_cutscene"):
		var cid := str(q.end_cutscene)
		_pending_after[cid] = after
		Events.request_cutscene.emit(cid)
	elif q.has("end_dialogue") and q.get("objectives", [{}]).back().get("type", "") != "talk":
		Events.request_dialogue.emit(str(q.end_dialogue), after)
	else:
		after.call()

func _on_cutscene_done(id: String) -> void:
	if _pending_after.has(id):
		var cb: Callable = _pending_after[id]
		_pending_after.erase(id)
		cb.call()
	_progress_type("cutscene", id)

func toast_later(text: String, kind: String) -> void:
	_deferred_toast.call_deferred(text, kind)

func _deferred_toast(text: String, kind: String) -> void:
	Events.toast.emit(text, kind)

func _begin_quest(id: String) -> void:
	var q := quests.data(id)
	Events.toast.emit("Nova missão: " + str(q.title), "blue")
	if q.get("night", false):
		set_flag("noite_forcada", true)
		profile.time = 22.0
	if q.has("start_cutscene"):
		Events.request_cutscene.emit(str(q.start_cutscene))
	elif q.has("start_dialogue"):
		Events.request_dialogue.emit(str(q.start_dialogue), func(): pass)
	_on_stage_started(id)

## Inimigos extras que o mapa deve criar por causa de uma missão (ex.: ataque à vila).
func active_spawns(map_id: String) -> Array:
	var out: Array = []
	for id in quests.state.active.keys():
		var o := quests.objective(id)
		if o.has("spawn") and (not o.has("map") or str(o.map) == map_id):
			out.append({ "spawn": str(o.spawn), "remaining": int(o.get("count", 1)) - quests.progress(id) })
	return out

func is_night() -> bool:
	var t := float(profile.get("time", 12.0))
	return has_flag("noite_forcada") or t >= 19.0 or t < 5.5
