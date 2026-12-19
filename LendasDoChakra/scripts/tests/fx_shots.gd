## Fotos das técnicas (precisa de tela; ex.: xvfb-run godot res://scenes/tests/fx_shots.tscn).
## Salva PNGs em user://fx_*.png para conferir se os efeitos aparecem.
extends Node

var main: Node

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://fx_%s.png" % name)

func cast(action: String, label: String, times: Array, quick := false) -> void:
	var p = main.player
	for k in p.cooldowns:
		p.cooldowns[k] = 0.0
	Game.chakra = Game.d.max_chakra
	Controls.press(action)
	if quick:
		await get_tree().process_frame
		await get_tree().process_frame
		Controls.release(action)
	var t0 := Time.get_ticks_msec()
	for i in times.size():
		while Time.get_ticks_msec() - t0 < int(times[i] * 1000.0):
			await get_tree().process_frame
		await shot("%s_%d" % [label, i])
	Controls.release(action)
	await get_tree().create_timer(1.2).timeout

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.attack_cinematics = 0
	await get_tree().process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 10: await get_tree().process_frame
	await main._start(true)
	for i in 60: await get_tree().process_frame
	for r in 3:
		while main.dialogue.is_open():
			main.dialogue._skip_all()
			await get_tree().create_timer(0.2).timeout
		await get_tree().create_timer(1.0).timeout
	for s in Game.profile.skills:
		Game.profile.skills[s] = 3
	var p = main.player
	p.global_position = Vector3(-20, 0.5, 8)
	await get_tree().create_timer(0.5).timeout
	await cast("skill1", "vento", [0.25, 0.4, 0.6])
	await cast("skill2", "esfera", [0.3, 0.6, 0.9, 1.3])
	Controls.touch_move = Vector2(0, -1)
	await cast("dodge", "passo", [0.1, 0.25])
	Controls.touch_move = Vector2.ZERO
	await cast("special", "pulso", [0.55, 0.75, 0.95], true)
	await cast("special", "secreto", [0.8, 1.3, 1.5, 1.7, 2.0])
	await cast("attack", "golpe", [0.12])
	print("FX SHOTS OK ", OS.get_user_data_dir())
	get_tree().quit()
