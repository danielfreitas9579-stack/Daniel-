## Vila de Aokiri: casas, área de treino, loja da Mirei, mestre Hoshin, aldeões com rotina.
extends MapBase

func _init() -> void:
	map_id = "vila"
	title = "Vila de Aokiri"
	music_day = "music_vila"
	music_night = "music_noite"
	ambience = "vila"
	size = Vector2(96, 96)

func build() -> void:
	seed(1001)
	ground(Color(0.36, 0.52, 0.36), Color(0.3, 0.45, 0.33), 0.12)
	# praça central e caminhos
	var stone := Color(0.62, 0.58, 0.52)
	var dirt := Color(0.58, 0.48, 0.36)
	cyl(Vector3(0, -0.02, 0), 9.0, 0.06, stone, false, -1.0, 24)
	path(Vector3(0, 0, 9), Vector3(0, 0, 46), 4.0, dirt)
	path(Vector3(0, 0, -9), Vector3(0, 0, -46), 4.0, dirt)
	path(Vector3(-9, 0, 0), Vector3(-30, 0, 0), 3.5, dirt)
	path(Vector3(9, 0, 0), Vector3(30, 0, 0), 3.5, dirt)
	# poço/fonte central com cristal de chakra
	cyl(Vector3(0, 0, 0), 1.8, 0.8, Color(0.5, 0.5, 0.56))
	water(Vector3(0, 0.75, 0), Vector2(3.0, 3.0))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.45
	cm.height = 1.6
	cm.radial_segments = 6
	mesh(cm, Visuals.toon(Color(0.5, 0.85, 1.0), Color(0.2, 0.55, 0.9), 0.6), Vector3(0, 1.9, 0))
	# casas (cores de madeira clara e telhados azul-ardósia / vinho)
	var walls := [Color(0.88, 0.78, 0.62), Color(0.82, 0.72, 0.58), Color(0.9, 0.82, 0.68)]
	var roofs := [Color(0.22, 0.3, 0.45), Color(0.45, 0.2, 0.22), Color(0.25, 0.25, 0.32)]
	var houses := [
		[Vector3(-16, 0, -16), 0.4, 7.0, 6.0, 1], [Vector3(16, 0, -16), -0.4, 7.0, 6.0, 2],
		[Vector3(-17, 0, 17), PI - 0.4, 6.0, 5.5, 1], [Vector3(20, 0, 18), PI + 0.5, 8.0, 6.0, 1],
		[Vector3(-30, 0, -26), 0.8, 6.0, 5.0, 1], [Vector3(30, 0, -28), -0.8, 6.0, 5.0, 1],
		[Vector3(34, 0, 6), -PI * 0.5, 7.0, 6.0, 2], [Vector3(-12, 0, 32), PI, 6.0, 5.0, 1],
		[Vector3(13, 0, 33), PI, 6.5, 5.0, 1], [Vector3(-36, 0, 20), PI * 0.5, 6.0, 5.0, 1],
	]
	for i in houses.size():
		var h: Array = houses[i]
		house(h[0], h[1], h[2], h[3], walls[i % 3], roofs[i % 3], h[4])
	# casa do mestre (maior) com portal vermelho
	house(Vector3(-28, 0, -6), PI * 0.5, 9.0, 7.0, Color(0.88, 0.82, 0.7), Color(0.4, 0.14, 0.16), 2)
	# área de treino: chão de areia, cerca e bonecos
	cyl(Vector3(-22, -0.01, 6), 6.5, 0.05, Color(0.78, 0.7, 0.52), false, -1.0, 20)
	for i in 3:
		Props.dummy(self, Vector3(-25 + i * 3.0, 0, 9.0))
	for i in 10:
		var a := TAU * i / 10.0
		if absf(a - 0.0) < 0.4:
			continue
		cyl(Vector3(-22 + cos(a) * 6.8, 0, 6 + sin(a) * 6.8), 0.1, 1.0, Color(0.45, 0.32, 0.22), true, -1.0, 6)
	markers["treino"] = Vector3(-22, 0, 6)
	# barraca da Mirei (loja)
	box(Vector3(15, 1.0, 5), Vector3(4.0, 1.0, 1.4), Color(0.55, 0.35, 0.22))
	for sx in [-1, 1]:
		cyl(Vector3(15 + sx * 1.9, 0, 4.3), 0.08, 2.8, Color(0.4, 0.28, 0.2), false, -1.0, 6)
	box(Vector3(15, 2.9, 4.8), Vector3(4.6, 0.15, 2.4), Color(0.85, 0.35, 0.3), 0.0, false)
	for i in 4:
		box(Vector3(13.6 + i * 0.9, 1.65, 5), Vector3(0.3, 0.3, 0.3), [Color(1, 0.3, 0.3), Color(0.3, 0.6, 1), Color(0.3, 0.9, 0.5), Color(1, 0.8, 0.3)][i], 0.0, false, Color(0.15, 0.1, 0.1))
	markers["mirei"] = Vector3(15, 0, 3)
	# portões
	gate(Vector3(0, 0, 40), 0.0)
	gate(Vector3(0, 0, -40), 0.0, Color(0.3, 0.35, 0.55))
	markers["portao"] = Vector3(0, 0, 34)
	markers["saida_norte"] = Vector3(0, 0, -44)
	# lanternas e natureza
	for p in [Vector3(-3, 0, 12), Vector3(3, 0, -12), Vector3(-12, 0, 3), Vector3(12, 0, -3), Vector3(3, 0, 28), Vector3(-3, 0, -28)]:
		lantern(p)
	var ring_pts := []
	for i in 70:
		var a := randf() * TAU
		var r := randf_range(40.0, 47.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < 5.0:
			continue
		ring_pts.append(p)
	trees(ring_pts, "pine", Color(0.33, 0.23, 0.18), Color(0.2, 0.42, 0.34))
	trees([Vector3(-8, 0, -24), Vector3(8, 0, 24), Vector3(24, 0, -6), Vector3(-26, 0, 30), Vector3(26, 0, 30), Vector3(-8, 0, 22)], "round", Color(0.38, 0.26, 0.2), Color(0.92, 0.62, 0.72))
	grass(scatter(Vector3.ZERO, 44.0, 260, 0.0, [[Vector3.ZERO, 10.0], [Vector3(-22, 0, 6), 7.0]]), Color(0.32, 0.55, 0.32))
	for p in [Vector3(-40, 0, -6), Vector3(38, 0, -16), Vector3(-6, 0, 38), Vector3(40, 0, 30)]:
		rock(p, randf_range(1.0, 1.8))
	water(Vector3(26, 0.04, -30), Vector2(10, 7))
	# NPCs
	add_child(Npc.new().setup("hoshin", "hoshin", Vector3(-18, 0, 2), { "routine": [] }))
	add_child(Npc.new().setup("mirei", "mirei", Vector3(15, 0, 3.4), { "merchant": true }))
	add_child(Npc.new().setup("tomo", "aldeao", Vector3(6, 0, -14), { "idle": "tomo_idle",
		"routine": [{ "from": 6.0, "to": 12.0, "pos": Vector3(6, 0, -14) }, { "from": 12.0, "to": 19.0, "pos": Vector3(4, 0, 6) }] }))
	add_child(Npc.new().setup("aya", "aldea", Vector3(-5, 0, 14), { "idle": "aya_idle", "night": "aya_noite",
		"routine": [{ "from": 7.0, "to": 13.0, "pos": Vector3(-5, 0, 14) }, { "from": 13.0, "to": 19.0, "pos": Vector3(-10, 0, -4) }, { "from": 19.0, "to": 7.0, "pos": Vector3(-12, 0, 28) }] }))
	if Game.quests.is_done("m4"):
		add_child(Npc.new().setup("ryo", "ryo", Vector3(-20, 0, 12), { "idle": "ryo_idle" }))
	for i in 3:
		var p := Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
		add_child(Npc.new().setup("aldeao%d" % i, ["aldeao", "aldea"][i % 2], p, { "name": ["Aldeão", "Aldeã", "Pescador"][i], "idle": "",
			"routine": [{ "from": 6.0, "to": 19.0, "pos": p }] }))
	markers["hoshin"] = Vector3(-18, 0, 2)
	markers["tomo"] = Vector3(6, 0, -14)
	# baú escondido atrás da casa do mestre
	Props.chest(self, "mestre", Vector3(-34, 0, -12), 0.5, { "coins": 60, "items": { "pocao_chakra": 2 } })
	# saídas
	portal(Vector3(0, 0, -46), "bosque", "sul", "Bosque das Sombras", _can_leave)
	portal(Vector3(0, 0, 45), "brasa", "sul", "Terras de Brasa", _can_go_south)
	markers["saida_sul"] = Vector3(0, 0, 43)
	spawns["sul"] = [Vector3(0, 0, 39), 0.0]
	spawns["inicio"] = [Vector3(-14, 0, 4), -PI * 0.5]
	spawns["norte"] = [Vector3(0, 0, -40), 0.0]
	spawns["respawn"] = [Vector3(2, 0, 10), 0.0]
	areas.append({ "id": "vila", "title": "Vila de Aokiri", "pos": Vector3.ZERO, "radius": 60.0 })
	# ataque da Ordem da Cinza (missão 2): inimigos surgem no portão e na praça
	quest_spawns["ataque_vila"] = { "types": ["ladrao", "guerreiro_cinza", "ladrao"], "level": 2,
		"points": [Vector3(0, 0, 32), Vector3(-6, 0, 24), Vector3(6, 0, 22), Vector3(-4, 0, 12), Vector3(5, 0, 14), Vector3(0, 0, 28)],
		"announce": "A Ordem da Cinza invadiu a vila!" }
	# Sombras de Sairen (Capítulo 3)
	quest_spawns["sombras_vila"] = { "types": ["sombra_cinza", "espectro_gelo", "sombra_cinza", "espectro_gelo", "sombra_cinza"], "level": 9, "tag": "sombras",
		"points": [Vector3(-10, 0, 6), Vector3(-24, 0, 6), Vector3(-16, 0, 14), Vector3(-22, 0, -4), Vector3(-8, 0, -2)],
		"announce": "As Sombras de Sairen invadiram Aokiri!" }
	if Game.quests.is_active("m2"):
		_fires()

func _can_go_south() -> bool:
	if Game.quests.is_done("m5"):
		return true
	Events.request_dialogue.emit("brasa_trancada", func(): pass)
	return false

func _can_leave() -> bool:
	if not Game.quests.is_done("m2"):
		Events.toast.emit("O Mestre Hoshin pediu para você não sair da vila ainda.", "red")
		return false
	return true

## Fogo nas casas durante o ataque (partículas leves).
func _fires() -> void:
	for p in [Vector3(-16, 3.5, -16), Vector3(20, 3.5, 18), Vector3(-12, 3.5, 32)]:
		var f := CPUParticles3D.new()
		f.amount = maxi(6, int(28 * Settings.particles_mult()))
		f.lifetime = 1.1
		f.mesh = Fx._particle_mesh()
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 1.6
		f.direction = Vector3.UP
		f.spread = 15.0
		f.gravity = Vector3(0, 3.0, 0)
		f.initial_velocity_min = 0.5
		f.initial_velocity_max = 1.5
		f.scale_amount_min = 2.0
		f.scale_amount_max = 4.0
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.75, 0.3, 0.9))
		g.set_color(1, Color(0.6, 0.1, 0.05, 0.0))
		f.color_ramp = g
		f.position = p
		add_child(f)
		if _lights_budget > 0:
			_lights_budget -= 1
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.2)
			l.light_energy = 2.5
			l.omni_range = 10.0
			l.position = p
			add_child(l)
