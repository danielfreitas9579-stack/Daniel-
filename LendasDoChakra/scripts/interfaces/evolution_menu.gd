## Menu de evolução: Atributos, Habilidades, Inventário, Equipamentos e Missões.
## Toda alteração passa pelo Game (que valida): a interface só pede.
class_name EvolutionMenu
extends Control

signal closed

const TABS := ["Atributos", "Habilidades", "Inventário", "Equipamentos", "Missões"]
var _tab := 0
var _content: Control
var _tab_btns: Array[Button] = []
var _pending: Dictionary = {}
var _sel_item := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiKit.theme()
	add_child(UiKit.dimmer(0.7))
	var p := UiKit.panel(Color(0.05, 0.05, 0.13, 0.97), Color(UiKit.VIOLET, 0.8))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 30
	p.offset_right = -30
	p.offset_top = 20
	p.offset_bottom = -20
	add_child(p)
	var v := UiKit.vbox(12)
	p.add_child(v)
	var top := UiKit.hbox(8)
	v.add_child(top)
	top.add_child(UiKit.title("EVOLUÇÃO", 30))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	for i in TABS.size():
		var b := UiKit.button(TABS[i], func(): _select(i), 0, 21)
		b.toggle_mode = true
		_tab_btns.append(b)
		top.add_child(b)
	top.add_child(UiKit.button("×", func(): close(), 56, 24))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_content = UiKit.vbox(10)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_content)
	Events.stats_changed.connect(_rebuild)
	Events.inventory_changed.connect(_rebuild)

func open(tab := "") -> void:
	_pending.clear()
	if tab != "" and TABS.has(tab):
		_tab = TABS.find(tab)
	elif int(Game.profile.points) > 0:
		_tab = 0
	_select(_tab)

func close() -> void:
	_pending.clear()
	closed.emit()

func _select(i: int) -> void:
	_tab = i
	for j in _tab_btns.size():
		_tab_btns[j].button_pressed = j == i
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree() or not visible:
		return
	for c in _content.get_children():
		c.queue_free()
	match _tab:
		0: _attrs()
		1: _skills()
		2: _inventory()
		3: _equipment()
		4: _quests()

func _row() -> HBoxContainer:
	var h := UiKit.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	_content.add_child(h)
	return h

func _card(border := UiKit.LINE) -> VBoxContainer:
	var p := UiKit.panel(Color(0.08, 0.08, 0.18, 0.9), Color(border, 0.6))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(p)
	var v := UiKit.vbox(4)
	p.add_child(v)
	return v

# ------------------------------------------------------------------ atributos
func _attrs() -> void:
	var used := 0
	for k in _pending:
		used += int(_pending[k])
	var free := int(Game.profile.points) - used
	var head := _row()
	head.add_child(UiKit.label("Pontos disponíveis: ", 26))
	head.add_child(UiKit.label(str(free), 30, UiKit.GOLD if free > 0 else UiKit.DIM, UiKit.font_title))
	head.add_child(UiKit.label("   (5 pontos por nível)", 20, UiKit.DIM))
	# prévia com a distribuição pendente
	var preview := Game.profile.duplicate(true)
	for k in _pending:
		preview.attrs[k] = int(preview.attrs[k]) + int(_pending[k])
	var now := Game.d
	var nxt := Stats.derive(preview, Game.inv.bonus())
	for k in Stats.ATTRS:
		var r := _row()
		var add := int(_pending.get(k, 0))
		var nm := UiKit.label(str(Stats.ATTR_NAMES[k]), 26, UiKit.CYAN, UiKit.font_bold)
		nm.custom_minimum_size = Vector2(170, 0)
		r.add_child(nm)
		var val := UiKit.label(str(int(Game.profile.attrs[k])) + ("  +%d" % add if add > 0 else ""), 26, UiKit.GOLD if add > 0 else UiKit.TEXT, UiKit.font_bold)
		val.custom_minimum_size = Vector2(110, 0)
		r.add_child(val)
		var minus := UiKit.button("−", func(): _change(k, -1), 56, 28)
		minus.disabled = add <= 0
		r.add_child(minus)
		var plus := UiKit.button("+", func(): _change(k, 1), 56, 28)
		plus.disabled = free <= 0
		r.add_child(plus)
		var desc := UiKit.label(str(Stats.ATTR_DESC[k]), 19, UiKit.DIM)
		desc.custom_minimum_size = Vector2(380, 0)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_child(desc)
	var c := _card(UiKit.GOLD)
	c.add_child(UiKit.label("Valores atuais » com a distribuição", 20, UiKit.GOLD, UiKit.font_bold))
	var lines := [
		["Vida máxima", "max_hp", "%d"], ["Chakra máximo", "max_chakra", "%d"], ["Ataque", "atk", "%d"],
		["Dano recebido", "dmg_taken_mult", "%d%%"], ["Velocidade", "speed_mult", "%d%%"], ["Vel. de ataque", "atk_speed", "%d%%"],
		["Regeneração de chakra", "chakra_regen", "%.1f/s"],
	]
	for l in lines:
		var a: float = float(now.get(l[1], 0))
		var b: float = float(nxt.get(l[1], 0))
		if str(l[2]) == "%d%%":
			a *= 100.0
			b *= 100.0
		var txt: String = str(l[0]) + ":  " + (str(l[2]) % a) + ("   »   " + (str(l[2]) % b) if absf(a - b) > 0.01 else "")
		c.add_child(UiKit.label(txt, 21, UiKit.TEXT if absf(a - b) < 0.01 else Color(0.6, 1.0, 0.7)))
	var act := _row()
	var ok := UiKit.button("Confirmar distribuição", _confirm, 300)
	ok.disabled = used <= 0
	act.add_child(ok)
	var rs := UiKit.button("Limpar", func(): _pending.clear(); _rebuild(), 140)
	rs.disabled = used <= 0
	act.add_child(rs)

func _change(k: String, dv: int) -> void:
	var used := 0
	for kk in _pending:
		used += int(_pending[kk])
	if dv > 0 and used >= int(Game.profile.points):
		return
	_pending[k] = maxi(0, int(_pending.get(k, 0)) + dv)
	_rebuild()

func _confirm() -> void:
	var r := Game.allocate(_pending.duplicate())
	if r.ok:
		Audio.sfx("ui_ok")
		Events.toast.emit("Atributos melhorados!", "blue")
		_pending.clear()
	else:
		Audio.sfx("error")
		Events.toast.emit(str(r.msg), "red")
	_rebuild()

# ------------------------------------------------------------------ habilidades
func _skills() -> void:
	_content.add_child(UiKit.label("Melhore técnicas com moedas ou com Pergaminhos de Habilidade. Nível da técnica ≤ seu nível.", 20, UiKit.DIM))
	for id in Game.SKILLS:
		var a: Dictionary = Db.abilities[id]
		var lv := Game.skill_level(id)
		var c := _card(Db.rarity_color(str(a.rarity)))
		var h := UiKit.hbox(10)
		c.add_child(h)
		h.add_child(UiKit.label(str(a.name), 26, Db.rarity_color(str(a.rarity)), UiKit.font_bold))
		h.add_child(UiKit.label("[%s]" % Db.RARITY_NAMES[a.rarity], 19, Db.rarity_color(str(a.rarity))))
		h.add_child(UiKit.label(("Nv %d/%d" % [lv, int(a.max_level)]) if lv > 0 else "BLOQUEADA", 22, UiKit.GOLD if lv > 0 else UiKit.DIM, UiKit.font_bold))
		var d := UiKit.label(str(a.desc), 20)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(d)
		var info := "Custo: %s   ·   Recarga: %.1fs   ·   Poder: %d%%" % ["todo o chakra (segure ESPECIAL com chakra cheio)" if a.get("secret", false) else str(int(a.cost)) + " chakra", float(a.cooldown), int(round(Game.skill_power(id) * 100.0))]
		c.add_child(UiKit.label(info, 18, UiKit.DIM))
		if lv <= 0:
			c.add_child(UiKit.label("Desbloqueio: avance na história.", 18, UiKit.VIOLET))
			continue
		if lv >= int(a.max_level):
			continue
		var row := UiKit.hbox(10)
		c.add_child(row)
		var cost := Game.upgrade_cost(id)
		var b1 := UiKit.button("Melhorar (%d moedas)" % cost, func(): _upgrade(id, false), 0, 20)
		b1.disabled = int(Game.profile.coins) < cost or lv >= int(Game.profile.level)
		row.add_child(b1)
		var scrolls := Game.inv.count("pergaminho_habilidade")
		var b2 := UiKit.button("Usar pergaminho (%d)" % scrolls, func(): _upgrade(id, true), 0, 20)
		b2.disabled = scrolls <= 0 or lv >= int(Game.profile.level)
		row.add_child(b2)
		if lv >= int(Game.profile.level):
			row.add_child(UiKit.label("Precisa Nv %d" % (lv + 1), 18, UiKit.RED))

func _upgrade(id: String, scroll: bool) -> void:
	var r := Game.upgrade_skill(id, scroll)
	if r.ok:
		Audio.sfx("levelup", 0.0, -6.0)
		Events.toast.emit("%s melhorada!" % Db.abilities[id].name, "blue")
	else:
		Audio.sfx("error")
		Events.toast.emit(str(r.msg), "red")
	_rebuild()

# ------------------------------------------------------------------ inventário
func _inventory() -> void:
	var cap := Game.inv.capacity()
	_content.add_child(UiKit.label("Mochila: %d/%d espaços" % [Game.inv.slots.size(), cap], 22, UiKit.DIM))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_content.add_child(grid)
	for s in Game.inv.slots:
		var it := Db.item(str(s.id))
		var b := Button.new()
		b.custom_minimum_size = Vector2(185, 70)
		b.text = "%s\n×%d" % [str(it.get("name", s.id)), int(s.qty)]
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Db.rarity_color(str(it.get("rarity", "comum"))))
		b.toggle_mode = true
		b.button_pressed = _sel_item == str(s.id)
		var sid := str(s.id)
		b.pressed.connect(func(): _sel_item = sid; Audio.sfx("ui"); _rebuild())
		grid.add_child(b)
	for i in maxi(0, cap - Game.inv.slots.size()):
		var e := Panel.new()
		e.custom_minimum_size = Vector2(185, 70)
		e.add_theme_stylebox_override("panel", UiKit.box(Color(0.06, 0.06, 0.12, 0.6), Color(0.3, 0.3, 0.5, 0.3), 10, 1))
		grid.add_child(e)
	if _sel_item != "" and Game.inv.count(_sel_item) > 0:
		_item_details(_sel_item)

func _item_details(id: String) -> void:
	var it := Db.item(id)
	var c := _card(Db.rarity_color(str(it.get("rarity", "comum"))))
	c.add_child(UiKit.label(str(it.name) + "  ·  " + str(Db.RARITY_NAMES.get(it.get("rarity", "comum"), "")), 24, Db.rarity_color(str(it.get("rarity", "comum"))), UiKit.font_bold))
	var d := UiKit.label(str(it.get("desc", "")), 20)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(d)
	var st := _item_stats(it)
	if st != "":
		c.add_child(UiKit.label(st, 19, Color(0.6, 1.0, 0.7)))
	var row := UiKit.hbox(10)
	c.add_child(row)
	match str(it.type):
		"consumable":
			row.add_child(UiKit.button("Usar", func(): _feedback(Game.use_item(id), "Usado: " + str(it.name)), 160))
		"weapon", "armor", "accessory":
			row.add_child(UiKit.button("Equipar", func(): _feedback(Game.equip(id), "Equipado: " + str(it.name)), 160))
		"scroll":
			row.add_child(UiKit.label("Use na aba Habilidades.", 19, UiKit.DIM))
		"quest":
			row.add_child(UiKit.label("Item de missão.", 19, UiKit.DIM))

static func _item_stats(it: Dictionary) -> String:
	var parts: Array = []
	for k in [["atk", "Ataque +%d"], ["def", "Defesa +%d"], ["hp", "Vida +%d"], ["chakra", "Chakra +%d"]]:
		if it.has(k[0]):
			parts.append(str(k[1]) % int(it[k[0]]))
	if it.has("crit"):
		parts.append("Crítico +%d%%" % int(float(it.crit) * 100))
	var fx: Dictionary = it.get("effects", {})
	if fx.has("skill_dmg"):
		parts.append("Dano de técnicas +%d%%" % int(float(fx.skill_dmg) * 100))
	if fx.has("lifesteal"):
		parts.append("Roubo de vida %d%%" % int(float(fx.lifesteal) * 100))
	if fx.has("chakra_regen"):
		parts.append("Regeneração de chakra +%.1f" % float(fx.chakra_regen))
	if fx.has("speed"):
		parts.append("Velocidade +%d%%" % int(float(fx.speed) * 100))
	return "   ".join(parts)

func _feedback(r: Dictionary, ok_msg: String) -> void:
	if r.ok:
		Audio.sfx("ui_ok")
		Events.toast.emit(ok_msg, "blue")
	else:
		Audio.sfx("error")
		Events.toast.emit(str(r.msg), "red")
	if Game.inv.count(_sel_item) <= 0:
		_sel_item = ""
	_rebuild()

# ------------------------------------------------------------------ equipamentos
func _equipment() -> void:
	var names := { "weapon": "Arma", "armor": "Armadura", "accessory": "Acessório" }
	for slot in Inventory.EQUIP_SLOTS:
		var id := str(Game.inv.equipment.get(slot, ""))
		var c := _card()
		var h := UiKit.hbox(12)
		c.add_child(h)
		var l := UiKit.label(names[slot] + ":", 24, UiKit.DIM, UiKit.font_bold)
		l.custom_minimum_size = Vector2(150, 0)
		h.add_child(l)
		if id == "":
			h.add_child(UiKit.label("(vazio)", 24, UiKit.DIM))
			continue
		var it := Db.item(id)
		h.add_child(UiKit.label(str(it.name), 24, Db.rarity_color(str(it.get("rarity", "comum"))), UiKit.font_bold))
		h.add_child(UiKit.button("Remover", func(): _feedback(Game.unequip(slot), "Removido: " + str(it.name)), 140, 20))
		c.add_child(UiKit.label(_item_stats(it), 19, Color(0.6, 1.0, 0.7)))
	var c2 := _card(UiKit.GOLD)
	c2.add_child(UiKit.label("Ataque %d  ·  Vida %d  ·  Chakra %d  ·  Crítico %d%%" % [int(Game.d.atk), int(Game.d.max_hp), int(Game.d.max_chakra), int(float(Game.d.get("crit", 0)) * 100)], 22, UiKit.GOLD, UiKit.font_bold))

# ------------------------------------------------------------------ missões
func _quests() -> void:
	_content.add_child(UiKit.label("Capítulo %d" % int(Game.profile.chapter), 24, UiKit.VIOLET, UiKit.font_title))
	for id in Game.quests.state.active.keys():
		var q := Game.quests.data(id)
		var c := _card(UiKit.GOLD if str(q.get("type", "main")) == "main" else UiKit.CYAN)
		c.add_child(UiKit.label(("» " if str(q.get("type", "main")) == "main" else "• ") + str(q.title), 24, UiKit.GOLD if str(q.get("type", "main")) == "main" else UiKit.CYAN, UiKit.font_bold))
		var st := int(Game.quests.state.active[id].stage)
		var objs: Array = q.objectives
		for i in objs.size():
			var o: Dictionary = objs[i]
			if str(o.get("text", "")) == "..." :
				continue
			var mark := "+ " if i < st else ("» " if i == st else "· ")
			var t := mark + str(o.text)
			if i == st and int(o.get("count", 1)) > 1:
				t += "  (%d/%d)" % [Game.quests.progress(id), int(o.count)]
			c.add_child(UiKit.label(t, 20, UiKit.TEXT if i == st else UiKit.DIM))
	if not Game.quests.state.done.is_empty():
		_content.add_child(UiKit.label("Concluídas", 22, UiKit.DIM, UiKit.font_bold))
		for id in Game.quests.state.done:
			_content.add_child(UiKit.label("+ " + str(Game.quests.data(id).get("title", id)), 20, Color(0.55, 0.8, 0.6)))
