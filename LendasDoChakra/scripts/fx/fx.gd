## Efeitos visuais leves: faíscas de impacto, poeira, explosões, ondas de choque,
## números de dano, rastros. A quantidade de partículas segue a qualidade gráfica.
class_name Fx
extends RefCounted

static var _quad_mat: StandardMaterial3D
static var _quad: QuadMesh

static func _particle_mesh() -> QuadMesh:
	if _quad == null:
		_quad_mat = StandardMaterial3D.new()
		_quad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_quad_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_quad_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_quad_mat.vertex_color_use_as_albedo = true
		_quad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_quad_mat.no_depth_test = false
		_quad = QuadMesh.new()
		_quad.size = Vector2(0.22, 0.22)
		_quad.material = _quad_mat
	return _quad

static func _root() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene if tree else null

static func _free_later(n: Node, sec: float) -> void:
	n.get_tree().create_timer(sec, false).timeout.connect(n.queue_free)

## Explosão de partículas em um ponto.
static func burst(pos: Vector3, color: Color, amount := 16, speed := 5.0, life := 0.45, size := 1.0, gravity := -6.0) -> void:
	var root := _root()
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.amount = maxi(2, int(amount * Settings.particles_mult()))
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.mesh = _particle_mesh()
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.3 * size
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, life + 0.3)

static func hit(pos: Vector3, crit := false) -> void:
	burst(pos, Color(1.0, 0.95, 0.6) if crit else Color(0.75, 0.9, 1.0), 22 if crit else 12, 7.0 if crit else 5.0, 0.35, 1.2 if crit else 0.9)

static func dust(pos: Vector3, amount := 8) -> void:
	burst(pos + Vector3(0, 0.1, 0), Color(0.75, 0.7, 0.62, 0.55), amount, 2.0, 0.6, 1.6, 0.5)

## Esfera de energia que cresce e some + anel no chão + flash de luz.
static func explosion(pos: Vector3, radius: float, color: Color) -> void:
	var root := _root()
	if root == null:
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 16; sm.rings = 8
	mi.mesh = sm
	var mat := Visuals.energy(color, 2.2)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 2.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.45)
	_free_later(mi, 0.5)
	shockwave(pos, radius * 1.2, color, 0.45)
	burst(pos + Vector3(0, 0.4, 0), color.lightened(0.3), 30, radius * 3.0, 0.6, 1.4, -2.0)
	if Settings.quality >= 1:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 4.0
		l.omni_range = radius * 3.0
		root.add_child(l)
		l.global_position = pos + Vector3(0, 1, 0)
		l.create_tween().tween_property(l, "light_energy", 0.0, 0.4)
		_free_later(l, 0.45)

## Anel que se expande no chão.
static func shockwave(pos: Vector3, radius: float, color: Color, dur := 0.4) -> void:
	var root := _root()
	if root == null:
		return
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	var mat := Visuals.ring(color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.06, 0)
	mi.scale = Vector3(0.1, 1, 0.1)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 1, radius), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v): mat.set_shader_parameter("fade", v), 1.0, 0.0, dur)
	_free_later(mi, dur + 0.05)

## Número de dano flutuante.
static func number(pos: Vector3, text: String, color: Color, big := false) -> void:
	var root := _root()
	if root == null:
		return
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0022 if big else 0.0016
	l.font_size = 48
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = Color(0.05, 0.03, 0.1)
	l.font = load("res://assets/fonts/RussoOne-Regular.ttf")
	root.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.1, 0), 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.35)
	if big:
		l.scale = Vector3.ONE * 1.6
		tw.tween_property(l, "scale", Vector3.ONE, 0.25)
	_free_later(l, 0.85)

## Rastro fantasma (Passo Relâmpago).
static func afterimage(pos: Vector3, yaw: float, color: Color) -> void:
	var root := _root()
	if root == null:
		return
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.3; cm.height = 1.5; cm.radial_segments = 10; cm.rings = 4
	mi.mesh = cm
	var mat := Visuals.energy(color, 1.2)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.8, 0)
	mi.rotation.y = yaw
	mi.create_tween().tween_method(func(v): mat.set_shader_parameter("fade", v), 0.8, 0.0, 0.35)
	_free_later(mi, 0.4)

## Disco de aviso no chão que enche até o golpe (telegrafia de ataques de área).
static func warning(pos: Vector3, radius: float, time: float, color := Color(1.0, 0.25, 0.15)) -> void:
	var root := _root()
	if root == null:
		return
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	var mat := Visuals.ring(color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.05, 0)
	mi.scale = Vector3(radius, 1, radius)
	mi.create_tween().tween_method(func(v): mat.set_shader_parameter("fill", v), 0.0, 1.0, time)
	_free_later(mi, time + 0.05)
