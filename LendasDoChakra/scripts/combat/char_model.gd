## Modelo 3D animado de um personagem (.glb gerado em tools/make_characters.py).
## Aplica o visual anime (toon + contorno) e controla as animações com transição.
class_name CharModel
extends Node3D

const LOOPS := ["idle", "walk", "run", "talk"]
const HOLD := ["block", "jump"]

var anim: AnimationPlayer
var mats: Array[ShaderMaterial] = []
var current := ""
var _flash_tw: Tween

func setup(model_name: String, outline := 0.014, tint := Color.WHITE) -> void:
	var path := "res://assets/characters/%s.glb" % model_name
	if not ResourceLoader.exists(path):
		push_error("Modelo não encontrado: " + path)
		return
	var inst: Node = (load(path) as PackedScene).instantiate()
	add_child(inst)
	anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for n in LOOPS:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	mats = Visuals.apply_toon(inst, outline, tint)

func play(name: String, blend := 0.12, speed := 1.0, restart := false) -> void:
	if anim == null or not anim.has_animation(name):
		return
	if name == current and not restart and anim.is_playing():
		anim.speed_scale = speed
		return
	current = name
	anim.speed_scale = speed
	anim.play(name, blend)
	if restart:
		anim.seek(0.0, true)

func length(name: String) -> float:
	if anim and anim.has_animation(name):
		return anim.get_animation(name).length
	return 0.5

func flash(strength := 1.0) -> void:
	if _flash_tw and _flash_tw.is_valid():
		_flash_tw.kill()
	Visuals.set_flash(mats, strength)
	_flash_tw = create_tween()
	_flash_tw.tween_method(func(v): Visuals.set_flash(mats, v), strength, 0.0, 0.18)

func set_emission_tint(c: Color) -> void:
	for m in mats:
		m.set_shader_parameter("rim_color", c)
		m.set_shader_parameter("rim_amount", 0.6)
