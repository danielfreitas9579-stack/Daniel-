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
	await main._start(true)
	await frames(30)
	await skip_dialogue()
	await frames(5)
	await skip_dialogue()
	check(Game.playing and Game.profile.level == 1 and Game.profile.coins == 100 and Game.profile.xp == 0, "perfil inicial nível 1, 0 XP, 100 moedas")
	check(main.map != null and main.map.map_id == "vila", "vila carregada")
	check(Game.quests.is_active("m1"), "missão 1 ativa")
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
