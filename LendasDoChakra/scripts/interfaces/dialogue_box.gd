## Caixa de diálogo: nome do personagem colorido, texto letra por letra, toque para avançar.
## Pausa os controles do jogo (Game.ui_blocked) enquanto estiver aberta.
class_name DialogueBox
extends Control

var _queue: Array = []           # [{lines, done}]
var _lines: Array = []
var _id := ""
var _i := 0
var _done := Callable()
var _shown := 0.0
var _open := false
var panel: PanelContainer
var name_lbl: Label
var text_lbl: Label
var hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiKit.theme()
	panel = UiKit.panel(Color(0.04, 0.04, 0.11, 0.94), Color(UiKit.VIOLET, 0.8))
	panel.custom_minimum_size = Vector2(980, 170)
	UiKit.place(panel, Vector2(0.5, 1.0), Vector2(-490, -195), Vector2(980, 170))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_input)
	var v := UiKit.vbox(6)
	name_lbl = UiKit.label("", 28, UiKit.CYAN, UiKit.font_title)
	text_lbl = UiKit.label("", 27, UiKit.TEXT)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.custom_minimum_size = Vector2(930, 88)
	text_lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	hint = UiKit.label("toque para continuar »", 18, UiKit.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(name_lbl)
	v.add_child(text_lbl)
	v.add_child(hint)
	panel.add_child(v)
	add_child(panel)
	var skip := UiKit.button("Pular »", _skip_all, 0, 20)
	skip.custom_minimum_size = Vector2(130, 44)
	UiKit.place(skip, Vector2(0.5, 1.0), Vector2(360, -245), Vector2(130, 44))
	add_child(skip)
	visible = false
	Events.request_dialogue.connect(show_dialogue)

func is_open() -> bool:
	return _open

func show_dialogue(id: String, on_done: Callable = Callable()) -> void:
	var lines: Array = Db.lines.get(id, [])
	if lines.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	_queue.append({ "id": id, "lines": lines, "done": on_done })
	if not _open:
		_next_request()

func _next_request() -> void:
	if _queue.is_empty():
		_close()
		return
	var r: Dictionary = _queue.pop_front()
	_lines = r.lines
	_id = str(r.get("id", ""))
	_done = r.done
	_i = 0
	if not _open:
		_open = true
		visible = true
		Game.ui_blocked += 1
		Controls.clear()
		panel.modulate.a = 0.0
		create_tween().set_ignore_time_scale(true).tween_property(panel, "modulate:a", 1.0, 0.2)
	_show_line()

func _show_line() -> void:
	var l: Array = _lines[_i]
	var sp: Dictionary = Db.speakers.get(str(l[0]), {})
	var nm := str(sp.get("name", ""))
	name_lbl.text = nm
	name_lbl.visible = nm != ""
	name_lbl.add_theme_color_override("font_color", Color(str(sp.get("color", "#9fdcff"))))
	text_lbl.text = str(l[1])
	text_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0) if nm == "" else UiKit.TEXT)
	_shown = 0.0
	text_lbl.visible_characters = 0
	Audio.voice_line(_id, _i)

func _process(delta: float) -> void:
	if not _open:
		return
	if text_lbl.visible_characters >= 0 and text_lbl.visible_characters < text_lbl.get_total_character_count():
		_shown += delta * 55.0
		text_lbl.visible_characters = int(_shown)
	hint.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	if Controls.consume("attack") or Controls.consume("interact") or Input.is_action_just_pressed("ui_accept"):
		_advance()

func _on_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		_advance()
		accept_event()

func _advance() -> void:
	if text_lbl.visible_characters >= 0 and text_lbl.visible_characters < text_lbl.get_total_character_count():
		text_lbl.visible_characters = -1
		return
	Audio.sfx("ui", 0.05, -10.0)
	_i += 1
	if _i >= _lines.size():
		var cb := _done
		_done = Callable()
		if cb.is_valid():
			cb.call()
		_next_request()
	else:
		_show_line()

func _skip_all() -> void:
	_i = _lines.size() - 1
	text_lbl.visible_characters = -1
	_advance()

func _close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	Audio.stop_voice()
	Game.ui_blocked = maxi(0, Game.ui_blocked - 1)
	Controls.clear()
