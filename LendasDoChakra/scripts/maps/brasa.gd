## Terras de Brasa (Capítulo 2): terra vulcânica ao sul de Aokiri, onde o Clã Hayari foi destruído.
## Aldeia em ruínas, rio de lava com pontes, três selos-gêiser, acampamento da Ordem,
## caverna de cristais escondida e o Altar das Brasas (arena de Ignara).
extends MapBase

var boss: Enemy
var _ash: CPUParticles3D
var _lava_t := 0.0
var _seal_crystals := {}
# rio de lava: faixa em z ∈ [LAVA_Z0, LAVA_Z1], com pontes nos intervalos de x abaixo
const LAVA_Z0 := -3.0
const LAVA_Z1 := 3.0
const BRIDGES := [[-14.0, -8.0], [26.0, 32.0]]

func _init() -> void:
	map_id = "brasa"
	title = "Terras de Brasa"
	music_day = "music_brasa"
	music_night = "music_brasa"
	ambience = "brasa"
	size = Vector2(150, 150)
	region_tint = Color(0.95, 0.42, 0.25, 0.6)

func build() -> void:
	seed(3003)
	ground(Color(0.3, 0.22, 0.2), Color(0.22, 0.16, 0.15), 0.14)
	env.environment.fog_density = 0.016
	var ash_road := Color(0.36, 0.3, 0.28)
	# trilhas
	path(Vector3(0, 0, 72), Vector3(0, 0, 40), 3.5, ash_road)
	path(Vector3(0, 0, 40), Vector3(-30, 0, 24), 3.0, ash_road)
	path(Vector3(0, 0, 40), Vector3(-11, 0, 6), 3.0, ash_road)
	path(Vector3(-11, 0, -6), Vector3(0, 0, -44), 3.5, ash_road)
	path(Vector3(0, 0, 40), Vector3(29, 0, 6), 3.0, ash_road)
	path(Vector3(29, 0, -6), Vector3(44, 0, -34), 3.0, ash_road)
	path(Vector3(0, 0, -44), Vector3(0, 0, -56), 4.0, Color(0.2, 0.17, 0.2))
	markers["entrada"] = Vector3(0, 0, 64)
	markers["aldeia"] = Vector3(-30, 0, 24)
	markers["selo1"] = Vector3(42, 0, 30)
	markers["selo2"] = Vector3(-46, 0, -20)
	markers["selo3"] = Vector3(16, 0, -30)
	markers["acampamento"] = Vector3(44, 0, -36)
	markers["altar"] = Vector3(0, 0, -50)
	markers["goro"] = Vector3(6, 0, 58)
	markers["tumulo1"] = Vector3(-44, 0, 32)
	markers["tumulo2"] = Vector3(-38, 0, 40)
	markers["tumulo3"] = Vector3(-24, 0, 38)
	markers["cristais"] = Vector3(-58, 0, -54)
	_lava()
	_ruined_village()
	_seals()
	_camp()
	_altar()
	_nature()
	_secret_cave()
	_pickups_and_chests()
	# acampamento de sobreviventes na entrada: Goro, o ferreiro
	for sx in [-1, 1]:
		cyl(Vector3(6 + sx * 2.2, 0, 60), 0.12, 2.6, Color(0.4, 0.28, 0.2), false, -1.0, 6)
	box(Vector3(6, 2.7, 60), Vector3(5.2, 0.15, 3.0), Color(0.55, 0.42, 0.3), 0.0, false)
	box(Vector3(8.2, 0.5, 61), Vector3(1.2, 1.0, 0.8), Color(0.25, 0.25, 0.28))   # bigorna
	lantern(Vector3(3, 0, 57), Color(1.0, 0.6, 0.3))
	add_child(Npc.new().setup("goro", "aldeao", Vector3(6, 0, 58), { "idle": "goro_idle", "merchant": true }))
	# Isuzu: na aldeia até se juntar ao grupo
	if not Game.has_flag("isuzu_aliada"):
		add_child(Npc.new().setup("isuzu", "isuzu", Vector3(-31, 0, 22), { "idle": "isuzu_idle",
			"cond": func(): return Game.quests.is_active("m6") or Game.quests.is_active("m7") }))
	areas.append({ "id": "brasa", "title": "Terras de Brasa", "pos": Vector3(0, 0, 62), "radius": 14.0 })
	areas.append({ "id": "brasa_aldeia", "title": "Ruínas do Clã Hayari", "pos": Vector3(-30, 0, 24), "radius": 12.0 })
	areas.append({ "id": "brasa_rio", "title": "Rio de Lava", "pos": Vector3(-11, 0, 0), "radius": 6.0 })
	areas.append({ "id": "brasa_acampamento", "title": "Acampamento da Ordem", "pos": Vector3(44, 0, -36), "radius": 10.0 })
	areas.append({ "id": "brasa_altar", "title": "Altar das Brasas", "pos": Vector3(0, 0, -50), "radius": 12.0 })
	areas.append({ "id": "brasa_caverna", "title": "Caverna dos Cristais", "pos": Vector3(-58, 0, -54), "radius": 6.0 })
	# inimigos
	enemy_groups.append({ "type": ["ladrao", "guerreiro_cinza"], "level": 6, "pos": Vector3(14, 0, 30), "count": 3, "radius": 4.0 })
	enemy_groups.append({ "type": ["xama_cinza", "guerreiro_cinza"], "level": 6, "pos": Vector3(-20, 0, -18), "count": 3, "radius": 4.0 })
	enemy_groups.append({ "type": ["arqueiro", "xama_cinza"], "level": 7, "pos": Vector3(30, 0, -18), "count": 2, "radius": 3.0 })
	enemy_groups.append({ "type": "renegado", "level": 7, "pos": Vector3(-50, 0, 6), "count": 2, "radius": 3.0, "night_only": true })
	enemy_groups.append({ "type": "sentinela_brasa", "level": 7, "pos": Vector3(16, 0, -40), "count": 1, "radius": 0.5 })
	enemy_groups.append({ "type": "sentinela_brasa", "level": 7, "pos": Vector3(-56, 0, -44), "count": 1, "radius": 0.5 })
	quest_spawns["cerco_aldeia"] = { "types": ["guerreiro_cinza", "xama_cinza", "ladrao", "guerreiro_cinza"], "level": 6, "tag": "cerco",
		"points": [Vector3(-38, 0, 16), Vector3(-22, 0, 16), Vector3(-24, 0, 30), Vector3(-38, 0, 30)],
		"announce": "A Ordem da Cinza cercou a aldeia! Proteja Isuzu!" }
	quest_spawns["guarda_selo1"] = { "types": ["guerreiro_cinza", "xama_cinza", "arqueiro"], "level": 6, "tag": "selo1",
		"points": [Vector3(38, 0, 26), Vector3(46, 0, 26), Vector3(42, 0, 36)],
		"announce": "Guardas da Ordem protegem o primeiro selo!" }
	quest_spawns["guarda_selo2"] = { "types": ["renegado", "xama_cinza", "guerreiro_cinza"], "level": 7, "tag": "selo2",
		"points": [Vector3(-42, 0, -16), Vector3(-50, 0, -16), Vector3(-46, 0, -26)],
		"announce": "Ninjas renegados vigiam o segundo selo!" }
	quest_spawns["acampamento"] = { "types": ["guerreiro_cinza", "xama_cinza", "arqueiro", "sentinela_brasa", "guerreiro_cinza", "xama_cinza", "renegado"], "level": 7, "tag": "acampamento",
		"points": [Vector3(38, 0, -30), Vector3(50, 0, -30), Vector3(50, 0, -42), Vector3(38, 0, -42), Vector3(44, 0, -28), Vector3(44, 0, -44), Vector3(36, 0, -36)],
		"announce": "Alarme! O acampamento inteiro acordou!" }
	# chefe
	if Game.quests.is_active("m10") and not Game.has_flag("ignara_derrotada"):
		boss = spawn_enemy("ignara", 9, Vector3(0, 0, -58))
		Events.boss_defeated.connect(func(id): if id == "ignara": Game.set_flag("ignara_derrotada"))
	portal(Vector3(0, 0, 72), "vila", "sul", "Vila de Aokiri")
	spawns["sul"] = [Vector3(0, 0, 66), PI]
	spawns["respawn"] = [Vector3(0, 0, 62), PI]
	# cinzas caindo em volta do jogador (leve: poucas partículas, segue a câmera)
	_ash = CPUParticles3D.new()
	_ash.amount = [40, 80, 140][Settings.quality]
	_ash.lifetime = 4.0
	_ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ash.emission_box_extents = Vector3(14, 1, 14)
	_ash.direction = Vector3(0.3, -1, 0.1)
	_ash.spread = 20.0
	_ash.gravity = Vector3(0, -0.6, 0)
	_ash.initial_velocity_min = 0.4
	_ash.initial_velocity_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.07, 0.07)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	am.albedo_color = Color(1.0, 0.55, 0.3)
	qm.material = am
	_ash.mesh = qm
	add_child(_ash)

# ------------------------------------------------------------------ partes do cenário
func _lava() -> void:
	var lava := Color(1.0, 0.38, 0.08)
	box(Vector3(0, 0.03, 0), Vector3(150, 0.06, LAVA_Z1 - LAVA_Z0), lava, 0.0, false, Color(1.0, 0.35, 0.05))
	# margens escuras e pedras quentes
	for sz in [LAVA_Z0 - 0.6, LAVA_Z1 + 0.6]:
		box(Vector3(0, 0.05, sz), Vector3(150, 0.1, 1.2), Color(0.12, 0.1, 0.1), 0.0, false)
	for i in 14:
		var x := randf_range(-70, 70)
		if _on_bridge(x):
			continue
		rock(Vector3(x, 0, randf_range(LAVA_Z0, LAVA_Z1)), randf_range(0.4, 0.8), Color(0.2, 0.12, 0.1))
	# pontes de pedra
	for b in BRIDGES:
		var cx := (float(b[0]) + float(b[1])) * 0.5
		box(Vector3(cx, 0.2, 0), Vector3(float(b[1]) - float(b[0]), 0.4, 8.5), Color(0.42, 0.36, 0.34), 0.0, false)
		for sz in [-4.0, 4.0]:
			for sx in [float(b[0]) + 0.3, float(b[1]) - 0.3]:
				cyl(Vector3(sx, 0, sz), 0.25, 1.4, Color(0.3, 0.26, 0.26))
	lantern(Vector3(-11, 0, 5), Color(1.0, 0.5, 0.2))
	lantern(Vector3(29, 0, -5), Color(1.0, 0.5, 0.2))

func _on_bridge(x: float) -> bool:
	for b in BRIDGES:
		if x >= float(b[0]) - 0.2 and x <= float(b[1]) + 0.2:
			return true
	return false

func _ruined_village() -> void:
	var burnt := Color(0.32, 0.26, 0.24)
	var roof := Color(0.16, 0.12, 0.12)
	var c := Vector3(-30, 0, 24)
	var spots := [[Vector3(-40, 0, 16), 0.3], [Vector3(-20, 0, 15), -0.5], [Vector3(-42, 0, 28), 1.4], [Vector3(-18, 0, 30), -1.2]]
	for s in spots:
		house(s[0], s[1], 6.0, 5.0, burnt, roof, 1)
	# casas desabadas: só paredes quebradas e vigas
	for i in 5:
		var p := c + Vector3(randf_range(-14, 14), 0, randf_range(-12, 12))
		if p.distance_to(c) < 5.0:
			continue
		box(p + Vector3(0, 0.8, 0), Vector3(randf_range(2, 4), 1.6, 0.4), burnt.darkened(0.2), randf() * PI)
		box(p + Vector3(1, 0.2, 1), Vector3(3.0, 0.25, 0.25), Color(0.12, 0.1, 0.1), randf() * PI, false)
	# poço e estandarte rasgado do clã
	cyl(c, 1.2, 0.8, Color(0.4, 0.36, 0.36), true, -1.0, 12)
	cyl(c + Vector3(3, 0, -2), 0.1, 4.5, Color(0.25, 0.2, 0.18), true, -1.0, 6)
	box(c + Vector3(3.7, 3.6, -2), Vector3(1.4, 1.6, 0.05), Color(0.85, 0.45, 0.18), 0.0, false, Color(0.25, 0.1, 0.02))
	# túmulos do clã (missão secundária)
	for k in ["tumulo1", "tumulo2", "tumulo3"]:
		var p: Vector3 = markers[k]
		box(p + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.3), Color(0.5, 0.48, 0.5))
		box(p + Vector3(0, 0.05, 0.9), Vector3(1.2, 0.1, 1.6), Color(0.22, 0.2, 0.2), 0.0, false)

func _seals() -> void:
	# selos-gêiser: pedra circular com cristal de cinza; brilham até serem quebrados
	for k in ["selo1", "selo2", "selo3"]:
		var p: Vector3 = markers[k]
		cyl(p, 2.4, 0.35, Color(0.24, 0.2, 0.22), true, -1.0, 16)
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			cyl(p + Vector3(cos(a) * 2.0, 0, sin(a) * 2.0), 0.25, 1.8, Color(0.3, 0.26, 0.28))
		var broken := Game.has_flag(k + "_quebrado")
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.55
		cm.height = 2.2
		cm.radial_segments = 6
		cm.rings = 1
		var col := Color(0.4, 0.45, 0.5) if broken else Color(0.75, 0.35, 1.0)
		_seal_crystals[k] = mesh(cm, Visuals.toon(col, col.darkened(0.4), 0.0 if broken else 0.7), p + Vector3(0, 1.45, 0))
	Events.marker_reached.connect(_on_seal_reached)

func _on_seal_reached(marker: String) -> void:
	var k := marker.trim_prefix("brasa:")
	if not _seal_crystals.has(k) or Game.has_flag(k + "_quebrado") or not Game.quests.is_active("m8"):
		return
	Game.set_flag(k + "_quebrado")
	var p: Vector3 = markers[k]
	var cr: MeshInstance3D = _seal_crystals[k]
	cr.material_override = Visuals.toon(Color(0.4, 0.45, 0.5), Color(0.25, 0.25, 0.3), 0.0)
	cr.scale = Vector3(1.0, 0.45, 1.0)
	Fx.explosion(p + Vector3(0, 1.2, 0), 2.4, Color(0.75, 0.35, 1.0))
	Fx.pillar(p, Color(0.75, 0.4, 1.0), 14.0, 1.2, 0.8)
	Audio.sfx("explosion")
	var pl := Game.player as Player
	if pl and pl.rig:
		pl.rig.shake(0.8)

func _camp() -> void:
	var c: Vector3 = markers["acampamento"]
	var tent := Color(0.3, 0.27, 0.3)
	for i in 5:
		var a := TAU * i / 5.0
		var p := c + Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 2.0
		cm.height = 2.6
		cm.radial_segments = 4
		cm.rings = 1
		mesh(cm, Visuals.toon(tent, tent.darkened(0.4)), p + Vector3(0, 1.3, 0), a)
		_collider(CylinderShape3D.new(), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0)), true)
	# estandartes da Ordem da Cinza (cinza com faixa laranja)
	for sx in [-1, 1]:
		cyl(c + Vector3(sx * 4.0, 0, 5.5), 0.1, 5.0, Color(0.15, 0.14, 0.15), true, -1.0, 6)
		box(c + Vector3(sx * 4.0 + 0.7, 4.0, 5.5), Vector3(1.3, 1.9, 0.05), Color(0.35, 0.35, 0.38), 0.0, false)
		box(c + Vector3(sx * 4.0 + 0.7, 4.0, 5.47), Vector3(1.3, 0.3, 0.05), Color(1.0, 0.45, 0.15), 0.0, false, Color(0.3, 0.1, 0.0))
	# fogueira central e caixotes
	var fire := Visuals.toon(Color(1.0, 0.5, 0.2), Color(1.0, 0.35, 0.1), 0.0)
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 0.9
	mesh(sm, fire, c + Vector3(0, 0.4, 0), 0.0, false)
	lantern(c + Vector3(0, 0, 2.0), Color(1.0, 0.5, 0.2))
	for i in 4:
		box(c + Vector3(randf_range(-5, 5), 0.5, randf_range(-5, 5)), Vector3(1.0, 1.0, 1.0), Color(0.45, 0.32, 0.22), randf() * PI)

func _altar() -> void:
	var c := Vector3(0, 0, -58)
	cyl(c, 15.0, 0.12, Color(0.14, 0.11, 0.13), false, -1.0, 28)
	cyl(c, 3.0, 0.3, Color(0.3, 0.16, 0.12), false, -1.0, 16)
	# anel de pilares de obsidiana (deixa a entrada sul livre)
	for i in 14:
		var a := TAU * i / 14.0
		var p := c + Vector3(cos(a) * 16.0, 0, sin(a) * 16.0)
		if p.z > c.z + 12.0 and absf(p.x) < 6.0:
			continue
		cyl(p, 0.7, randf_range(3.5, 6.0), Color(0.12, 0.1, 0.14))
	for sx in [-1, 1]:
		lantern(c + Vector3(sx * 9.0, 0, 9.0), Color(1.0, 0.45, 0.15))
	markers["arena"] = c

func _nature() -> void:
	# árvores mortas e pedras de basalto
	var clear := [[Vector3(-30, 0, 24), 16.0], [Vector3(44, 0, -36), 12.0], [Vector3(0, 0, -58), 18.0], [Vector3(0, 0, 0), 8.0],
		[Vector3(42, 0, 30), 5.0], [Vector3(-46, 0, -20), 5.0], [Vector3(16, 0, -30), 5.0], [Vector3(6, 0, 60), 7.0], [Vector3(-58, 0, -54), 7.0]]
	for i in 26:
		var t := i / 25.0
		clear.append([Vector3(0, 0, 72).lerp(Vector3(0, 0, 40), t), 3.5])
		clear.append([Vector3(0, 0, 40).lerp(Vector3(-11, 0, 6), t), 3.5])
		clear.append([Vector3(0, 0, 40).lerp(Vector3(29, 0, 6), t), 3.5])
		clear.append([Vector3(-11, 0, -6).lerp(Vector3(0, 0, -44), t), 3.5])
		clear.append([Vector3(29, 0, -6).lerp(Vector3(44, 0, -34), t), 3.5])
	var n: int = [50, 80, 110][Settings.quality]
	var pts := scatter(Vector3.ZERO, 68.0, n, 4.0, clear)
	var keep: Array = []
	for p in pts:
		if absf((p as Vector3).z) > 6.0:
			keep.append(p)
	trees(keep, "pine", Color(0.12, 0.1, 0.1), Color(0.22, 0.17, 0.17))
	for i in 24:
		var p := Vector3(randf_range(-68, 68), 0, randf_range(-68, 68))
		if absf(p.z) < 6.0 or absf(p.x) < 5.0:
			continue
		rock(p, randf_range(0.7, 2.0), Color(0.22, 0.2, 0.24))
	grass(scatter(Vector3.ZERO, 66.0, 160, 0.0, clear), Color(0.38, 0.3, 0.22))

func _secret_cave() -> void:
	# paredão de basalto com uma fenda estreita a leste
	var c: Vector3 = markers["cristais"]
	for i in 18:
		var a := TAU * i / 18.0
		if absf(wrapf(a, -PI, PI)) < 0.32:
			continue
		rock(c + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0), 1.8, Color(0.16, 0.14, 0.18))
	var crystal := Visuals.toon(Color(1.0, 0.55, 0.25), Color(0.9, 0.3, 0.1), 0.8)
	for i in 7:
		var a := randf() * TAU
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.35
		cm.height = randf_range(0.8, 1.8)
		cm.radial_segments = 5
		cm.rings = 1
		mesh(cm, crystal, c + Vector3(cos(a) * randf_range(2, 5), cm.height * 0.5, sin(a) * randf_range(2, 5)), randf() * PI)

func _pickups_and_chests() -> void:
	var crystal_pts := [Vector3(-56, 0, -52), Vector3(-60, 0, -57), Vector3(22, 0, 44), Vector3(-50, 0, 2), Vector3(56, 0, 10), Vector3(-24, 0, -40)]
	for i in crystal_pts.size():
		Props.pickup(self, "cristal%d" % i, "cristal_brasa", crystal_pts[i], func(): return Game.quests.is_active("s4"))
	Props.pickup(self, "mapa_ordem", "mapa_ordem", Vector3(44, 0, -38), func(): return Game.quests.is_active("m9"))
	Props.chest(self, "caverna", Vector3(-59, 0, -55), 0.5, { "coins": 220, "items": { "lamina_rubra": 1, "pergaminho_habilidade": 1 } })
	Props.chest(self, "aldeia", Vector3(-44, 0, 22), -0.6, { "coins": 90, "items": { "pocao_vida_grande": 2 } })
	Props.chest(self, "acampamento", Vector3(48, 0, -40), 0.2, { "coins": 150, "items": { "pocao_chakra": 3, "couraca_brasa": 1 } })

# ------------------------------------------------------------------ lava e chefe
func _process(delta: float) -> void:
	super._process(delta)
	var pl := Game.player as Player
	if pl == null or not is_instance_valid(pl):
		return
	if _ash:
		_ash.global_position = pl.global_position + Vector3(0, 9, 0)
	# lava queima quem pisa (pular por cima não queima)
	_lava_t -= delta
	var pp := pl.global_position
	if _lava_t <= 0.0 and pp.z > LAVA_Z0 and pp.z < LAVA_Z1 and not _on_bridge(pp.x) and not pl.is_airborne() and Game.ui_blocked == 0:
		_lava_t = 0.5
		pl.take_damage(maxf(8.0, Game.d.max_hp * 0.08), pp + Vector3(0, 0, 1), 0.0, true)
		Fx.burst(pp + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.15), 10, 3.0, 0.4)
		if not Game.has_flag("dica_lava"):
			Game.set_flag("dica_lava")
			Events.toast.emit("A lava queima! Use as pontes de pedra.", "red")

func _on_objective_changed() -> void:
	super._on_objective_changed()
	var o := Game.tracked_objective()
	if boss and is_instance_valid(boss) and not o.is_empty() and o.objective.get("type", "") == "boss":
		(boss as Variant).activate()
