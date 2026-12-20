## Teste automático (rodar sem tela):  godot --headless res://scenes/tests/smoke.tscn
## Carrega todos os scripts, joga um caminho do Capítulo 1 por atalhos de teste e confere
## XP, níveis, atributos, inventário, missões, chefe e salvamento. Imprime "SMOKE OK" ou falhas.
extends Node

var fails: Array = []
var main: Node

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHA  ", msg)
		fails.append(msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## Espera e pula diálogos/cenas até o jogo voltar ao controle do jogador (máx. 8 s).
func skip_dialogue() -> void:
	var t0 := Time.get_ticks_msec()
	var calm := 0
	while Time.get_ticks_msec() - t0 < 8000:
		if main.dialogue.is_open():
			main.dialogue._skip_all()
			calm = 0
		await get_tree().create_timer(0.05, true, false, true).timeout
		if not main.dialogue.is_open() and Game.ui_blocked == 0:
			calm += 1
			if calm > 12:
				return
		else:
			calm = 0

## Golpeia até morrer (ninjas podem esquivar de um golpe).
func kill(e: Node) -> void:
	for i in 20:
		if not is_instance_valid(e) or e.dead:
			return
		e.take_hit(99999, true, main.player.global_position)
		e.state = Enemy.S.HURT

func talk(id: String) -> void:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == id:
			n.interact()
	await skip_dialogue()

func kill_tag(t: String) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.tag == t and not e.dead:
			n += 1
			kill(e)
	return n

func goto_marker(m: String) -> void:
	main.player.global_position = main.map.markers[m] + Vector3(0, 0.3, 0)
	await frames(10)
	await skip_dialogue()
	await frames(10)

func chapter2() -> void:
	print("== 8b. Capítulo 2 — Terras de Brasa")
	await skip_dialogue()
	check(Game.quests.is_active("m6"), "missão 6 começou depois do capítulo 1")
	await main.change_map("vila", "norte")
	await frames(20)
	await skip_dialogue()
	check(main.map.portals.any(func(p): return p.to == "brasa"), "vila tem portal para as Terras de Brasa")
	await main.change_map("brasa", "sul")
	await frames(30)
	await skip_dialogue()
	check(main.map.map_id == "brasa", "Terras de Brasa carregadas")
	main.player.invuln = 999.0
	# lava queima
	main.player.invuln = 0.0
	var hp0: float = Game.hp
	main.player.global_position = Vector3(-40, 0.3, 0)
	await get_tree().create_timer(1.2).timeout
	check(Game.hp < hp0, "lava causa dano fora das pontes")
	Game.hp = Game.d.max_hp
	main.player.invuln = 999.0
	await goto_marker("aldeia")
	check(Game.quests.is_done("m6") and Game.quests.is_active("m7"), "missão 6 concluída, missão 7 ativa")
	await frames(10)
	check(kill_tag("cerco") >= 4, "cerco à aldeia surgiu")
	await frames(10)
	await skip_dialogue()
	await talk("isuzu")
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m7") and Game.skill_level("lanca_celeste") == 1, "missão 7 concluída e Lança Celeste aprendida")
	check(main.ally != null and is_instance_valid(main.ally), "Isuzu acompanha o jogador")
	# Lança Celeste
	main.player.cooldowns.skill3 = 0.0
	Game.chakra = Game.d.max_chakra
	var dummy: Enemy = main.map.spawn_enemy("ladrao", 1, main.player.global_position + main.player.facing * 6.0)
	await frames(3)
	var dh: float = dummy.hp
	Controls.press("skill3")
	await get_tree().create_timer(0.6).timeout
	Controls.release("skill3")
	check(dummy.hp < dh or dummy.dead, "Lança Celeste causa dano em linha")
	kill(dummy)
	# xamã conjura sem erros
	var xama: Enemy = main.map.spawn_enemy("xama_cinza", 6, main.player.global_position + Vector3(7, 0, 0))
	await get_tree().create_timer(4.0).timeout
	check(is_instance_valid(xama) and not xama.dead, "Xamã da Cinza age sem erros")
	kill(xama)
	await frames(10)
	print("== 8c. os três selos")
	check(Game.quests.is_active("m8"), "missão 8 ativa")
	await skip_dialogue()
	await goto_marker("selo1")
	check(kill_tag("selo1") >= 3, "guardas do selo 1")
	await frames(10)
	await skip_dialogue()
	await goto_marker("selo2")
	check(kill_tag("selo2") >= 3, "guardas do selo 2")
	await frames(10)
	await skip_dialogue()
	await goto_marker("selo3")
	await skip_dialogue()
	check(Game.quests.is_done("m8") and Game.has_flag("selo3_quebrado"), "três selos quebrados")
	print("== 8d. acampamento")
	await goto_marker("acampamento")
	check(kill_tag("acampamento") >= 7, "acampamento acordou (7 inimigos)")
	await frames(10)
	Game.give_item("mapa_ordem", 1)
	Events.inventory_changed.emit()
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m9") and Game.quests.is_active("m10"), "missão 9 concluída, missão 10 ativa")
	print("== 8e. chefe Ignara")
	await main.change_map("brasa", "sul")
	await frames(30)
	await skip_dialogue()
	var ig: Enemy = main.map.boss
	check(ig != null, "Ignara está no altar")
	await goto_marker("altar")
	await frames(5)
	check(ig._active, "Ignara ativa após o diálogo")
	await get_tree().create_timer(5.0).timeout
	while ig.hp > ig.max_hp * 0.45:
		ig.take_hit(ig.max_hp * 0.1, false, main.player.global_position)
		await frames(2)
	await skip_dialogue()
	check(ig.phase == 2, "Ignara entrou na fase 2")
	await get_tree().create_timer(5.0).timeout
	var adds := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != ig and not e.dead and e.type_id in ["sentinela_brasa", "xama_cinza"]:
			adds += 1
	check(adds >= 2, "Ignara invocou guardas na fase 2")
	ig.take_hit(9999999, true, main.player.global_position)
	await get_tree().create_timer(2.5, true, false, true).timeout
	await skip_dialogue()
	await frames(20)
	await skip_dialogue()
	await get_tree().create_timer(1.0, true, false, true).timeout
	check(Game.quests.is_done("m10") and int(Game.profile.chapter) == 3, "Capítulo 2 concluído")
	check(Game.inv.count("manto_brasa") > 0, "recompensa de Ignara recebida")
	check(main.overlay != null, "tela de fim do capítulo 2 aberta")
	main._close_overlay()
	main.player.invuln = 0.0

func chapter3() -> void:
	print("== 8f. Capítulo 3 — O Segredo de Hoshin")
	await skip_dialogue()
	check(Game.quests.is_active("m11"), "missão 11 começou depois do capítulo 2")
	check(Game.is_night(), "missão 11 acontece à noite")
	main.player.invuln = 999.0
	await main.change_map("vila", "sul")
	await frames(30)
	await skip_dialogue()
	await talk("hoshin")
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_active("m11") and int(Game.quests.state.active.m11.stage) == 1, "Hoshin contou a verdade (objetivo 2)")
	await frames(10)
	check(kill_tag("sombras") >= 5, "Sombras de Sairen invadiram a vila")
	await frames(10)
	await skip_dialogue()
	await talk("hoshin")
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m11") and Game.quests.is_active("m12"), "missão 11 concluída, missão 12 ativa")
	print("== 8g. Picos de Shirayuki")
	await main.change_map("bosque", "sul")
	await frames(30)
	await skip_dialogue()
	check(main.map.portals.any(func(p): return p.to == "neve"), "bosque tem trilha para os Picos de Shirayuki")
	await main.change_map("neve", "sul")
	await frames(30)
	await skip_dialogue()
	check(main.map.map_id == "neve", "Picos de Shirayuki carregados")
	await goto_marker("mosteiro")
	await skip_dialogue()
	check(Game.quests.is_done("m12") and Game.quests.is_active("m13"), "chegou ao mosteiro (m12 concluída)")
	var npcs := get_tree().get_nodes_in_group("npcs").map(func(n): return n.npc_id)
	check("varkun" in npcs and "sen" in npcs, "Varkun e o monge Sen estão no mosteiro")
	await skip_dialogue()
	await goto_marker("ponte")
	await frames(10)
	check(kill_tag("patrulha") >= 5, "patrulha da ponte surgiu")
	await frames(10)
	await skip_dialogue()
	await talk("varkun")
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m13") and Game.quests.is_active("m14"), "missão 13 concluída, missão 14 ativa")
	# inimigos novos agem sem erros
	var golem: Enemy = main.map.spawn_enemy("golem_gelo", 10, main.player.global_position + Vector3(6, 0, 0))
	var arq: Enemy = main.map.spawn_enemy("arqueiro_gelo", 10, main.player.global_position + Vector3(-9, 0, 0))
	await get_tree().create_timer(3.0).timeout
	check(is_instance_valid(golem) and is_instance_valid(arq), "Golem de Gelo e Arqueiro da Nevasca agem sem erros")
	kill(golem)
	kill(arq)
	await frames(10)
	print("== 8h. memórias de Aoi")
	await skip_dialogue()
	await goto_marker("memoria1")
	await goto_marker("memoria2")
	check(Game.has_flag("memoria1_vista") and Game.has_flag("memoria2_vista"), "duas memórias vistas")
	await goto_marker("memoria3")
	await frames(10)
	check(not Game.has_flag("memoria3_vista"), "terceira memória fechada enquanto o golem vive")
	check(kill_tag("guarda_memoria") >= 1, "golem guardião surgiu")
	await frames(10)
	await skip_dialogue()
	main.player.global_position += Vector3(3, 0, 0)
	await frames(5)
	await goto_marker("memoria3")
	check(Game.has_flag("memoria3_vista"), "terceira memória vista")
	var sk0: float = Game.d.skill_dmg
	await talk("sen")
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m14") and Game.has_flag("forma_desperta"), "missão 14 concluída: Forma Desperta")
	check(Game.d.skill_dmg > sk0 and main.player._form_trail != null, "Forma Desperta aumenta o dano e muda o visual")
	check(Game.inv.count("colar_aoi") > 0, "Colar de Aoi recebido")
	print("== 8i. chefe Sairen")
	check(Game.quests.is_active("m15") and Game.is_night(), "missão 15 ativa à noite")
	await main.change_map("neve", "sul")
	await frames(30)
	await skip_dialogue()
	var sr: Enemy = main.map.boss
	check(sr != null, "Sairen está no santuário")
	await goto_marker("santuario")
	await frames(5)
	check(sr._active, "Sairen ativa após o diálogo")
	await get_tree().create_timer(6.0).timeout
	while sr.hp > sr.max_hp * 0.55:
		sr.take_hit(sr.max_hp * 0.08, false, main.player.global_position)
		await frames(2)
	await skip_dialogue()
	check(sr.phase == 2, "Sairen entrou na fase 2")
	sr._clone_cd = 0.0
	sr._atk_cd = 0.0
	await get_tree().create_timer(6.0).timeout
	check(not sr.dead, "Sairen luta na fase 2 sem erros")
	sr.take_hit(9999999, true, main.player.global_position)
	check(sr.hp >= sr.max_hp * 0.25 - 2.0, "Sairen não morre: recua aos 25%")
	await get_tree().create_timer(2.5, true, false, true).timeout
	await skip_dialogue()
	await frames(20)
	await skip_dialogue()
	await get_tree().create_timer(1.0, true, false, true).timeout
	check(Game.quests.is_done("m15") and int(Game.profile.chapter) == 4, "Capítulo 3 concluído")
	check(Game.inv.count("lamina_eclipse") > 0, "Lâmina do Eclipse recebida")
	check(main.overlay != null, "tela de fim do capítulo 3 aberta")
	main._close_overlay()
	main.player.invuln = 0.0

func audio_checks() -> void:
	print("== 2b. áudio")
	check(Audio.current_music() == "vila" and (Audio._music_a.playing or Audio._music_b.playing), "música da vila tocando (%s)" % Audio.current_music())
	check(Audio._amb == "vila" or Audio._amb == "noite", "som ambiente da vila (%s)" % Audio._amb)
	var missing: Array = []
	var re := RegEx.create_from_string("Audio\\.sfx\\(\"([a-z0-9_]+)\"")
	var stack := ["res://scripts"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			stack.append(d + "/" + sub)
		for fn in DirAccess.get_files_at(d):
			if fn.ends_with(".gd"):
				var txt := FileAccess.get_file_as_string(d + "/" + fn)
				for m in re.search_all(txt):
					var p := "res://assets/audio/sfx_%s.ogg" % m.get_string(1)
					if not ResourceLoader.exists(p) and not missing.has(p):
						missing.append(p)
	check(missing.is_empty(), "todo efeito sonoro usado existe %s" % str(missing))
	for m in ["menu", "vila", "noite", "bosque", "templo", "brasa", "neve", "combate", "chefe"]:
		check(ResourceLoader.exists(Audio._music_path(m)), "música " + m)
	var vmiss := 0
	var vcount := 0
	for did in Db.voices.get("lines", {}).keys():
		for i in Db.voices.lines[did]:
			vcount += 1
			if not ResourceLoader.exists("res://assets/audio/voice/%s_%d.ogg" % [did, int(i)]):
				vmiss += 1
	check(vcount > 200 and vmiss == 0, "falas gravadas: %d (faltando %d)" % [vcount, vmiss])
	var nolines := 0
	for did in Db.lines.keys():
		if not Db.voices.get("lines", {}).has(did):
			nolines += 1
	check(nolines == 0, "todo diálogo tem voz (%d sem)" % nolines)
	var bmiss := 0
	for b in Db.voices.get("barks", []):
		if not ResourceLoader.exists("res://assets/audio/voice/bark_%s.ogg" % b):
			bmiss += 1
	check(bmiss == 0 and (Db.voices.get("barks", []) as Array).size() >= 20, "gritos de combate gravados")
	Audio.voice_line("m1_start", 0)
	check(Audio._voice_p.stream != null and Audio._voice_p.playing, "fala do diálogo toca")
	Audio.stop_voice()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("== 1. scripts")
	var dir_list := ["res://scripts/autoload", "res://scripts/combat", "res://scripts/enemies", "res://scripts/fx", "res://scripts/interfaces",
		"res://scripts/inventory", "res://scripts/maps", "res://scripts/npc", "res://scripts/player", "res://scripts/progression", "res://scripts/quests"]
	for d in dir_list:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				check(load(d + "/" + f) != null, "carrega " + f)
	print("== 2. menu e novo jogo")
	await get_tree().process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await frames(10)
	check(main.menu_screen != null, "menu principal aparece")
	check(Audio.current_music() == "menu", "música do menu tocando")
	await main._start(true)
	await frames(30)
	await skip_dialogue()
	await frames(5)
	await skip_dialogue()
	check(Game.playing and Game.profile.level == 1 and Game.profile.coins == 100 and Game.profile.xp == 0, "perfil inicial nível 1, 0 XP, 100 moedas")
	check(main.map != null and main.map.map_id == "vila", "vila carregada")
	check(Game.quests.is_active("m1"), "missão 1 ativa")
	await audio_checks()
	print("== 3. treino (missão 1)")
	var dummies := get_tree().get_nodes_in_group("damageable")
	check(dummies.size() >= 3, "bonecos de treino existem")
	for i in 6:
		dummies[0].take_hit(10, false, main.player.global_position)
		await get_tree().create_timer(0.2).timeout
	check(int(Game.quests.state.active.m1.stage) == 1, "treino concluído -> usar Lâmina de Vento")
	main.player.global_position = Vector3(-22, 0.5, 2)
	await frames(5)
	for i in 2:
		main.player.cooldowns.skill1 = 0.0
		Game.chakra = Game.d.max_chakra
		Controls.press("skill1")
		await get_tree().create_timer(0.9).timeout
		Controls.release("skill1")
	check(int(Game.quests.state.active.m1.stage) == 2, "lâmina de vento usada 2x")
	for i in 3:
		main.player.cooldowns.dodge = 0.0
		Controls.touch_move = Vector2(1, 0)
		Controls.press("dodge")
		await get_tree().create_timer(0.7).timeout
	Controls.touch_move = Vector2.ZERO
	check(int(Game.quests.state.active.m1.stage) == 3, "3 esquivas")
	var hoshin: Node = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "hoshin":
			hoshin = n
	check(hoshin != null and hoshin.quest_state() == "talk", "Hoshin mostra '?'")
	hoshin.interact()
	await skip_dialogue()
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m1"), "missão 1 concluída")
	check(Game.quests.is_active("m2") and Game.is_night(), "missão 2 começou à noite")
	print("== 4. ataque à vila (inimigos, XP, nível)")
	await frames(10)
	var en := get_tree().get_nodes_in_group("enemies")
	check(en.size() >= 6, "invasores surgiram (%d)" % en.size())
	var xp_before: int = Game.profile.xp + Game.profile.level * 100000
	for e in en:
		kill(e)
	await frames(10)
	await skip_dialogue()
	await frames(10)
	await skip_dialogue()
	check(Game.profile.xp + Game.profile.level * 100000 > xp_before, "XP ganho por inimigos")
	check(Game.quests.is_active("m2") and Game.quests.objective("m2").get("type", "") == "talk", "despertar visto -> falar com Hoshin")
	await talk("hoshin")
	check(Game.quests.is_done("m2"), "missão 2 concluída")
	check(Game.skill_level("pulso_celeste") == 1 and Game.skill_level("ceu_partido") == 1, "Pulso Celeste e técnica secreta liberados")
	check(Game.profile.level >= 2 and Game.profile.points >= 5, "subiu de nível e ganhou pontos (nível %d, %d pts)" % [Game.profile.level, Game.profile.points])
	print("== 5. atributos (validação)")
	var pts: int = Game.profile.points
	check(not Game.allocate({ "forca": pts + 1 }).ok, "recusa gastar mais pontos que o disponível")
	check(not Game.allocate({ "forca": -1 }).ok, "recusa pontos negativos")
	check(not Game.allocate({ "sorte": 1 }).ok, "recusa atributo inexistente")
	var hp_before: float = Game.d.max_hp
	check(Game.allocate({ "vida": 2, "forca": 3 }).ok and Game.d.max_hp > hp_before, "distribuição válida aumenta a vida")
	print("== 6. técnicas especiais com cena de ataque")
	Game.chakra = Game.d.max_chakra
	main.player.cooldowns.special = 0.0
	Controls.press("special")
	await get_tree().create_timer(0.1).timeout
	Controls.release("special")
	await get_tree().create_timer(2.5, true, false, true).timeout
	check(Engine.time_scale == 1.0 and not main.player.cinematic_running, "Pulso Celeste: cena terminou e tempo normal")
	Game.chakra = Game.d.max_chakra
	main.player.cooldowns.special = 0.0
	Controls.press("special")
	await get_tree().create_timer(1.0).timeout
	Controls.release("special")
	await get_tree().create_timer(3.0, true, false, true).timeout
	check(main.player.cooldowns.secret > 0.0, "técnica secreta usada ao segurar com chakra cheio")
	check(Engine.time_scale == 1.0, "tempo voltou ao normal")
	print("== 7. bosque, loja e inventário")
	Game.add_coins(500)
	check(Game.buy("pocao_vida").ok, "comprar poção")
	Game.hp = 10
	check(Game.use_item("pocao_vida").ok and Game.hp > 10, "usar poção cura")
	check(Game.buy("katana_aco_azul").ok and Game.equip("katana_aco_azul").ok, "comprar e equipar arma")
	await main.change_map("bosque", "sul")
	await frames(20)
	check(main.map.map_id == "bosque" and Game.quests.is_active("m3"), "chegou ao bosque (missão 3)")
	for i in 5:
		var e: Enemy = main.map.spawn_enemy("ladrao", 1, main.player.global_position + Vector3(4, 0, 0))
		await frames(2)
		kill(e)
		await frames(2)
	await frames(10)
	await skip_dialogue()
	check(Game.quests.is_done("m3") and Game.quests.is_active("m4"), "missão 3 concluída")
	main.player.global_position = main.map.markers.clareira_ryo + Vector3(0, 0.3, 0)
	await frames(10)
	await skip_dialogue()
	await frames(10)
	var amb := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.tag == "emboscada" and not e.dead:
			amb += 1
			kill(e)
	check(amb >= 4, "emboscada surgiu (%d)" % amb)
	await frames(10)
	print("    m4 antes de falar: ", Game.quests.state.active.get("m4"), " obj=", Game.quests.objective("m4"))
	for n in get_tree().get_nodes_in_group("npcs"):
		print("    npc ", n.npc_id, " visível=", n.visible, " estado=", n.quest_state())
	await talk("ryo")
	print("    m4 depois: ", Game.quests.state.active.get("m4"), " done=", Game.quests.state.done)
	await frames(5)
	await skip_dialogue()
	check(Game.quests.is_done("m4") and Game.quests.is_active("m5"), "missão 4 concluída")
	print("== 8. templo e chefe Varkun")
	await main.change_map("templo", "entrada")
	await frames(20)
	main.player.global_position = main.map.markers.arena + Vector3(0, 0.3, 0)
	await frames(10)
	await skip_dialogue()
	await frames(5)
	var boss: Enemy = main.map.boss
	check(boss != null and boss._active, "Varkun ativo após o diálogo")
	main.player.invuln = 999.0
	while boss.hp > boss.max_hp * 0.45:
		boss.take_hit(boss.max_hp * 0.1, false, main.player.global_position)
		await frames(2)
	check(boss.phase == 2, "Varkun entrou na fase 2")
	await skip_dialogue()
	await get_tree().create_timer(4.0).timeout
	boss.take_hit(999999, true, main.player.global_position)
	await get_tree().create_timer(2.5, true, false, true).timeout
	await skip_dialogue()
	await frames(20)
	await skip_dialogue()
	await get_tree().create_timer(1.0, true, false, true).timeout
	check(Game.quests.is_done("m5") and int(Game.profile.chapter) == 2, "Capítulo 1 concluído")
	check(Game.inv.count("lamina_aurora") > 0 or Game.inv.equipment.weapon == "lamina_aurora", "recompensa do chefe recebida")
	check(main.overlay != null, "tela de fim de capítulo aberta")
	main._close_overlay()
	await chapter2()
	await chapter3()
	print("== 9. salvamento")
	var lv: int = Game.profile.level
	var coins: int = Game.profile.coins
	check(Game.save_game("teste"), "salvar")
	var f := FileAccess.open(SaveSystem.MAIN, FileAccess.WRITE)
	f.store_string("{corrompido")
	f.close()
	check(Game.continue_game() and Game.profile.level == lv and Game.load_source != "main", "save corrompido -> recupera da cópia (%s)" % Game.load_source)
	var r := SaveSystem.load_data()
	var data: Dictionary = r.data
	data.coins = 999999
	var raw := { "format": 1, "game_version": "x", "data": JSON.stringify(data), "checksum": "falso" }
	var f2 := FileAccess.open(SaveSystem.MAIN, FileAccess.WRITE)
	f2.store_string(JSON.stringify(raw))
	f2.close()
	check(Game.continue_game() and int(Game.profile.coins) == coins, "save alterado à mão é rejeitado")
	print("")
	if fails.is_empty():
		print("SMOKE OK")
	else:
		print("SMOKE FALHOU: %d" % fails.size())
		for x in fails:
			print(" - ", x)
	get_tree().quit(0 if fails.is_empty() else 1)
