## Telas simples montadas por código: menu principal, pausa, configurações, loja,
## derrota, fim de capítulo e créditos. Cada função devolve um Control pronto.
class_name Screens
extends RefCounted

static func _frame(w := 560.0, border := UiKit.LINE) -> Array:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.theme = UiKit.theme()
	root.add_child(UiKit.dimmer(0.65))
	var p := UiKit.panel(Color(0.05, 0.05, 0.13, 0.96), border)
	p.custom_minimum_size = Vector2(w, 0)
	root.add_child(UiKit.center(p))
	var v := UiKit.vbox(12)
	p.add_child(v)
	return [root, v]

# ------------------------------------------------------------------ menu principal
static func main_menu(on_continue: Callable, on_new: Callable, on_settings: Callable, on_credits: Callable) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.02, 0.08, 0.92))
	g.set_color(1, Color(0.02, 0.02, 0.08, 0.0))
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	grad.anchor_bottom = 1.0
	grad.offset_right = 760
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grad)
	var v := UiKit.vbox(14)
	v.position = Vector2(70, 70)
	root.add_child(v)
	var t1 := UiKit.title("LENDAS DO CHAKRA", 64, Color(0.75, 0.9, 1.0))
	t1.add_theme_constant_override("outline_size", 12)
	t1.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.5))
	v.add_child(t1)
	v.add_child(UiKit.label("— O DESPERTAR —", 30, UiKit.VIOLET, UiKit.font_bold))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 30)
	v.add_child(sp)
	var has := SaveSystem.has_save()
	var bc := UiKit.button("Continuar", on_continue, 340, 30)
	bc.disabled = not has
	v.add_child(bc)
	v.add_child(UiKit.button("Novo jogo", on_new, 340, 30))
	v.add_child(UiKit.button("Configurações", on_settings, 340, 30))
	v.add_child(UiKit.button("Créditos", on_credits, 340, 30))
	var ver := UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version", "0.1.0")) + "  ·  fatia jogável do Capítulo 1", 18, UiKit.DIM)
	UiKit.place(ver, Vector2(0, 1), Vector2(70, -50), Vector2(600, 30))
	root.add_child(ver)
	if has:
		bc.grab_focus.call_deferred()
	return root

static func confirm(text: String, yes: String, on_yes: Callable, on_no: Callable) -> Control:
	var f := _frame(600, UiKit.RED)
	var v: VBoxContainer = f[1]
	var l := UiKit.label(text, 26)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(540, 0)
	v.add_child(l)
	var h := UiKit.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(UiKit.button(yes, on_yes, 220))
	h.add_child(UiKit.button("Cancelar", on_no, 220))
	v.add_child(h)
	return f[0]

# ------------------------------------------------------------------ pausa
static func pause(on_resume: Callable, on_menu: Callable, on_settings: Callable, on_quit: Callable) -> Control:
	var f := _frame(460)
	var v: VBoxContainer = f[1]
	var t := UiKit.title("PAUSA", 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UiKit.button("Continuar", on_resume, 400))
	v.add_child(UiKit.button("Evolução e inventário", on_menu, 400))
	v.add_child(UiKit.button("Configurações", on_settings, 400))
	v.add_child(UiKit.button("Salvar e voltar ao menu", on_quit, 400))
	var tip := UiKit.label("O jogo salva sozinho a cada minuto, ao concluir objetivos e ao trocar de região.", 18, UiKit.DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(400, 0)
	v.add_child(tip)
	return f[0]

# ------------------------------------------------------------------ configurações
static func settings(on_close: Callable) -> Control:
	var f := _frame(760)
	var v: VBoxContainer = f[1]
	v.add_child(UiKit.title("CONFIGURAÇÕES", 34))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	var slider := func(label: String, val: float, mn: float, mx: float, cb: Callable):
		grid.add_child(UiKit.label(label, 24))
		var s := HSlider.new()
		s.min_value = mn
		s.max_value = mx
		s.step = 0.05
		s.value = val
		s.custom_minimum_size = Vector2(380, 40)
		s.value_changed.connect(cb)
		grid.add_child(s)
	var choice := func(label: String, opts: Array, cur: int, cb: Callable):
		grid.add_child(UiKit.label(label, 24))
		var h := UiKit.hbox(6)
		var btns: Array[Button] = []
		for i in opts.size():
			var b := Button.new()
			b.text = str(opts[i])
			b.toggle_mode = true
			b.button_pressed = i == cur
			b.custom_minimum_size = Vector2(120, 46)
			b.add_theme_font_size_override("font_size", 20)
			btns.append(b)
			h.add_child(b)
		for i in btns.size():
			btns[i].pressed.connect(func():
				for j in btns.size():
					btns[j].button_pressed = j == i
				Audio.sfx("ui")
				cb.call(i))
		grid.add_child(h)
	slider.call("Volume geral", Settings.master, 0.0, 1.0, func(x): Settings.master = x; Audio.apply_volumes())
	slider.call("Música", Settings.music, 0.0, 1.0, func(x): Settings.music = x; Audio.apply_volumes())
	slider.call("Efeitos sonoros", Settings.sfx, 0.0, 1.0, func(x): Settings.sfx = x; Audio.apply_volumes())
	slider.call("Vozes", Settings.voice, 0.0, 1.0, func(x): Settings.voice = x; Audio.apply_volumes())
	choice.call("Gráficos", ["Baixa", "Média", "Alta"], Settings.quality, func(i): Settings.quality = i)
	choice.call("Cenas de ataque", ["Desligadas", "Curtas", "Completas"], Settings.attack_cinematics, func(i): Settings.attack_cinematics = i)
	slider.call("Tamanho dos botões", Settings.controls_scale, 0.7, 1.4, func(x): Settings.controls_scale = x)
	slider.call("Sensibilidade da câmera", Settings.camera_sensitivity, 0.3, 2.5, func(x): Settings.camera_sensitivity = x)
	var note := UiKit.label("Gráficos: Baixa é indicada para celulares simples (sem sombras, menos partículas e árvores). Algumas mudanças valem ao trocar de região.", 18, UiKit.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(700, 0)
	v.add_child(note)
	v.add_child(UiKit.button("Salvar e fechar", func():
		Settings.save()
		on_close.call(), 300))
	return f[0]

# ------------------------------------------------------------------ loja
const SHOP_STOCK := ["pocao_vida", "pocao_vida_grande", "pocao_chakra", "katana_aco_azul", "colete_aprendiz", "manto_nevoa", "amuleto_jade", "fita_veloz"]

static func shop(on_close: Callable) -> Control:
	var f := _frame(980, UiKit.GOLD)
	var v: VBoxContainer = f[1]
	var root: Control = f[0]
	var head := UiKit.hbox(10)
	head.add_child(UiKit.title("LOJA DA MIREI", 32, UiKit.GOLD))
	var coins := UiKit.label("", 26, UiKit.GOLD, UiKit.font_bold)
	head.add_child(coins)
	v.add_child(head)
	var tabs := UiKit.hbox(8)
	v.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(920, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := UiKit.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var mode := { "buy": true }
	var refresh := func(): pass
	refresh = func():
		coins.text = "   %d moedas" % int(Game.profile.coins)
		for c in list.get_children():
			c.queue_free()
		var ids: Array = SHOP_STOCK if mode.buy else Game.inv.slots.map(func(s): return str(s.id))
		if ids.is_empty():
			list.add_child(UiKit.label("Nada para vender.", 22, UiKit.DIM))
		for id in ids:
			var it := Db.item(id)
			if not mode.buy and (str(it.get("type", "")) == "quest" or Game.sell_price(id) <= 0):
				continue
			var row := UiKit.hbox(12)
			var nm := UiKit.label(str(it.name) + ("" if mode.buy else "  ×%d" % Game.inv.count(id)), 23, Db.rarity_color(str(it.get("rarity", "comum"))), UiKit.font_bold)
			nm.custom_minimum_size = Vector2(300, 0)
			row.add_child(nm)
			var d := UiKit.label(EvolutionMenu._item_stats(it) if EvolutionMenu._item_stats(it) != "" else str(it.get("desc", "")), 18, UiKit.DIM)
			d.custom_minimum_size = Vector2(400, 0)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(d)
			var price := int(it.price) if mode.buy else Game.sell_price(id)
			var b := UiKit.button(("Comprar  %d" if mode.buy else "Vender  %d") % price, func():
				var r: Dictionary = Game.buy(id) if mode.buy else Game.sell(id)
				if r.ok:
					Audio.sfx("coin")
				else:
					Audio.sfx("error")
					Events.toast.emit(str(r.msg), "red")
				refresh.call(), 190, 20)
			if mode.buy and int(Game.profile.coins) < price:
				b.disabled = true
			row.add_child(b)
			list.add_child(row)
	tabs.add_child(UiKit.button("Comprar", func(): mode.buy = true; refresh.call(), 180, 22))
	tabs.add_child(UiKit.button("Vender", func(): mode.buy = false; refresh.call(), 180, 22))
	v.add_child(UiKit.button("Fechar", func():
		Game.save_game("loja")
		on_close.call(), 240))
	refresh.call()
	return root

# ------------------------------------------------------------------ derrota
static func game_over(on_retry: Callable) -> Control:
	var f := _frame(560, UiKit.RED)
	var v: VBoxContainer = f[1]
	var t := UiKit.title("VOCÊ CAIU...", 44, UiKit.RED)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := UiKit.label("Seu progresso, XP e itens continuam salvos. Você volta para a entrada da região com a vida cheia.", 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(500, 0)
	v.add_child(l)
	var tip := UiKit.label("Dica: segure DEFESA no momento do golpe para um bloqueio perfeito, e pule os ataques no chão de Varkun.", 18, UiKit.CYAN)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(500, 0)
	v.add_child(tip)
	v.add_child(UiKit.button("Tentar de novo", on_retry, 500))
	return f[0]

# ------------------------------------------------------------------ fim de capítulo
const CHAPTERS := {
	1: { "name": "O DESPERTAR", "reward": "Recompensa: Lâmina da Aurora (lendária) + Amuleto do Despertar + 550 moedas" },
	2: { "name": "A VOZ DA CINZA", "reward": "Recompensa: Manto da Viúva (lendário) + Pergaminho de Habilidade + 920 moedas" },
	3: { "name": "O SEGREDO DE HOSHIN", "reward": "Recompensa: Lâmina do Eclipse (lendária) + Forma Desperta + 1350 moedas" },
}

static func chapter_end(chapter: int, on_close: Callable) -> Control:
	var info: Dictionary = CHAPTERS.get(chapter, { "name": "", "reward": "" })
	var f := _frame(900, UiKit.GOLD)
	var v: VBoxContainer = f[1]
	var t := UiKit.title("CAPÍTULO %d CONCLUÍDO" % chapter, 46, UiKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UiKit.label(str(info.name), 28, UiKit.VIOLET, UiKit.font_bold)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var st: Dictionary = Game.profile.stats
	var mins := int(float(st.playtime) / 60.0)
	v.add_child(UiKit.label("Nível %d  ·  %d inimigos derrotados  ·  %d regiões descobertas  ·  %d min de jogo" % [int(Game.profile.level), int(st.kills), (st.discovered as Array).size(), mins], 22, UiKit.TEXT))
	v.add_child(UiKit.label(str(info.reward), 22, UiKit.GOLD))
	var sep := HSeparator.new()
	v.add_child(sep)
	v.add_child(UiKit.label("PRÉVIA — CAPÍTULO %d" % (chapter + 1), 24, UiKit.CYAN, UiKit.font_title))
	for l in Db.lines.get("capitulo%d" % (chapter + 1), []):
		var lb := UiKit.label(str(l[1]), 21, Color(0.82, 0.86, 1.0))
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(840, 0)
		v.add_child(lb)
	v.add_child(UiKit.label("Progresso salvo. Você pode continuar explorando, completar missões secundárias e procurar baús escondidos.", 19, UiKit.DIM))
	v.add_child(UiKit.button("Continuar explorando", on_close, 400))
	return f[0]

# ------------------------------------------------------------------ créditos
static func credits(on_close: Callable) -> Control:
	var f := _frame(760)
	var v: VBoxContainer = f[1]
	v.add_child(UiKit.title("CRÉDITOS", 36))
	for l in [
		"Lendas do Chakra — O Despertar",
		"Ideia e direção: Daniel",
		"Programação, modelos 3D, efeitos, música e sons: criados por código para este projeto",
		"Motor: Godot Engine 4 (licença MIT) — godotengine.org",
		"Fontes: Rajdhani e Russo One (SIL Open Font License)",
		"Vozes: Piper TTS (licença MIT) com o modelo pt-BR \"edresson\" de Edresson Casanova, licença CC BY 4.0 — github.com/Edresson/TTS-Portuguese-Corpus",
		"Personagens, história e mundo são originais.",
	]:
		var lb := UiKit.label(l, 22)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(700, 0)
		v.add_child(lb)
	v.add_child(UiKit.button("Voltar", on_close, 240))
	return f[0]
