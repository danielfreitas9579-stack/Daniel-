## Controles de toque (Android): joystick dinâmico à esquerda, arrastar à direita gira a câmera,
## botões grandes à direita com recarga visível. Suporta vários dedos ao mesmo tempo.
## O tamanho segue Settings.controls_scale (ajustável em Configurações).
class_name TouchControls
extends Control

const JOY_R := 90.0
var _fingers: Dictionary = {}       # índice do dedo -> "joy" | "cam" | nome do botão
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _joy_active := false
var _buttons: Array = []            # {id, label, pos, r, skill}
var interact_visible := false
var _interact_text := ""
var blocked_rects: Array[Control] = []   # áreas do HUD onde o toque não vira controle

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.interact_hint.connect(_on_hint)
	Events.settings_changed.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _on_hint(t: String) -> void:
	_interact_text = t
	interact_visible = t != ""

func _layout() -> void:
	var s := Settings.controls_scale
	var vs := get_viewport_rect().size
	var a := Vector2(vs.x - 150 * s, vs.y - 150 * s)
	var arc := 150.0 * s
	_buttons = [
		{ "id": "attack", "label": "ATACAR", "pos": a, "r": 70.0 * s },
		{ "id": "dodge", "label": "ESQUIVA", "pos": a + Vector2.from_angle(deg_to_rad(175)) * arc, "r": 43.0 * s, "cd": "dodge" },
		{ "id": "skill1", "label": "VENTO", "pos": a + Vector2.from_angle(deg_to_rad(210)) * arc, "r": 43.0 * s, "skill": "lamina_vento", "cd": "skill1" },
		{ "id": "skill2", "label": "ESFERA", "pos": a + Vector2.from_angle(deg_to_rad(245)) * arc, "r": 43.0 * s, "skill": "esfera_chakra", "cd": "skill2" },
		{ "id": "skill3", "label": "LANÇA", "pos": a + Vector2.from_angle(deg_to_rad(280)) * arc, "r": 43.0 * s, "skill": "lanca_celeste", "cd": "skill3" },
		{ "id": "special", "label": "PULSO", "pos": a + Vector2.from_angle(deg_to_rad(315)) * arc, "r": 45.0 * s, "skill": "pulso_celeste", "cd": "special" },
		{ "id": "jump", "label": "PULO", "pos": Vector2(vs.x - 400 * s, vs.y - 70 * s), "r": 40.0 * s },
		{ "id": "block", "label": "DEFESA", "pos": Vector2(vs.x - 410 * s, vs.y - 175 * s), "r": 40.0 * s },
		{ "id": "interact", "label": "FALAR", "pos": Vector2(vs.x - 150 * s, vs.y - 400 * s), "r": 46.0 * s },
	]
	queue_redraw()

func _active() -> bool:
	return visible and Game.ui_blocked == 0 and not get_tree().paused

func _btn_at(p: Vector2) -> Dictionary:
	for b in _buttons:
		if b.id == "interact" and not interact_visible:
			continue
		if p.distance_to(b.pos) <= float(b.r) * 1.15:
			return b
	return {}

func _over_hud(p: Vector2) -> bool:
	for c in blocked_rects:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().grow(8).has_point(p):
			return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if not _active() or _over_hud(t.position):
				return
			var b := _btn_at(t.position)
			if not b.is_empty():
				_fingers[t.index] = b.id
				Controls.press(str(b.id))
				get_viewport().set_input_as_handled()
			elif t.position.x < get_viewport_rect().size.x * 0.42:
				_fingers[t.index] = "joy"
				_joy_active = true
				_joy_center = t.position
				_joy_pos = t.position
				Controls.touch_move = Vector2.ZERO
				get_viewport().set_input_as_handled()
			else:
				_fingers[t.index] = "cam"
			queue_redraw()
		else:
			_release(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		var role: String = _fingers.get(d.index, "")
		if role == "joy":
			_joy_pos = d.position
			var v := (_joy_pos - _joy_center) / (JOY_R * Settings.controls_scale)
			if v.length() > 1.0:
				# o centro acompanha o dedo quando passa do limite
				_joy_center = _joy_pos - v.normalized() * JOY_R * Settings.controls_scale
				v = v.normalized()
			Controls.touch_move = v if v.length() > 0.12 else Vector2.ZERO
			queue_redraw()
		elif role == "cam":
			Controls.look += d.relative * 1.4

func _release(idx: int) -> void:
	var role: String = _fingers.get(idx, "")
	_fingers.erase(idx)
	if role == "joy":
		_joy_active = false
		Controls.touch_move = Vector2.ZERO
	elif role != "" and role != "cam":
		Controls.release(role)
	queue_redraw()

## Solta tudo (ao abrir menus/diálogos), para o personagem não ficar andando sozinho.
func reset() -> void:
	for idx in _fingers.keys():
		_release(idx)
	_fingers.clear()

func _process(_delta: float) -> void:
	var show := Game.playing and Game.ui_blocked == 0
	if visible != show:
		visible = show
		if not show:
			reset()
	if visible:
		queue_redraw()

func _draw() -> void:
	var s := Settings.controls_scale
	var vs := get_viewport_rect().size
	# joystick
	var base := _joy_center if _joy_active else Vector2(190 * s, vs.y - 170 * s)
	var jr := JOY_R * s
	draw_circle(base, jr, Color(0.1, 0.12, 0.3, 0.35))
	draw_arc(base, jr, 0, TAU, 40, Color(0.5, 0.7, 1.0, 0.55), 3.0, true)
	var knob := base + Controls.touch_move * jr if _joy_active else base
	draw_circle(knob, 38 * s, Color(0.5, 0.75, 1.0, 0.55 if _joy_active else 0.3))
	var font := UiKit.font_bold if UiKit.font_bold else ThemeDB.fallback_font
	var pl := Game.player as Player
	for b in _buttons:
		if b.id == "interact" and not interact_visible:
			continue
		var p: Vector2 = b.pos
		var r: float = b.r
		var pressed := _fingers.values().has(b.id)
		var col := Color(0.35, 0.5, 1.0) if b.id != "attack" else Color(0.55, 0.35, 1.0)
		var label: String = b.label
		var locked := false
		var cd_frac := 0.0
		if b.has("skill"):
			var sk: String = b.skill
			locked = Game.skill_level(sk) <= 0
			if not locked and Game.chakra < float(Db.abilities[sk].cost):
				col = Color(0.35, 0.35, 0.45)
		if b.id == "interact":
			col = Color(0.3, 0.8, 0.6)
			label = _interact_text.to_upper().substr(0, 10)
		if b.id == "special" and pl and Game.skill_level("ceu_partido") > 0 and Game.chakra >= float(Game.d.get("max_chakra", 999)) - 0.5 and pl.cooldowns.get("secret", 0.0) <= 0.0:
			col = Color(1.0, 0.78, 0.3)
			label = "SEGURE!"
		if b.has("cd") and pl:
			var mx := _cd_max(str(b.cd))
			if mx > 0.0:
				cd_frac = clampf(float(pl.cooldowns.get(b.cd, 0.0)) / mx, 0.0, 1.0)
		var fill := Color(col.r, col.g, col.b, 0.55 if pressed else 0.32)
		draw_circle(p, r, Color(0.04, 0.04, 0.1, 0.45))
		draw_circle(p, r, fill)
		draw_arc(p, r, 0, TAU, 36, Color(col.lightened(0.4), 0.85), 3.0, true)
		if cd_frac > 0.0:
			var pts := PackedVector2Array([p])
			var steps := 24
			for i in steps + 1:
				var a := -PI * 0.5 + TAU * cd_frac * i / steps
				pts.append(p + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color(0, 0, 0, 0.55))
		if locked:
			label = "---"
		var fs := int((22 if b.id == "attack" else 15) * s)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string_outline(font, p + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0.05, 0.8))
		draw_string(font, p + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

func _cd_max(slot: String) -> float:
	match slot:
		"skill1": return float(Db.abilities.lamina_vento.cooldown)
		"skill2": return float(Db.abilities.esfera_chakra.cooldown)
		"skill3": return float(Db.abilities.lanca_celeste.cooldown)
		"special": return float(Db.abilities.pulso_celeste.cooldown)
		"dodge": return float(Db.abilities.passo_relampago.cooldown)
	return 0.0
