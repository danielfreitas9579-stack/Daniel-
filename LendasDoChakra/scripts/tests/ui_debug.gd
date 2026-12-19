extends Node
func _ready() -> void:
	await get_tree().process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(0.5).timeout
	await main._start(true)
	for i in 60:
		if main.dialogue.is_open():
			main.dialogue._skip_all()
		await get_tree().create_timer(0.1).timeout
	print("blocked ", Game.ui_blocked, " override ", main.rig.override_cam)
	for t in 8:
		Controls.touch_move = Vector2(1, 0) if t < 4 else Vector2.ZERO
		await get_tree().create_timer(0.3).timeout
		var arm: SpringArm3D = main.rig.arm
		print("pl ", main.player.global_position.snapped(Vector3.ONE * 0.1), " rig ", main.rig.global_position.snapped(Vector3.ONE * 0.1), " hit ", snappedf(arm.get_hit_length(), 0.01), " len ", snappedf(arm.spring_length, 0.01), " cam ", main.rig.cam.global_position.snapped(Vector3.ONE * 0.1))
	get_tree().quit()
