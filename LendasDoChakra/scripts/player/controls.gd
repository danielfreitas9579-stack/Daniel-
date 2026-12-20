## Estado unificado dos controles: teclado/mouse (PC) e tela de toque (Android).
## Os botões virtuais e o teclado escrevem aqui; o jogador só lê daqui.
extends Node

const ACTIONS := ["attack", "dodge", "jump", "skill1", "skill2", "skill3", "special", "block", "interact", "pause", "menu"]
const KEYS := {
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J], "dodge": [KEY_SHIFT, KEY_K], "jump": [KEY_SPACE], "skill1": [KEY_1, KEY_U], "skill2": [KEY_2, KEY_I], "skill3": [KEY_4, KEY_Y],
	"special": [KEY_3, KEY_O], "block": [KEY_L, KEY_Q], "interact": [KEY_E, KEY_F], "pause": [KEY_ESCAPE, KEY_P], "menu": [KEY_TAB, KEY_C],
	"walk": [KEY_ALT],
}

var touch_move := Vector2.ZERO     # joystick virtual (-1..1)
var look := Vector2.ZERO           # arrasto de câmera acumulado (pixels)
var _pressed: Dictionary = {}
var _held: Dictionary = {}
var enabled := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for act in KEYS.keys():
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		for k in KEYS[act]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(act, ev)
	if not InputMap.has_action("attack_mouse"):
		InputMap.add_action("attack_mouse")

func _unhandled_input(event: InputEvent) -> void:
	for act in ACTIONS:
		if event.is_action_pressed(act, false):
			press(act)
		elif event.is_action_released(act):
			release(act)
	# PC: arrastar com o botão direito do mouse gira a câmera
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		look += (event as InputEventMouseMotion).relative

func press(act: String) -> void:
	if not enabled:
		return
	_pressed[act] = true
	_held[act] = true

func release(act: String) -> void:
	_held.erase(act)

func consume(act: String) -> bool:
	var v: bool = _pressed.get(act, false)
	_pressed.erase(act)
	return v

func held(act: String) -> bool:
	return enabled and bool(_held.get(act, false))

func clear() -> void:
	_pressed.clear()
	_held.clear()
	touch_move = Vector2.ZERO
	look = Vector2.ZERO

func take_look() -> Vector2:
	var l := look
	look = Vector2.ZERO
	return l

## Direção de movimento: x = direita, y = baixo (como o joystick).
func move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	var k := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if k.length() > 0.1:
		return k.normalized() * (0.55 if Input.is_action_pressed("walk") else 1.0)
	return touch_move.limit_length(1.0)
