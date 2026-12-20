## Cena principal: menu, troca de mapas com transição, jogador + câmera, interface,
## cenas da história (cutscenes), derrota e fim de capítulo.
extends Node

const MAPS := {
	"vila": "res://scripts/maps/vila.gd",
	"bosque": "res://scripts/maps/bosque.gd",
	"templo": "res://scripts/maps/templo.gd",
	"brasa": "res://scripts/maps/brasa.gd",
	"neve": "res://scripts/maps/neve.gd",
}

var map: MapBase
var player: Player
var rig: CameraRig
var ui: CanvasLayer
var hud: Hud
var touch: TouchControls
var dialogue: DialogueBox
var fade: ColorRect
var overlay: Control       # tela de menu aberta (pausa, loja, etc.)
var evo: EvolutionMenu
var menu_screen: Control
var _menu_cam: Camera3D
var _menu_t := 0.0
var _changing := false
var _cut_actor: Node3D
var ally: Ally

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menus e transições funcionam com o jogo pausado
	get_viewport().scaling_3d_scale = Settings.render_scale()
	Events.settings_changed.connect(func(): get_viewport().scaling_3d_scale = Settings.render_scale())
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud = Hud.new()
	hud.visible = false
	ui.add_child(hud)
	touch = TouchControls.new()
	ui.add_child(touch)
	dialogue = DialogueBox.new()
	ui.add_child(dialogue)
	evo = EvolutionMenu.new()
	evo.visible = false
	ui.add_child(evo)
	evo.closed.connect(_close_overlay)
	fade = ColorRect.new()
	fade.color = Color(0.01, 0.01, 0.04, 1.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	touch.blocked_rects = [hud.minimap]
	hud.pause_pressed.connect(open_pause)
	hud.menu_pressed.connect(func(): open_evolution(""))
	Events.request_cutscene.connect(_on_cutscene)
	Events.player_died.connect(_on_player_died)
	Events.open_shop.connect(func(_id): _open_overlay(Screens.shop(_close_overlay)))
	Events.chapter_completed.connect(func(c): _chapter_end.call_deferred(c))
	Events.quests_changed.connect(_sync_ally)
	_show_main_menu()

# ------------------------------------------------------------------ menu principal
func _show_main_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Game.playing = false
	Game.ui_blocked = 0
	hud.visible = false
	_clear_world()
	# cenário de fundo: a vila ao entardecer, com a câmera girando devagar
	Game.profile = Game.new_profile()
	Game.profile.time = 18.2
	Game._bind()
	map = (load(MAPS.vila) as GDScript).new()
	map.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(map)
	_menu_cam = Camera3D.new()
	_menu_cam.fov = 55
	add_child(_menu_cam)
	_menu_cam.current = true
	Audio.music("music_menu")
	Audio.ambience("")
	menu_screen = Screens.main_menu(_continue, _new_game_ask, func(): _open_overlay(Screens.settings(_close_overlay)), func(): _open_overlay(Screens.credits(_close_overlay)))
	ui.add_child(menu_screen)
	ui.move_child(menu_screen, 0)
	_fade_in()

func _process(delta: float) -> void:
	if _menu_cam and is_instance_valid(_menu_cam):
		_menu_t += delta * 0.05
		_menu_cam.position = Vector3(sin(_menu_t) * 30.0, 12.0, cos(_menu_t) * 30.0)
		_menu_cam.look_at(Vector3(0, 2.0, 0))
	if Game.playing and not get_tree().paused and Game.ui_blocked == 0 and overlay == null:
		if Controls.consume("pause"):
			open_pause()
		elif Controls.consume("menu"):
			open_evolution("")

func _new_game_ask() -> void:
	if SaveSystem.has_save():
		_open_overlay(Screens.confirm("Começar um novo jogo apaga o progresso salvo. Tem certeza?", "Apagar e começar", func():
			_close_overlay()
			_start(true), _close_overlay))
	else:
		_start(true)

func _continue() -> void:
	_start(false)

func _start(new_game: bool) -> void:
	await _fade_out()
	if menu_screen:
		menu_screen.queue_free()
		menu_screen = null
	if new_game:
		Game.start_new_game()
	elif not Game.continue_game():
		Events.toast.emit("Não foi possível carregar o save.", "red")
		Game.start_new_game()
	_clear_world()
	_spawn_player()
	_load_map(Game.current_map, Game.pending_spawn)
	hud.visible = true
	Events.stats_changed.emit()
	Events.objective_changed.emit()
	_fade_in()
	if new_game:
		Events.request_cutscene.emit("prologo")

func _clear_world() -> void:
	if map and is_instance_valid(map):
		map.queue_free()
		remove_child(map)
	map = null
	if _menu_cam and is_instance_valid(_menu_cam):
		_menu_cam.queue_free()
	_menu_cam = null
	if player and is_instance_valid(player):
		player.queue_free()
		rig.queue_free()
	player = null
	rig = null
	Game.player = null

func _spawn_player() -> void:
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	rig = CameraRig.new()
	rig.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rig)
	rig.target = player
	player.rig = rig

# ------------------------------------------------------------------ mapas
func _load_map(id: String, spawn: String) -> void:
	if not MAPS.has(id):
		id = "vila"
		spawn = "inicio"
	if map and is_instance_valid(map):
		map.queue_free()
		remove_child(map)
	for e in get_tree().get_nodes_in_group("projectiles"):
		e.queue_free()
	map = (load(MAPS[id]) as GDScript).new()
	map.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(map)
	move_child(map, 0)
	map.portal_entered.connect(change_map)
	Game.current_map = id
	var pos := Vector3.ZERO
	var yaw := 0.0
	if spawn == "salvo" and (Game.profile.location.pos as Array).size() == 3:
		var p: Array = Game.profile.location.pos
		pos = Vector3(p[0], p[1] + 0.3, p[2])
	elif map.spawns.has(spawn):
		pos = map.spawns[spawn][0]
		yaw = map.spawns[spawn][1]
	elif map.spawns.has("respawn"):
		pos = map.spawns.respawn[0]
	player.global_position = pos + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	player.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	rig.yaw = yaw
	rig.snap()
	Events.map_entered.emit(id)
	Game.discover(id, map.title)
	ally = null           # a aliada antiga saiu junto com o mapa anterior
	_sync_ally()

func change_map(to_map: String, spawn: String) -> void:
	if _changing:
		return
	_changing = true
	Game.ui_blocked += 1
	Game.save_game("saindo da região")
	await _fade_out()
	_load_map(to_map, spawn)
	Game.save_game("nova região")
	Game.ui_blocked = maxi(0, Game.ui_blocked - 1)
	_changing = false
	hud.show_banner(map.title, "", UiKit.CYAN, 1.6)
	_fade_in()

## Isuzu acompanha o jogador depois da missão "A Última Hayari".
func _sync_ally() -> void:
	if not Game.playing or map == null or player == null:
		return
	var want := Game.has_flag("isuzu_aliada")
	if want and (ally == null or not is_instance_valid(ally)):
		var at := player.global_position - player.facing * 2.0
		for n in get_tree().get_nodes_in_group("npcs"):
			if n.npc_id == "isuzu":
				at = n.global_position
				n.queue_free()
		ally = Ally.new().setup("isuzu", "isuzu")
		map.add_child(ally)
		ally.global_position = at + Vector3(0, 0.3, 0)
	elif not want and ally and is_instance_valid(ally):
		ally.queue_free()
		ally = null

func _fade_out(dur := 0.35) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(fade, "color:a", 1.0, dur)
	await tw.finished

func _fade_in(dur := 0.45) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(fade, "color:a", 0.0, dur)
	tw.tween_callback(func(): fade.mouse_filter = Control.MOUSE_FILTER_IGNORE)

# ------------------------------------------------------------------ menus durante o jogo
func _open_overlay(c: Control) -> void:
	if overlay and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = c
	ui.add_child(c)
	ui.move_child(c, ui.get_child_count() - 2)  # abaixo do fade
	touch.reset()
	Controls.clear()
	if Game.playing:
		get_tree().paused = true

func _close_overlay() -> void:
	if overlay and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	evo.visible = false
	Controls.clear()
	if Game.playing and not dialogue.is_open():
		get_tree().paused = false

func open_pause() -> void:
	if not Game.playing or overlay:
		return
	_open_overlay(Screens.pause(_close_overlay, func(): _close_overlay(); open_evolution(""),
		func(): _open_overlay(Screens.settings(func(): _close_overlay(); open_pause())), _save_and_quit))

func open_evolution(tab: String) -> void:
	if not Game.playing:
		return
	if overlay and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = evo
	evo.visible = true
	ui.move_child(evo, ui.get_child_count() - 2)
	touch.reset()
	Controls.clear()
	get_tree().paused = true
	evo.open(tab)

func _save_and_quit() -> void:
	Game.save_game("menu")
	_close_overlay()
	await _fade_out()
	_show_main_menu()

# ------------------------------------------------------------------ derrota
func _on_player_died() -> void:
	await get_tree().create_timer(1.4, true, false, true).timeout
	if not Game.playing:
		return
	Engine.time_scale = 1.0
	_open_overlay(Screens.game_over(_retry))

func _retry() -> void:
	_close_overlay()
	await _fade_out()
	Game.hp = Game.d.max_hp
	Game.chakra = Game.d.max_chakra
	Game.in_combat_lock = 0
	Events.boss_bar.emit(false, "", 0, 1)
	player.revive()
	_load_map(Game.current_map, "respawn")
	Events.vitals_changed.emit()
	Game.save_game("renascer")
	_fade_in()

func _chapter_end(chapter: int) -> void:
	await get_tree().create_timer(0.6, true, false, true).timeout
	Audio.sfx("chapter")
	Audio.music("music_menu")
	_open_overlay(Screens.chapter_end(chapter, func():
		_close_overlay()
		map._play_music()))

# ------------------------------------------------------------------ cenas da história
func _on_cutscene(id: String) -> void:
	Game.ui_blocked += 1
	Controls.clear()
	touch.reset()
	hud.letterbox(true)
	var pp := player.global_position if player else Vector3.ZERO
	match id:
		"prologo":
			fade.color.a = 1.0
			hud.show_banner("VILA DE AOKIRI", "Capítulo 1 — O Despertar", UiKit.CYAN, 3.0)
			rig.cinematic(Vector3(18, 14, 22), Vector3(0, 2, 0), 0.01)
			_fade_in(1.2)
			_pan(Vector3(-20, 10, 24), Vector3(-6, 2, 0), 9.0)
		"m2_intro":
			_flash(Color(1.0, 0.4, 0.2, 0.6))
			Audio.sfx("explosion")
			Audio.music("music_combate")
			rig.cinematic(Vector3(8, 6, 18), Vector3(0, 2, 32), 1.2)
		"m2_despertar":
			_flash(Color(1, 1, 1, 0.9))
			Audio.sfx("pulse")
			Fx.explosion(pp + Vector3(0, 1, 0), 3.5, Color(0.5, 0.85, 1.0))
			Fx.burst(pp + Vector3(0, 1, 0), Color(0.6, 0.9, 1.0), 50, 5.0, 1.2, 1.5, 2.0)
			player.model.play("special", 0.1, 0.7, true)
			rig.cinematic(pp + player.facing * 3.0 + Vector3(0, 1.4, 0), pp + Vector3(0, 1.2, 0), 1.0)
		"m10_final":
			_flash(Color(1.0, 0.55, 0.2, 0.7))
			Audio.sfx("explosion")
			var fx_pos := pp + player.facing * 7.0
			Fx.pillar(fx_pos, Color(1.0, 0.55, 0.2), 16.0, 1.6, 2.0)
			Fx.burst(fx_pos + Vector3(0, 1.5, 0), Color(1.0, 0.6, 0.3), 70, 6.0, 2.5, 1.4, 4.0)
			rig.cinematic(pp - player.facing * 3.0 + Vector3(2.0, 2.2, 0), fx_pos + Vector3(0, 2.0, 0), 2.0)
		"m15_final":
			_flash(Color(0.6, 0.45, 1.0, 0.7))
			Audio.sfx("explosion")
			var sp := pp + player.facing * 6.0
			Fx.pillar(sp, Color(0.6, 0.45, 1.0), 18.0, 1.6, 2.2)
			Fx.burst(sp + Vector3(0, 1.5, 0), Color(0.65, 0.5, 1.0), 70, 5.0, 2.5, 1.4, 3.0)
			Fx.burst(sp + Vector3(0, 0.5, 0), Color(0.6, 0.9, 1.0), 30, 2.0, 2.0, 1.0, 1.0)
			rig.cinematic(pp - player.facing * 3.0 + Vector3(-2.0, 2.4, 0), sp + Vector3(0, 1.6, 0), 2.2)
		"m5_final":
			var f := player.facing
			_cut_actor = CharModel.new()
			add_child(_cut_actor)
			(_cut_actor as CharModel).setup("sairen", 0.014)
			_cut_actor.global_position = pp + f * 6.0
			_cut_actor.rotation.y = atan2(-f.x, -f.z)
			(_cut_actor as CharModel).play("idle")
			Fx.burst(_cut_actor.global_position + Vector3(0, 1, 0), Color(0.7, 0.6, 1.0), 40, 3.0, 1.0)
			rig.cinematic(pp - f * 2.0 + Vector3(1.2, 1.8, 0), pp + f * 6.0 + Vector3(0, 1.2, 0), 1.5)
	await get_tree().create_timer(0.4, true, false, true).timeout
	dialogue.show_dialogue(id, func(): _end_cutscene(id))

func _pan(to_pos: Vector3, look: Vector3, dur: float) -> void:
	await get_tree().create_timer(0.1, true, false, true).timeout
	if rig:
		rig.cinematic(to_pos, look, dur)

func _end_cutscene(id: String) -> void:
	if id == "m5_final" and _cut_actor:
		Fx.burst(_cut_actor.global_position + Vector3(0, 1, 0), Color(0.7, 0.6, 1.0), 40, 4.0, 0.8)
		_cut_actor.queue_free()
		_cut_actor = null
	if id == "m2_despertar":
		Audio.music("music_noite")
	hud.letterbox(false)
	if rig:
		rig.end_cinematic()
	Game.ui_blocked = maxi(0, Game.ui_blocked - 1)
	Events.cutscene_finished.emit(id)
	if id == "prologo" and Game.quests.is_active("m1") and int(Game.quests.state.active.m1.stage) == 0:
		dialogue.show_dialogue("m1_start")

func _flash(c: Color) -> void:
	hud._flash(c, 0.6)
