## Picos de Shirayuki (Capítulo 3): montanhas nevadas a oeste do Bosque.
## Mosteiro da Neve Eterna (Varkun e o monge Sen), ponte de gelo, lago congelado,
## três memórias presas no gelo, caverna de cristais e o Santuário Congelado (arena de Sairen).
extends MapBase

var boss: Enemy
var _snow: CPUParticles3D
var _memory_glows := {}

func _init() -> void:
	map_id = "neve"
	title = "Picos de Shirayuki"
	music_day = "music_neve"
	music_night = "music_neve"
	ambience = "neve"
	size = Vector2(150, 150)
	region_tint = Color(0.5, 0.66, 0.95, 0.55)
	light_scale = 0.62

func build() -> void:
	seed(4004)
	ground(Color(0.74, 0.8, 0.9), Color(0.6, 0.68, 0.82), 0.12)
	env.environment.fog_density = 0.02
	var trail := Color(0.5, 0.54, 0.64)
	path(Vector3(0, 0, 72), Vector3(0, 0, 40), 3.5, trail)
	path(Vector3(0, 0, 40), Vector3(-30, 0, 30), 3.0, trail)
	path(Vector3(0, 0, 40), Vector3(18, 0, 6), 3.0, trail)
	path(Vector3(18, 0, 6), Vector3(0, 0, -40), 3.5, trail)
	path(Vector3(18, 0, 6), Vector3(40, 0, -18), 3.0, trail)
	path(Vector3(0, 0, -40), Vector3(0, 0, -52), 4.0, Color(0.5, 0.55, 0.68))
	markers["entrada"] = Vector3(0, 0, 64)
	markers["mosteiro"] = Vector3(-30, 0, 30)
	markers["varkun"] = Vector3(-26, 0, 26)
	markers["sen"] = Vector3(-33, 0, 27)
	markers["ponte"] = Vector3(18, 0, 6)
	markers["lago"] = Vector3(44, 0, -20)
	markers["memoria1"] = Vector3(-50, 0, -6)
	markers["memoria2"] = Vector3(50, 0, 34)
	markers["memoria3"] = Vector3(-50, 0, -46)
	markers["caverna_gelo"] = Vector3(-50, 0, -46)
	markers["santuario"] = Vector3(0, 0, -46)
	_monastery()
	_bridge()
	_lake()
	_memories()
	_sanctuary()
	_nature()
	_ice_cave()
	_pickups_and_chests()
	add_child(Npc.new().setup("varkun", "varkun", markers["varkun"], { "idle": "varkun_idle" }))
	add_child(Npc.new().setup("sen", "monge", markers["sen"], { "idle": "sen_idle", "merchant": true }))
	areas.append({ "id": "neve", "title": "Picos de Shirayuki", "pos": Vector3(0, 0, 62), "radius": 14.0 })
	areas.append({ "id": "neve_mosteiro", "title": "Mosteiro da Neve Eterna", "pos": Vector3(-30, 0, 30), "radius": 12.0 })
	areas.append({ "id": "neve_ponte", "title": "Ponte de Gelo", "pos": Vector3(18, 0, 6), "radius": 6.0 })
	areas.append({ "id": "neve_lago", "title": "Lago Silencioso", "pos": Vector3(44, 0, -20), "radius": 10.0 })
	areas.append({ "id": "neve_caverna", "title": "Caverna do Gelo Eterno", "pos": Vector3(-50, 0, -46), "radius": 7.0 })
	areas.append({ "id": "neve_santuario", "title": "Santuário Congelado", "pos": Vector3(0, 0, -52), "radius": 12.0 })
	# inimigos
	enemy_groups.append({ "type": ["espectro_gelo", "arqueiro_gelo"], "level": 10, "pos": Vector3(14, 0, 30), "count": 3, "radius": 4.0 })
	enemy_groups.append({ "type": ["sombra_cinza", "espectro_gelo"], "level": 10, "pos": Vector3(-24, 0, -18), "count": 3, "radius": 4.0 })
	enemy_groups.append({ "type": ["arqueiro_gelo", "sombra_cinza"], "level": 11, "pos": Vector3(30, 0, -40), "count": 2, "radius": 3.0 })
	enemy_groups.append({ "type": "espectro_gelo", "level": 11, "pos": Vector3(-52, 0, 18), "count": 2, "radius": 3.0, "night_only": true })
	enemy_groups.append({ "type": "golem_gelo", "level": 11, "pos": Vector3(-14, 0, -32), "count": 1, "radius": 0.5 })
	quest_spawns["patrulha_ponte"] = { "types": ["sombra_cinza", "espectro_gelo", "arqueiro_gelo", "sombra_cinza", "espectro_gelo"], "level": 10, "tag": "patrulha",
		"points": [Vector3(14, 0, 2), Vector3(22, 0, 2), Vector3(22, 0, 12), Vector3(14, 0, 12), Vector3(18, 0, -2)],
		"announce": "A patrulha de Sairen bloqueia a Ponte de Gelo!" }
	quest_spawns["guarda_memoria"] = { "types": ["golem_gelo"], "level": 11, "tag": "guarda_memoria",
		"points": [Vector3(-50, 0, -42)],
		"announce": "Um Golem de Gelo desperta para proteger a memória!" }
	quest_spawns["lago"] = { "types": ["espectro_gelo", "espectro_gelo", "arqueiro_gelo", "sombra_cinza"], "level": 10, "tag": "lago",
		"points": [Vector3(38, 0, -14), Vector3(50, 0, -14), Vector3(50, 0, -26), Vector3(38, 0, -26)],
		"announce": "Espectros sobem do gelo do lago!" }
	# chefe
	if Game.quests.is_active("m15") and not Game.has_flag("sairen_recuou"):
		boss = spawn_enemy("sairen", 12, Vector3(0, 0, -58))
		Events.boss_defeated.connect(func(id): if id == "sairen": Game.set_flag("sairen_recuou"))
	portal(Vector3(0, 0, 72), "bosque", "oeste", "Bosque das Sombras")
	spawns["sul"] = [Vector3(0, 0, 66), PI]
	spawns["respawn"] = [Vector3(0, 0, 62), PI]
	# neve caindo em volta do jogador (poucas partículas, segue o jogador)
	_snow = CPUParticles3D.new()
	_snow.amount = [50, 100, 170][Settings.quality]
	_snow.lifetime = 5.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(15, 1, 15)
	_snow.direction = Vector3(0.2, -1, 0.05)
	_snow.spread = 25.0
	_snow.gravity = Vector3(0, -0.8, 0)
	_snow.initial_velocity_min = 0.6
	_snow.initial_velocity_max = 1.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.09)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.95, 0.97, 1.0)
	qm.material = sm
	_snow.mesh = qm
	add_child(_snow)

# ------------------------------------------------------------------ partes do cenário
func _monastery() -> void:
	var c: Vector3 = markers["mosteiro"]
	var wall := Color(0.62, 0.5, 0.42)
	var roof := Color(0.28, 0.3, 0.42)
	house(c + Vector3(-4, 0, -8), 0.0, 10.0, 7.0, wall, roof, 2)
	house(c + Vector3(10, 0, -4), -0.4, 6.0, 5.0, wall, roof, 1)
	house(c + Vector3(-14, 0, 4), 1.2, 6.0, 5.0, wall, roof, 1)
	# pátio de pedra com sino e lanternas
	cyl(c, 7.0, 0.1, Color(0.55, 0.56, 0.62), false, -1.0, 20)
	for sx in [-1, 1]:
		cyl(c + Vector3(sx * 2.0, 0, 6.0), 0.2, 3.4, Color(0.45, 0.2, 0.18), true, -1.0, 8)
	box(c + Vector3(0, 3.5, 6.0), Vector3(5.0, 0.35, 0.5), Color(0.45, 0.2, 0.18), 0.0, false)
	cyl(c + Vector3(0, 2.4, 6.0), 0.55, 1.0, Color(0.7, 0.55, 0.25), false, 0.3, 10)
	lantern(c + Vector3(-5, 0, 4), Color(1.0, 0.75, 0.4))
	lantern(c + Vector3(5, 0, 4), Color(1.0, 0.75, 0.4))
	# fogueira onde Varkun se aquece
	var fire := Visuals.toon(Color(1.0, 0.6, 0.25), Color(1.0, 0.45, 0.1), 0.0)
	var sp := SphereMesh.new()
	sp.radius = 0.45
	sp.height = 0.7
	mesh(sp, fire, markers["varkun"] + Vector3(2.0, 0.3, 0), 0.0, false)

func _bridge() -> void:
	# riacho congelado com ponte de madeira
	var p: Vector3 = markers["ponte"]
	box(Vector3(p.x, 0.03, p.z), Vector3(150, 0.06, 5.0), Color(0.62, 0.8, 0.95), 0.0, false, Color(0.08, 0.14, 0.2))
	box(p + Vector3(0, 0.2, 0), Vector3(4.5, 0.35, 7.0), Color(0.45, 0.34, 0.26), 0.0, false)
	for sx in [-2.1, 2.1]:
		for sz in [-3.2, 3.2]:
			cyl(p + Vector3(sx, 0, sz), 0.18, 1.3, Color(0.35, 0.26, 0.2))
	lantern(p + Vector3(3.0, 0, 4.0), Color(0.6, 0.8, 1.0))

func _lake() -> void:
	var c: Vector3 = markers["lago"]
	cyl(c, 10.0, 0.06, Color(0.7, 0.86, 1.0), false, -1.0, 28)
	var ice := Visuals.toon(Color(0.75, 0.9, 1.0), Color(0.45, 0.65, 0.9), 0.25)
	for i in 6:
		var a := randf() * TAU
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.5
		cm.height = randf_range(1.2, 2.6)
		cm.radial_segments = 5
		cm.rings = 1
		mesh(cm, ice, c + Vector3(cos(a) * randf_range(8, 11), cm.height * 0.5, sin(a) * randf_range(8, 11)), randf() * PI)

func _memories() -> void:
	# memórias presas em pilares de gelo; brilham até serem vistas
	for k in ["memoria1", "memoria2", "memoria3"]:
		var p: Vector3 = markers[k]
		cyl(p, 1.8, 0.2, Color(0.6, 0.66, 0.78), false, -1.0, 14)
		var seen := Game.has_flag(k + "_vista")
		var cm := CylinderMesh.new()
		cm.top_radius = 0.15
		cm.bottom_radius = 0.6
		cm.height = 2.6
		cm.radial_segments = 6
		cm.rings = 1
		var col := Color(0.6, 0.7, 0.8) if seen else Color(0.55, 0.85, 1.0)
		_memory_glows[k] = mesh(cm, Visuals.toon(col, col.darkened(0.4), 0.0 if seen else 0.75), p + Vector3(0, 1.4, 0))
	Events.marker_reached.connect(_on_memory_reached)

func _on_memory_reached(marker: String) -> void:
	var k := marker.trim_prefix("neve:")
	if not _memory_glows.has(k) or Game.has_flag(k + "_vista") or not Game.quests.is_active("m14"):
		return
	# a terceira memória só se abre depois de vencer o guardião
	var o := Game.quests.objective("m14")
	if str(o.get("target", "")) != "neve:" + k:
		return
	Game.set_flag(k + "_vista")
	var p: Vector3 = markers[k]
	var cr: MeshInstance3D = _memory_glows[k]
	cr.material_override = Visuals.toon(Color(0.6, 0.7, 0.8), Color(0.4, 0.45, 0.55), 0.0)
	Fx.pillar(p, Color(0.55, 0.85, 1.0), 14.0, 1.0, 0.9)
	Fx.burst(p + Vector3(0, 1.5, 0), Color(0.7, 0.9, 1.0), 40, 3.0, 1.0)
	Audio.sfx("pulse", 0.1, -6.0)

func _sanctuary() -> void:
	var c := Vector3(0, 0, -58)
	cyl(c, 15.0, 0.12, Color(0.55, 0.6, 0.75), false, -1.0, 28)
	cyl(c, 3.0, 0.3, Color(0.45, 0.4, 0.62), false, -1.0, 16)
	# anel de pilares de gelo (entrada norte-sul livre)
	var ice := Visuals.toon(Color(0.7, 0.85, 1.0), Color(0.4, 0.55, 0.85), 0.2)
	for i in 14:
		var a := TAU * i / 14.0
		var p := c + Vector3(cos(a) * 16.0, 0, sin(a) * 16.0)
		if p.z > c.z + 12.0 and absf(p.x) < 6.0:
			continue
		var h := randf_range(3.5, 6.5)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.8
		cm.height = h
		cm.radial_segments = 6
		cm.rings = 1
		mesh(cm, ice, p + Vector3(0, h * 0.5, 0), randf() * PI)
		_collider(CylinderShape3D.new(), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0)), true)
	for sx in [-1, 1]:
		lantern(c + Vector3(sx * 9.0, 0, 9.0), Color(0.7, 0.55, 1.0))
	markers["arena"] = c

func _nature() -> void:
	var clear := [[Vector3(-30, 0, 30), 16.0], [Vector3(44, 0, -20), 12.0], [Vector3(0, 0, -58), 18.0], [Vector3(18, 0, 6), 6.0],
		[Vector3(-50, 0, -6), 5.0], [Vector3(50, 0, 34), 5.0], [Vector3(-50, 0, -46), 8.0], [Vector3(0, 0, 66), 6.0]]
	for i in 26:
		var t := i / 25.0
		clear.append([Vector3(0, 0, 72).lerp(Vector3(0, 0, 40), t), 3.5])
		clear.append([Vector3(0, 0, 40).lerp(Vector3(-30, 0, 30), t), 3.5])
		clear.append([Vector3(0, 0, 40).lerp(Vector3(18, 0, 6), t), 3.5])
		clear.append([Vector3(18, 0, 6).lerp(Vector3(0, 0, -40), t), 3.5])
		clear.append([Vector3(18, 0, 6).lerp(Vector3(40, 0, -18), t), 3.5])
	var n: int = [60, 95, 130][Settings.quality]
	var pts := scatter(Vector3.ZERO, 68.0, n, 3.6, clear)
	var keep: Array = []
	for p in pts:
		if absf((p as Vector3).z - 6.0) > 4.0:
			keep.append(p)
	# copas: algumas brancas de neve, o resto verde-escuro (contraste com o chão)
	var green: Array = []
	var snowy: Array = []
	for i in keep.size():
		(snowy if i % 3 == 0 else green).append(keep[i])
	trees(green, "pine", Color(0.3, 0.24, 0.22), Color(0.2, 0.36, 0.4))
	trees(snowy, "pine", Color(0.3, 0.24, 0.22), Color(0.82, 0.88, 0.96))
	for i in 22:
		var p := Vector3(randf_range(-68, 68), 0, randf_range(-68, 68))
		if absf(p.z - 6.0) < 4.0 or absf(p.x) < 5.0:
			continue
		rock(p, randf_range(0.8, 2.2), Color(0.55, 0.6, 0.7))
	grass(scatter(Vector3.ZERO, 66.0, 100, 0.0, clear), Color(0.7, 0.78, 0.82))

func _ice_cave() -> void:
	# paredão de gelo com uma fenda estreita a leste
	var c: Vector3 = markers["caverna_gelo"]
	for i in 18:
		var a := TAU * i / 18.0
		if absf(wrapf(a, -PI, PI)) < 0.32:
			continue
		rock(c + Vector3(cos(a) * 7.5, 0, sin(a) * 7.5), 1.9, Color(0.62, 0.72, 0.86))
	var crystal := Visuals.toon(Color(0.6, 0.88, 1.0), Color(0.3, 0.6, 0.95), 0.7)
	for i in 6:
		var a := randf() * TAU
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.3
		cm.height = randf_range(0.8, 1.6)
		cm.radial_segments = 5
		cm.rings = 1
		mesh(cm, crystal, c + Vector3(cos(a) * randf_range(3, 5.5), cm.height * 0.5, sin(a) * randf_range(3, 5.5)), randf() * PI)

func _pickups_and_chests() -> void:
	var crystal_pts := [Vector3(-47, 0, -50), Vector3(-54, 0, -44), Vector3(46, 0, -28), Vector3(-58, 0, 10), Vector3(56, 0, 14), Vector3(26, 0, -44)]
	for i in crystal_pts.size():
		Props.pickup(self, "cristal%d" % i, "cristal_gelo", crystal_pts[i], func(): return Game.quests.is_active("s6"))
	Props.chest(self, "caverna", Vector3(-52, 0, -49), 0.5, { "coins": 300, "items": { "pergaminho_habilidade": 1, "pocao_chakra": 2 } })
	Props.chest(self, "mosteiro", Vector3(-38, 0, 20), -0.6, { "coins": 120, "items": { "pocao_vida_grande": 2 } })
	Props.chest(self, "lago", Vector3(52, 0, -24), 0.2, { "coins": 180, "items": { "pocao_chakra": 3, "pocao_vida_grande": 1 } })

# ------------------------------------------------------------------ neve e chefe
func _process(delta: float) -> void:
	super._process(delta)
	var pl := Game.player as Player
	if _snow and pl and is_instance_valid(pl):
		_snow.global_position = pl.global_position + Vector3(0, 9, 0)

func _on_objective_changed() -> void:
	super._on_objective_changed()
	var o := Game.tracked_objective()
	if boss and is_instance_valid(boss) and not o.is_empty() and o.objective.get("type", "") == "boss":
		(boss as Variant).activate()
