## NPC com nome, aparência, diálogos, missões e rotina diária.
## Rotina: lista de {from, to, pos} em horas do jogo; fora dos horários ele vai para "casa" (some à noite).
class_name Npc
extends Node3D

var npc_id := "aldeao"
var model_name := "aldeao"
var display_name := ""
var idle_line := ""
var night_line := ""
var merchant := false
var routine: Array = []          # [{from, to, pos}]
var cond := Callable()           # se definido, o NPC só aparece quando cond.call() == true
var home := Vector3.ZERO
var model: CharModel
var _target := Vector3.ZERO
var _icon: Label3D
var _name: Label3D
var _talking := false
var _wander_t := 0.0
var _body: StaticBody3D

func setup(id: String, model_id: String, pos: Vector3, opts := {}) -> Npc:
	npc_id = id
	model_name = model_id
	position = pos
	home = pos
	display_name = str(Db.speakers.get(id, {}).get("name", opts.get("name", id)))
	if opts.has("name"):
		display_name = str(opts.name)
	idle_line = str(opts.get("idle", id + "_idle"))
	night_line = str(opts.get("night", ""))
	merchant = bool(opts.get("merchant", false))
	routine = opts.get("routine", [])
	cond = opts.get("cond", Callable())
	return self

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npcs")
	model = CharModel.new()
	add_child(model)
	model.setup(model_name, 0.014)
	model.play("idle")
	_body = StaticBody3D.new()
	_body.collision_layer = 8
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	_body.add_child(cs)
	add_child(_body)
	_name = _label(display_name, 2.2, 40, Color(0.85, 0.95, 1.0))
	_icon = _label("!", 2.65, 110, Color(1.0, 0.82, 0.25))
	_icon.font = load("res://assets/fonts/RussoOne-Regular.ttf")
	Events.quests_changed.connect(_refresh_icon)
	Events.objective_changed.connect(_refresh_icon)
	_refresh_icon()
	_target = _routine_pos()
	position = _target

func _label(t: String, y: float, fs: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	l.font_size = fs
	l.pixel_size = 0.006
	l.outline_size = 10
	l.modulate = c
	l.position.y = y
	add_child(l)
	return l

func _refresh_icon() -> void:
	if _icon == null:
		return
	var st := quest_state()
	_icon.visible = st != ""
	_icon.text = "!" if st == "new" else "?"
	_icon.modulate = Color(1.0, 0.82, 0.25) if st == "new" else Color(0.5, 0.85, 1.0)

## "new" = tem missão para dar; "talk" = objetivo pede para falar com ele; "" = nada.
func quest_state() -> String:
	for id in Game.quests.state.active.keys():
		var o: Dictionary = Game.quests.objective(id)
		if o.get("type", "") == "talk" and str(o.get("target", "")) == npc_id:
			return "talk"
	for id in Db.quests.keys():
		var q: Dictionary = Db.quests[id]
		if str(q.get("giver", "")) == npc_id and not q.get("auto_start", false) and Game.quests.can_start(id):
			return "new"
	return ""

func _routine_pos() -> Vector3:
	var t := float(Game.profile.get("time", 12.0))
	for r in routine:
		var a := float(r.from)
		var b := float(r.to)
		var inside := (t >= a and t < b) if a <= b else (t >= a or t < b)
		if inside:
			return r.pos
	return home

func _process(delta: float) -> void:
	if _talking:
		return
	# à noite, aldeões comuns vão para casa (somem), exceto quem tem algo para o jogador
	var hide: bool = routine.size() > 0 and Game.is_night() and quest_state() == "" and not merchant and night_line == ""
	if cond.is_valid() and not bool(cond.call()):
		hide = true
	visible = not hide
	_body.process_mode = Node.PROCESS_MODE_DISABLED if hide else Node.PROCESS_MODE_INHERIT
	if hide:
		return
	_wander_t -= delta
	if _wander_t <= 0.0:
		_wander_t = randf_range(4.0, 8.0)
		var base := _routine_pos()
		_target = base + (Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)) if routine.size() > 0 else Vector3.ZERO)
	var to := _target - position
	to.y = 0
	if to.length() > 0.3:
		var step := to.normalized() * minf(2.0 * delta, to.length())
		position += step
		model.rotation.y = lerp_angle(model.rotation.y, atan2(to.x, to.z), 1.0 - exp(-8.0 * delta))
		model.play("walk")
	else:
		model.play("idle")

func prompt() -> String:
	if merchant and quest_state() == "":
		return "Loja"
	return "Falar"

func interact() -> void:
	if _talking:
		return
	_talking = true
	var pl := Game.player
	if pl:
		var to := pl.global_position - global_position
		model.rotation.y = atan2(to.x, to.z)
	model.play("talk")
	var r := Game.npc_interaction(npc_id)
	var done := func():
		_talking = false
		model.play("idle")
		_refresh_icon()
	if not r.is_empty():
		var after: Callable = r.after
		if str(r.dialogue) != "":
			Events.request_dialogue.emit(str(r.dialogue), func():
				after.call()
				done.call())
		else:
			after.call()
			done.call()
		return
	var line := night_line if (night_line != "" and Game.is_night()) else idle_line
	if merchant:
		Events.request_dialogue.emit(line, func():
			done.call()
			Events.open_shop.emit(npc_id))
	elif Db.lines.has(line):
		Events.request_dialogue.emit(line, done)
	else:
		done.call()
