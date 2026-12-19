## Câmera em terceira pessoa: segue o jogador suavemente, gira por arrasto
## (dedo na tela ou botão direito do mouse) e não atravessa paredes (SpringArm3D).
class_name CameraRig
extends Node3D

var target: Node3D
var yaw := 0.0
var pitch := deg_to_rad(-18.0)
var distance := 5.6
var height := 1.35
var cam: Camera3D
var arm: SpringArm3D
var _pitch_node: Node3D
var _shake := 0.0
var override_cam := false   # cenas cinematográficas assumem a câmera
var _cine_tw: Tween

func _ready() -> void:
	top_level = true
	_pitch_node = Node3D.new()
	add_child(_pitch_node)
	arm = SpringArm3D.new()
	arm.spring_length = distance
	arm.collision_mask = 1 | 8   # mundo e NPCs (não atravessa pessoas)
	arm.margin = 0.3
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	arm.shape = sph
	_pitch_node.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = Settings.view_distance() + 30.0
	cam.current = true
	arm.add_child(cam)

func snap() -> void:
	if target:
		global_position = target.global_position + Vector3(0, height, 0)

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if override_cam:
		return
	var l := Controls.take_look()
	var sens := 0.0045 * Settings.camera_sensitivity
	yaw -= l.x * sens
	pitch = clampf(pitch - l.y * sens, deg_to_rad(-55.0), deg_to_rad(12.0))
	rotation = Vector3(0, yaw, 0)
	_pitch_node.rotation = Vector3(pitch, 0, 0)
	var want := target.global_position + Vector3(0, height, 0)
	global_position = global_position.lerp(want, 1.0 - exp(-12.0 * delta))
	arm.spring_length = lerpf(arm.spring_length, distance, 1.0 - exp(-4.0 * delta))
	if _shake > 0.0:
		cam.h_offset = randf_range(-1, 1) * _shake * 0.15
		cam.v_offset = randf_range(-1, 1) * _shake * 0.15
		_shake = maxf(0.0, _shake - delta * 4.0)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)

## Direções planas da câmera (para mover o personagem em relação à visão).
func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func flat_right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))

func face_direction(dir: Vector3) -> void:
	if dir.length() > 0.01:
		yaw = atan2(-dir.x, -dir.z)

## Cena cinematográfica: move a câmera até um ponto olhando para um alvo.
func cinematic(pos: Vector3, look_at_pos: Vector3, dur := 1.2) -> void:
	override_cam = true
	if _cine_tw and _cine_tw.is_valid():
		_cine_tw.kill()
	var from := cam.global_transform
	var to := Transform3D(Basis(), pos).looking_at(look_at_pos, Vector3.UP)
	_cine_tw = create_tween()
	_cine_tw.set_ignore_time_scale(true)
	_cine_tw.tween_method(func(t): if override_cam: cam.global_transform = from.interpolate_with(to, t), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func end_cinematic() -> void:
	if _cine_tw and _cine_tw.is_valid():
		_cine_tw.kill()
	override_cam = false
	cam.transform = Transform3D.IDENTITY
