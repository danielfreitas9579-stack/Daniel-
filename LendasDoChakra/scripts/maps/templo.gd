## Templo Abandonado: corredor sombrio com armadilhas, guardiões de elite e a arena do chefe Varkun.
extends MapBase

var boss: Enemy

func _init() -> void:
	map_id = "templo"
	title = "Templo Abandonado"
	music_day = "music_templo"
	music_night = "music_templo"
	ambience = "templo"
	indoor = true
	size = Vector2(56, 120)

func build() -> void:
	seed(3003)
	ground(Color(0.26, 0.24, 0.3), Color(0.2, 0.19, 0.25), 0.3)
	var wallc := Color(0.33, 0.3, 0.38)
	var trim := Color(0.5, 0.2, 0.3)
	# corredor (z de 52 a 2), largura 12
	box(Vector3(6.5, 3.0, 27), Vector3(1.0, 6.0, 50), wallc)
	box(Vector3(-6.5, 3.0, 8.5), Vector3(1.0, 6.0, 13), wallc)   # parede esquerda com abertura
	box(Vector3(-6.5, 3.0, 38.5), Vector3(1.0, 6.0, 27), wallc)  # para o salão oculto (z 15–25)
	for i in 8:
		var z := 48.0 - i * 6.0
		for sx in [-1, 1]:
			cyl(Vector3(sx * 4.8, 0, z), 0.5, 5.5, Color(0.42, 0.38, 0.46))
			if i % 2 == 0:
				lantern(Vector3(sx * 5.5, 0, z - 3.0), Color(0.75, 0.45, 1.0))
	box(Vector3(0, 6.2, 27), Vector3(14, 0.5, 50), wallc.darkened(0.3), 0.0, false)
	# armadilhas
	Props.trap(self, Vector3(-2, 0, 36), 0.0)
	Props.trap(self, Vector3(2, 0, 36), 1.5)
	Props.trap(self, Vector3(0, 0, 22), 0.7)
	Props.trap(self, Vector3(-3, 0, 14), 2.0)
	Props.trap(self, Vector3(3, 0, 14), 0.2)
	# salão lateral com baú (área secreta atrás de um pilar quebrado)
	box(Vector3(-12, 3.0, 20), Vector3(1.0, 6.0, 10), wallc)
	box(Vector3(-9.0, 3.0, 15.5), Vector3(6, 6.0, 1.0), wallc)
	box(Vector3(-9.0, 3.0, 24.5), Vector3(6, 6.0, 1.0), wallc)
	Props.chest(self, "salao", Vector3(-10, 0, 20), PI * 0.5, { "coins": 150, "items": { "pocao_vida_grande": 2, "katana_aco_azul": 1 } })
	# a parede esquerda tem uma abertura para o salão
	areas.append({ "id": "templo_salao", "title": "Salão Oculto", "pos": Vector3(-10, 0, 20), "radius": 3.0 })
	# arena circular (centro z = -30, raio 17)
	var c := Vector3(0, 0, -30)
	cyl(c + Vector3(0, -0.02, 0), 17.0, 0.05, Color(0.3, 0.26, 0.32), false, -1.0, 32)
	cyl(c + Vector3(0, -0.01, 0), 6.0, 0.06, trim, false, -1.0, 24)
	for i in 20:
		var a := TAU * i / 20.0
		var p := c + Vector3(sin(a) * 18.0, 0, cos(a) * 18.0)
		if a < 0.25 or a > TAU - 0.25:
			continue  # abertura voltada para o corredor (z+)
		box(p + Vector3(0, 3.5, 0), Vector3(6.0, 7.0, 1.2), wallc, a)
		if i % 4 == 0:
			cyl(p * 0.92 + c * 0.08, 0.6, 7.0, Color(0.45, 0.4, 0.5))
	# estátua quebrada e braseiros
	for sx in [-1, 1]:
		cyl(c + Vector3(sx * 10.0, 0, -8.0), 0.7, 1.2, Color(0.4, 0.35, 0.4))
		var fire := Visuals.toon(Color(1.0, 0.5, 0.3), Color(1.0, 0.4, 0.1), 0.0)
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 0.8
		mesh(sm, fire, c + Vector3(sx * 10.0, 1.5, -8.0), 0.0, false)
		lantern(c + Vector3(sx * 12.0, 0, 4.0), Color(1.0, 0.5, 0.25))
	box(Vector3(0, 3.5, -50), Vector3(30, 7, 1), wallc)
	markers["arena"] = c + Vector3(0, 0, 12)
	markers["entrada"] = Vector3(0, 0, 48)
	# inimigos de elite
	enemy_groups.append({ "type": "guardiao", "level": 4, "pos": Vector3(0, 0, 28), "count": 1, "radius": 0.5 })
	enemy_groups.append({ "type": ["guerreiro_cinza", "arqueiro"], "level": 4, "pos": Vector3(0, 0, 8), "count": 3, "radius": 3.0 })
	enemy_groups.append({ "type": "guardiao", "level": 5, "pos": Vector3(0, 0, 0), "count": 1, "radius": 0.5 })
	# chefe
	if Game.quests.is_active("m5") and not Game.has_flag("varkun_derrotado"):
		boss = spawn_enemy("varkun", 6, c + Vector3(0, 0, -6))
		Events.boss_defeated.connect(func(_id): Game.set_flag("varkun_derrotado"))
	portal(Vector3(0, 0, 54), "bosque", "templo", "Sair do Templo")
	spawns["entrada"] = [Vector3(0, 0, 48), 0.0]
	spawns["respawn"] = [Vector3(0, 0, 48), 0.0]
	areas.append({ "id": "templo", "title": "Templo Abandonado", "pos": Vector3(0, 0, 48), "radius": 6.0 })

func _on_objective_changed() -> void:
	super._on_objective_changed()
	var o := Game.tracked_objective()
	if boss and is_instance_valid(boss) and not o.is_empty() and o.objective.get("type", "") == "boss":
		(boss as Variant).activate()
