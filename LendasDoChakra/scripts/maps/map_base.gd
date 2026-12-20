## Base de todos os mapas: ambiente (céu, sol, neblina, dia/noite), kit de construção
## de cenário com colisão, marcadores de missão, portais entre mapas e inimigos.
## Cada mapa (vila.gd, bosque.gd, templo.gd) só descreve o que existe nele em build().
class_name MapBase
extends Node3D

signal portal_entered(to_map: String, spawn: String)

var region_tint := Color(0, 0, 0, 0)
var light_scale := 1.0      # regiões claras (neve) usam menos luz para não estourar o branco   # cor do clima da região; alfa = intensidade
var map_id := ""
var title := ""
var music_day := "music_vila"
var music_night := "music_noite"
var ambience := ""                  # som de fundo da região (assets/audio/amb_<id>.ogg)
var indoor := false
var size := Vector2(80, 80)
var markers: Dictionary = {}        # "treino" -> Vector3 (posição dos objetivos)
var spawns: Dictionary = {}         # "entrada" -> [Vector3, yaw]
var portals: Array = []             # {pos, radius, to, spawn, label, check: Callable}
var areas: Array = []               # sub-regiões para descoberta {id, title, pos, radius}
var enemy_groups: Array = []        # {type, level, pos, count, radius, tag, night_only}
var quest_spawns: Dictionary = {}   # "ataque_vila" -> {types:[], level, points:[Vector3], tag}
var env: WorldEnvironment
var sun: DirectionalLight3D
var static_body: StaticBody3D
var prop_body: StaticBody3D       # objetos pequenos (postes, troncos): bloqueiam o jogador, não a câmera
var night_lights: Array[Node3D] = []
var _spawned_sets: Dictionary = {}
var _reach_done: Dictionary = {}
var _portal_cd := 1.0
var _area_t := 0.0
var _was_night := false
var _beacon: MeshInstance3D
var _beacon_mat: ShaderMaterial
var _sky_mat: ProceduralSkyMaterial
var _lights_budget := 6

# ------------------------------------------------------------------ ciclo de vida
func _ready() -> void:
	_lights_budget = [0, 4, 8][Settings.quality]
	static_body = StaticBody3D.new()
	static_body.collision_layer = 1
	static_body.collision_mask = 0
	add_child(static_body)
	prop_body = StaticBody3D.new()
	prop_body.collision_layer = 16
	prop_body.collision_mask = 0
	add_child(prop_body)
	_setup_env()
	build()
	_bounds()
	_make_beacon()
	_spawn_groups()
	Events.objective_changed.connect(_on_objective_changed)
	Events.settings_changed.connect(_apply_quality)
	_apply_time(true)
	_play_music()
	_on_objective_changed.call_deferred()

func build() -> void:
	pass

func _process(delta: float) -> void:
	_portal_cd = maxf(0.0, _portal_cd - delta)
	_apply_time(false)
	var pl := Game.player
	if pl == null or not is_instance_valid(pl) or Game.ui_blocked > 0:
		return
	var pp := pl.global_position
	# portais
	if _portal_cd <= 0.0:
		for p in portals:
			if Vector2(pp.x - p.pos.x, pp.z - p.pos.z).length() < float(p.radius):
				_portal_cd = 1.5
				if p.has("check") and not bool((p.check as Callable).call()):
					continue
				portal_entered.emit(str(p.to), str(p.spawn))
				return
	# marcadores do tipo "chegar até"
	for id in Game.quests.state.active.keys():
		var o: Dictionary = Game.quests.objective(id)
		if o.get("type", "") == "reach":
			var t := str(o.target)
			if t.begins_with(map_id + ":") and not _reach_done.has(id + t):
				var mp: Variant = markers.get(t.split(":")[1])
				if mp != null and pp.distance_to(mp) < 4.0:
					_reach_done[id + t] = true
					Events.marker_reached.emit(t)
	# descoberta de sub-regiões
	_area_t -= delta
	if _area_t <= 0.0:
		_area_t = 0.5
		for a in areas:
			if pp.distance_to(a.pos) < float(a.radius):
				Game.discover(str(a.id), str(a.title))
	# farol do objetivo
	if _beacon and _beacon.visible:
		_beacon_mat.set_shader_parameter("fade", 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.004))

# ------------------------------------------------------------------ ambiente e dia/noite
func _setup_env() -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sun_angle_max = 20.0
	sky.sky_material = _sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.92
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.06
	e.glow_enabled = Settings.quality >= 2
	e.glow_intensity = 0.6
	e.glow_bloom = 0.1
	e.fog_enabled = Settings.fog()
	e.fog_light_color = Color(0.55, 0.6, 0.78)
	e.fog_density = 0.006
	e.fog_sky_affect = 0.25
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = Settings.shadows()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.08
	add_child(sun)

func _apply_quality() -> void:
	if env:
		env.environment.fog_enabled = Settings.fog()
		env.environment.glow_enabled = Settings.quality >= 2
	if sun:
		sun.shadow_enabled = Settings.shadows()

## Hora do dia (0–24) -> cor do sol, ângulo, céu e luzes da vila.
func _apply_time(force: bool) -> void:
	var e := env.environment
	if indoor:
		if force:
			sun.rotation_degrees = Vector3(-60, 30, 0)
			sun.light_color = Color(0.75, 0.6, 0.9)
			sun.light_energy = 0.35
			e.ambient_light_color = Color(0.35, 0.3, 0.5)
			e.ambient_light_energy = 0.7
			e.fog_light_color = Color(0.12, 0.1, 0.2)
			e.fog_density = 0.03
			_sky_mat.sky_top_color = Color(0.05, 0.04, 0.1)
			_sky_mat.sky_horizon_color = Color(0.12, 0.08, 0.2)
			_sky_mat.ground_horizon_color = Color(0.12, 0.08, 0.2)
			_sky_mat.ground_bottom_color = Color(0.03, 0.02, 0.06)
			for l in night_lights:
				l.visible = true
		return
	var t := float(Game.profile.get("time", 12.0))
	var night := Game.is_night()
	# 0 = meia-noite, 1 = meio-dia
	var day := clampf(sin((t - 6.0) / 12.0 * PI), -1.0, 1.0)
	if Game.has_flag("noite_forcada"):
		day = -0.8
	var k := clampf(day * 1.4 + 0.2, 0.0, 1.0)
	var dusk := clampf(1.0 - absf(day) * 3.0, 0.0, 1.0)
	var day_col := Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.6, 0.38), dusk)
	var night_col := Color(0.5, 0.58, 0.95)
	sun.light_color = night_col.lerp(day_col, k)
	sun.light_energy = lerpf(0.3, 0.9, k)
	var ang := -lerpf(25.0, 62.0, clampf(day, 0.0, 1.0)) if day > 0.0 else -40.0
	sun.rotation_degrees = Vector3(ang, 35.0 + t * 4.0, 0)
	e.ambient_light_color = Color(0.26, 0.28, 0.55).lerp(Color(0.5, 0.55, 0.75), k)
	e.ambient_light_energy = lerpf(0.55, 0.32, k)
	_sky_mat.sky_top_color = Color(0.03, 0.04, 0.12).lerp(Color(0.16, 0.36, 0.8), k)
	_sky_mat.sky_horizon_color = Color(0.1, 0.1, 0.25).lerp(Color(0.55, 0.68, 0.9).lerp(Color(1.0, 0.55, 0.4), dusk), k)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	_sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.1).lerp(Color(0.3, 0.35, 0.4), k)
	e.fog_light_color = _sky_mat.sky_horizon_color.lerp(Color(0.5, 0.55, 0.7), 0.4)
	# regiões com clima próprio (ex.: céu avermelhado das Terras de Brasa)
	if region_tint.a > 0.0:
		var rt := Color(region_tint.r, region_tint.g, region_tint.b)
		var w := region_tint.a
		sun.light_color = sun.light_color.lerp(rt.lightened(0.3), w * 0.6)
		e.ambient_light_color = e.ambient_light_color.lerp(rt.darkened(0.2), w)
		_sky_mat.sky_top_color = _sky_mat.sky_top_color.lerp(rt.darkened(0.65), w)
		_sky_mat.sky_horizon_color = _sky_mat.sky_horizon_color.lerp(rt, w)
		_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
		_sky_mat.ground_bottom_color = _sky_mat.ground_bottom_color.lerp(rt.darkened(0.7), w)
		e.fog_light_color = e.fog_light_color.lerp(rt.darkened(0.3), w)
	sun.light_energy *= light_scale
	e.ambient_light_energy *= lerpf(1.0, light_scale, 0.6)
	if force or night != _was_night:
		_was_night = night
		for l in night_lights:
			l.visible = night
		if not force:
			_play_music()

func _play_music() -> void:
	if Game.in_combat_lock > 0:
		return
	Audio.music(music_night if Game.is_night() and not indoor else music_day)
	Audio.ambience("noite" if Game.is_night() and not indoor and ambience in ["vila", "bosque"] else ambience)

# ------------------------------------------------------------------ kit de construção
func _collider(shape: Shape3D, xf: Transform3D, prop := false) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	(prop_body if prop else static_body).add_child(cs)

func mesh(m: Mesh, mat: Material, pos: Vector3, rot_y := 0.0, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and Settings.shadows() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func ground(color_a: Color, color_b: Color, scale := 0.18) -> void:
	var pm := PlaneMesh.new()
	pm.size = size + Vector2(80, 80)
	pm.subdivide_width = 0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/ground.gdshader")
	mat.set_shader_parameter("color_a", color_a)
	mat.set_shader_parameter("color_b", color_b)
	mat.set_shader_parameter("shade_color", color_b.darkened(0.4).lerp(Color(0.3, 0.3, 0.55), 0.5))
	mat.set_shader_parameter("scale", scale)
	mesh(pm, mat, Vector3.ZERO, 0.0, false)
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x + 80, 2, size.y + 80)
	_collider(bs, Transform3D(Basis(), Vector3(0, -1, 0)))

## Caminho de terra/pedra (faixa plana).
func path(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var d := b - a
	d.y = 0
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, d.length() + width * 0.5)
	var mi := mesh(pm, Visuals.toon(color, Color.BLACK, 0.0), (a + b) * 0.5 + Vector3(0, 0.02, 0), atan2(d.x, d.z), false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func box(pos: Vector3, sz: Vector3, color: Color, rot_y := 0.0, collide := true, emission := Color.BLACK) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := mesh(bm, Visuals.toon(color, emission, 0.15, 0.0), pos, rot_y)
	if collide:
		var bs := BoxShape3D.new()
		bs.size = sz
		_collider(bs, Transform3D(Basis(Vector3.UP, rot_y), pos))
	return mi

func cyl(pos: Vector3, r: float, h: float, color: Color, collide := true, top_r := -1.0, segs := 12) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if top_r < 0.0 else top_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	var mi := mesh(cm, Visuals.toon(color, Color.BLACK, 0.15), pos + Vector3(0, h * 0.5, 0))
	if collide:
		var cs := CylinderShape3D.new()
		cs.radius = maxf(r, cm.top_radius)
		cs.height = h
		_collider(cs, Transform3D(Basis(), pos + Vector3(0, h * 0.5, 0)), cs.radius < 0.6)
	return mi

func rock(pos: Vector3, s: float, color := Color(0.42, 0.42, 0.5)) -> void:
	var sm := SphereMesh.new()
	sm.radius = s
	sm.height = s * 1.3
	sm.radial_segments = 7
	sm.rings = 3
	var mi := mesh(sm, Visuals.toon(color, Color.BLACK, 0.2), pos + Vector3(0, s * 0.35, 0), randf() * TAU)
	mi.scale = Vector3(1.0, 0.8, 1.15)
	var cs := SphereShape3D.new()
	cs.radius = s * 0.85
	_collider(cs, Transform3D(Basis(), pos + Vector3(0, s * 0.3, 0)))

## Casa oriental: base, paredes claras com vigas, telhado curvo em duas águas, porta e lanterna.
func house(pos: Vector3, rot_y: float, w: float, d: float, wall: Color, roof: Color, floors := 1) -> void:
	var h := 3.2 * floors
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, d)
	_collider(bs, xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0)))
	_child_box(root, Vector3(0, 0.25, 0), Vector3(w + 0.6, 0.5, d + 0.6), Color(0.38, 0.36, 0.4))
	_child_box(root, Vector3(0, h * 0.5 + 0.25, 0), Vector3(w, h - 0.5, d), wall)
	var beam := wall.darkened(0.55).lerp(Color(0.3, 0.2, 0.15), 0.5)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_child_box(root, Vector3(sx * w * 0.5, h * 0.5 + 0.25, sz * d * 0.5), Vector3(0.28, h - 0.5, 0.28), beam)
	for f in floors:
		_child_box(root, Vector3(0, 0.5 + 3.2 * (f + 1) - 0.4, d * 0.5 + 0.02), Vector3(w, 0.22, 0.08), beam)
	# porta e janelas (emissivas à noite)
	_child_box(root, Vector3(0, 1.3, d * 0.5 + 0.03), Vector3(1.3, 2.0, 0.06), Color(0.25, 0.17, 0.12))
	for sx in [-1, 1]:
		var win := _child_box(root, Vector3(sx * w * 0.3, 2.0, d * 0.5 + 0.03), Vector3(0.9, 0.8, 0.06), Color(1.0, 0.85, 0.55), Color(0.9, 0.55, 0.2) * 0.6)
		win.set_meta("window", true)
	# telhado: prisma largo + cumeeira
	var pm := PrismMesh.new()
	pm.size = Vector3(d + 1.8, 1.8, w + 1.8)
	var r := MeshInstance3D.new()
	r.mesh = pm
	r.material_override = Visuals.toon(roof, Color.BLACK, 0.25, 0.0)
	r.position = Vector3(0, h + 0.5 + 0.9, 0)
	r.rotation.y = PI * 0.5
	root.add_child(r)
	_child_box(root, Vector3(0, h + 0.5 + 1.85, 0), Vector3(w + 2.0, 0.2, 0.3), roof.darkened(0.4))
	# lanterna na entrada
	lantern(xf * Vector3(w * 0.5 + 0.2, 0, d * 0.5 + 0.9))

func _child_box(parent: Node3D, pos: Vector3, sz: Vector3, color: Color, emission := Color.BLACK) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = Visuals.toon(color, emission, 0.12)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Settings.shadows() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Poste com lanterna de papel: brilha sempre; luz real só à noite (limitada pela qualidade).
func lantern(pos: Vector3, color := Color(1.0, 0.62, 0.3)) -> void:
	cyl(pos, 0.07, 1.8, Color(0.25, 0.18, 0.14), true, -1.0, 6)
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.5
	sm.radial_segments = 8
	sm.rings = 4
	mesh(sm, Visuals.toon(color, color * 1.3, 0.0), pos + Vector3(0, 1.95, 0), 0.0, false)
	if _lights_budget > 0:
		_lights_budget -= 1
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 1.6
		l.omni_range = 7.0
		l.position = pos + Vector3(0, 2.0, 0)
		add_child(l)
		night_lights.append(l)

## Árvores em lote (MultiMesh = poucas chamadas de desenho, bom para celular).
func trees(points: Array, kind := "pine", trunk := Color(0.35, 0.24, 0.18), leaf := Color(0.2, 0.45, 0.35)) -> void:
	if points.is_empty():
		return
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.3
	tm.height = 2.4
	tm.radial_segments = 6
	tm.rings = 1
	var fm: Mesh
	if kind == "pine":
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 1.6
		c.height = 3.4
		c.radial_segments = 7
		c.rings = 1
		fm = c
	else:
		var s := SphereMesh.new()
		s.radius = 1.7
		s.height = 2.8
		s.radial_segments = 8
		s.rings = 4
		fm = s
	var trunk_mm := _multimesh(tm, Visuals.toon(trunk, Color.BLACK, 0.1))
	var leaf_mm := _multimesh(fm, Visuals.toon(leaf, Color.BLACK, 0.3))
	trunk_mm.multimesh.instance_count = points.size()
	leaf_mm.multimesh.instance_count = points.size() * (2 if kind == "pine" else 1)
	var li := 0
	for i in points.size():
		var p: Vector3 = points[i]
		var s := randf_range(0.85, 1.35)
		var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * s)
		trunk_mm.multimesh.set_instance_transform(i, Transform3D(b, p + Vector3(0, 1.2 * s, 0)))
		if kind == "pine":
			leaf_mm.multimesh.set_instance_transform(li, Transform3D(b, p + Vector3(0, 3.2 * s, 0)))
			leaf_mm.multimesh.set_instance_transform(li + 1, Transform3D(b.scaled(Vector3(0.72, 0.8, 0.72)), p + Vector3(0, 4.7 * s, 0)))
			li += 2
		else:
			leaf_mm.multimesh.set_instance_transform(li, Transform3D(b, p + Vector3(0, 3.4 * s, 0)))
			li += 1
		var cs := CylinderShape3D.new()
		cs.radius = 0.35 * s
		cs.height = 3.0
		_collider(cs, Transform3D(Basis(), p + Vector3(0, 1.5, 0)), true)

func _multimesh(m: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Settings.shadows() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi

## Tufos de grama/arbustos decorativos (sem colisão).
func grass(points: Array, color: Color) -> void:
	if points.is_empty() or Settings.quality == 0:
		return
	var pm := PrismMesh.new()
	pm.size = Vector3(0.5, 0.55, 0.08)
	var mmi := _multimesh(pm, Visuals.toon(color, Color.BLACK, 0.3))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.multimesh.instance_count = points.size()
	for i in points.size():
		mmi.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.4)), points[i] + Vector3(0, 0.25, 0)))

func scatter(center: Vector3, radius: float, count: int, min_gap := 0.0, avoid: Array = []) -> Array:
	var out: Array = []
	var tries := 0
	while out.size() < count and tries < count * 20:
		tries += 1
		var a := randf() * TAU
		var r := sqrt(randf()) * radius
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		var ok := true
		for av in avoid:
			if Vector2(p.x - av[0].x, p.z - av[0].z).length() < float(av[1]):
				ok = false
				break
		if ok and min_gap > 0.0:
			for q in out:
				if (q as Vector3).distance_to(p) < min_gap:
					ok = false
					break
		if ok:
			out.append(p)
	return out

func water(pos: Vector3, sz: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = sz
	pm.subdivide_width = int(sz.x / 2)
	pm.subdivide_depth = int(sz.y / 2)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/water.gdshader")
	mesh(pm, mat, pos, 0.0, false)

## Portal de pedra/madeira (arco) — decorativo, com colisão nos pilares.
func gate(pos: Vector3, rot_y: float, color := Color(0.75, 0.22, 0.2), width := 5.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	for sx in [-1, 1]:
		cyl(xf * Vector3(sx * width * 0.5, 0, 0), 0.28, 4.6, color)
	var top := box(xf * Vector3(0, 4.7, 0), Vector3(width + 1.6, 0.35, 0.5), color.darkened(0.3), rot_y, false)
	top.rotation.y = rot_y
	box(xf * Vector3(0, 4.0, 0), Vector3(width + 0.4, 0.25, 0.35), color, rot_y, false)

## Muros invisíveis nas bordas do mapa.
func _bounds() -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	for e in [[Vector3(0, 5, -hz - 0.5), Vector3(size.x + 2, 10, 1)], [Vector3(0, 5, hz + 0.5), Vector3(size.x + 2, 10, 1)],
			[Vector3(-hx - 0.5, 5, 0), Vector3(1, 10, size.y + 2)], [Vector3(hx + 0.5, 5, 0), Vector3(1, 10, size.y + 2)]]:
		var bs := BoxShape3D.new()
		bs.size = e[1]
		_collider(bs, Transform3D(Basis(), e[0]))

## Arco luminoso que indica uma saída para outro mapa.
func portal(pos: Vector3, to_map: String, spawn: String, label: String, check := Callable()) -> void:
	var d := { "pos": pos, "radius": 2.2, "to": to_map, "spawn": spawn, "label": label }
	if check.is_valid():
		d["check"] = check
	portals.append(d)
	var cm := CylinderMesh.new()
	cm.top_radius = 1.8
	cm.bottom_radius = 1.8
	cm.height = 3.0
	cm.radial_segments = 16
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var mat := Visuals.energy(Color(0.45, 0.7, 1.0), 0.8)
	mat.set_shader_parameter("fade", 0.35)
	mesh(cm, mat, pos + Vector3(0, 1.5, 0), 0.0, false)
	var l := Label3D.new()
	l.text = label
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	l.font_size = 64
	l.pixel_size = 0.01
	l.outline_size = 14
	l.modulate = Color(0.8, 0.9, 1.0)
	l.position = pos + Vector3(0, 3.6, 0)
	add_child(l)

# ------------------------------------------------------------------ objetivos
func _make_beacon() -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.6
	cm.height = 30.0
	cm.radial_segments = 10
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	_beacon_mat = Visuals.energy(Color(1.0, 0.8, 0.3), 0.9)
	_beacon = mesh(cm, _beacon_mat, Vector3.ZERO, 0.0, false)
	_beacon.visible = false

## Posição do objetivo atual neste mapa (ou null).
func objective_pos() -> Variant:
	var obj := Game.tracked_objective()
	if obj.is_empty():
		return null
	var m := str(obj.objective.get("marker", ""))
	if not m.begins_with(map_id + ":"):
		# objetivo em outro mapa: aponta para o portal que leva até lá
		var other := m.split(":")[0] if m != "" else ""
		for p in portals:
			if other != "" and _leads_to(str(p.to), other):
				return p.pos
		return null
	return markers.get(m.split(":")[1])

func _leads_to(to_map: String, target_map: String) -> bool:
	if to_map == target_map:
		return true
	# rotas: bosque e templo ficam ao norte da vila; as Terras de Brasa, ao sul
	const NEXT := { "vila": { "templo": "bosque", "neve": "bosque" }, "bosque": { "brasa": "vila" },
		"templo": { "vila": "bosque", "brasa": "bosque", "neve": "bosque" }, "brasa": { "bosque": "vila", "templo": "vila", "neve": "vila" },
		"neve": { "vila": "bosque", "brasa": "bosque", "templo": "bosque" } }
	return str(NEXT.get(map_id, {}).get(target_map, "")) == to_map

func _on_objective_changed() -> void:
	var p: Variant = objective_pos()
	if _beacon:
		# na luta contra chefe o farol só atrapalharia a visão
		var o := Game.tracked_objective()
		var boss_fight: bool = not o.is_empty() and o.objective.get("type", "") == "boss"
		_beacon.visible = p != null and not boss_fight
		if p != null:
			_beacon.position = (p as Vector3) + Vector3(0, 15.0, 0)
	_check_quest_spawns()

# ------------------------------------------------------------------ inimigos
func _spawn_groups() -> void:
	for g in enemy_groups:
		if g.get("night_only", false) and not Game.is_night():
			continue
		if g.has("flag_off") and Game.has_flag(str(g.flag_off)):
			continue
		for i in int(g.count):
			var a := randf() * TAU
			var p: Vector3 = g.pos + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, float(g.get("radius", 3.0)))
			var types: Array = g.type if g.type is Array else [g.type]
			spawn_enemy(str(types.pick_random()), int(g.get("level", 1)), p, str(g.get("tag", "")))

func spawn_enemy(type_id: String, lvl: int, pos: Vector3, tag := "") -> Enemy:
	var e := Enemy.create(type_id, lvl, map_id, tag)
	e.position = pos + Vector3(0, 0.2, 0)
	add_child(e)
	return e

func _check_quest_spawns() -> void:
	for s in Game.active_spawns(map_id):
		var id := str(s.spawn)
		if _spawned_sets.has(id) or not quest_spawns.has(id):
			continue
		_spawned_sets[id] = true
		var qs: Dictionary = quest_spawns[id]
		var pts: Array = qs.points
		for i in maxi(0, int(s.remaining)):
			var p: Vector3 = pts[i % pts.size()] + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			spawn_enemy(str((qs.types as Array).pick_random()), int(qs.get("level", 1)), p, str(qs.get("tag", "")))
			Fx.burst(p + Vector3(0, 1, 0), Color(0.7, 0.3, 0.9), 16, 3.0, 0.6)
		if qs.has("announce"):
			Events.toast.emit(str(qs.announce), "red")

func enemies_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e as Enemy).dead:
			n += 1
	return n
