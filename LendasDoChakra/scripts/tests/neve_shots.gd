## Fotos das Picos de Shirayuki e da chefe Sairen (precisa de tela; ex.: xvfb-run).
extends Node

var main: Node

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://neve_%s.png" % name)

func skip() -> void:
	for r in 4:
		while main.dialogue.is_open():
			main.dialogue._skip_all()
			await get_tree().create_timer(0.2).timeout
		await get_tree().create_timer(0.6).timeout

func at(pos: Vector3, yaw: float, label: String, wait := 1.2) -> void:
	main.player.global_position = pos
	main.player.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	main.rig.yaw = yaw
	main.rig.snap()
	await get_tree().create_timer(wait).timeout
	await shot(label)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.attack_cinematics = 2
	await get_tree().process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 10: await get_tree().process_frame
	await main._start(true)
	await skip()
	for id in ["m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9", "m10", "m11", "m12", "m13", "m14"]:
		if Game.quests.is_active(id) or not Game.quests.is_done(id):
			Game.quests.complete(id)
	Game.set_flag("noite_forcada", false)
	Game.profile.time = 15.0
	Game.profile.level = 12
	Game.recalc()
	Game.set_flag("isuzu_aliada")
	Game.set_flag("forma_desperta")
	Game.quests.start("m15")
	Game.set_flag("noite_forcada", false)
	Game.profile.time = 15.0
	await main.change_map("neve", "sul")
	await skip()
	main.player.invuln = 999.0
	await at(Vector3(0, 0.3, 62), 0.0, "entrada", 2.0)
	await at(Vector3(-20, 0.3, 40), 0.9, "mosteiro")
	await at(Vector3(18, 0.3, 16), 0.0, "ponte")
	await at(Vector3(44, 0.3, -8), 0.0, "lago")
	await at(Vector3(-50, 0.3, 0), 0.0, "memoria")
	await at(Vector3(0, 0.3, -46), 0.0, "santuario")
	await skip()
	main.player.global_position = Vector3(0, 0.3, -46)
	main.rig.yaw = 0.0
	main.rig.snap()
	await get_tree().create_timer(2.5).timeout
	await shot("sairen1")
	var ig = main.map.boss
	ig._clone_cd = 3.0
	ig._special_cd = 0.0
	ig._atk_cd = 0.0
	for i in 12:
		await get_tree().create_timer(0.35).timeout
		await shot("sairen_luta%d" % i)
	print("NEVE SHOTS OK")
	get_tree().quit()
