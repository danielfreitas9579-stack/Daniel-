## Bosque das Sombras: floresta densa, ervas, clareira escondida, inimigos e a entrada do templo.
extends MapBase

func _init() -> void:
	map_id = "bosque"
	title = "Bosque das Sombras"
	music_day = "music_bosque"
	music_night = "music_noite"
	ambience = "bosque"
	size = Vector2(130, 130)

func build() -> void:
	seed(2002)
	ground(Color(0.2, 0.36, 0.3), Color(0.16, 0.28, 0.26), 0.15)
	env.environment.fog_density = 0.02
	var dirt := Color(0.42, 0.36, 0.3)
	# trilhas
	path(Vector3(0, 0, 64), Vector3(0, 0, 10), 3.5, dirt)
	path(Vector3(0, 0, 10), Vector3(40, 0, -10), 3.0, dirt)
	path(Vector3(40, 0, -10), Vector3(58, 0, -40), 3.0, dirt)
	path(Vector3(0, 0, 10), Vector3(-30, 0, -20), 3.0, dirt)
	path(Vector3(-30, 0, -20), Vector3(-62, 0, -10), 3.0, Color(0.6, 0.62, 0.68))   # trilha oeste (Capítulo 3)
	markers["trilha_oeste"] = Vector3(-58, 0, -10)
	markers["centro"] = Vector3(0, 0, 0)
	markers["clareira_ryo"] = Vector3(40, 0, -10)
	markers["portao_templo"] = Vector3(58, 0, -42)
	markers["ervas"] = Vector3(-30, 0, 10)
	markers["segredo"] = Vector3(-50, 0, -48)
	# árvores densas, deixando livres trilhas e clareiras
	var clear := [[Vector3(0, 0, 0), 9.0], [Vector3(40, 0, -10), 9.0], [Vector3(-50, 0, -48), 7.0], [Vector3(58, 0, -42), 8.0], [Vector3(0, 0, 50), 6.0]]
	for i in 26:
		var t := i / 25.0
		clear.append([Vector3(0, 0, 64).lerp(Vector3(0, 0, 10), t), 3.5])
		clear.append([Vector3(0, 0, 10).lerp(Vector3(40, 0, -10), t), 3.5])
		clear.append([Vector3(40, 0, -10).lerp(Vector3(58, 0, -40), t), 3.5])
		clear.append([Vector3(0, 0, 10).lerp(Vector3(-30, 0, -20), t), 3.5])
		clear.append([Vector3(-30, 0, -20).lerp(Vector3(-64, 0, -10), t), 3.5])
	var n: int = [90, 150, 210][Settings.quality]
	var pts := scatter(Vector3.ZERO, 64.0, n, 3.2, clear)
	var pines: Array = []
	var rounds: Array = []
	for i in pts.size():
		(pines if i % 3 else rounds).append(pts[i])
	trees(pines, "pine", Color(0.26, 0.19, 0.16), Color(0.12, 0.3, 0.27))
	trees(rounds, "round", Color(0.3, 0.22, 0.18), Color(0.25, 0.22, 0.42))
	# parede de árvores que esconde a clareira secreta (há uma passagem estreita a leste)
	var wall := []
	for i in 16:
		var a := TAU * i / 16.0
		if absf(wrapf(a - 0.0, -PI, PI)) < 0.3:
			continue
		wall.append(Vector3(-50 + cos(a) * 8.0, 0, -48 + sin(a) * 8.0))
	trees(wall, "pine", Color(0.26, 0.19, 0.16), Color(0.1, 0.25, 0.22))
	grass(scatter(Vector3.ZERO, 62.0, 380), Color(0.2, 0.42, 0.32))
	for i in 18:
		rock(Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)), randf_range(0.6, 1.6), Color(0.36, 0.38, 0.42))
	# riacho com ponte
	water(Vector3(-20, 0.04, 30), Vector2(26, 5))
	box(Vector3(0, 0.15, 30), Vector3(4.0, 0.3, 6.0), Color(0.5, 0.36, 0.25), 0.0, false)
	# cogumelos luminosos (luz ambiente à noite)
	var shroom := Visuals.toon(Color(0.5, 0.9, 1.0), Color(0.2, 0.6, 0.9), 0.5)
	for p in scatter(Vector3.ZERO, 60.0, 30):
		var sm := SphereMesh.new()
		sm.radius = 0.25
		sm.height = 0.3
		sm.radial_segments = 6
		sm.rings = 2
		mesh(sm, shroom, p + Vector3(0, 0.15, 0), 0.0, false)
	lantern(Vector3(3, 0, 56))
	lantern(Vector3(43, 0, -6), Color(0.6, 0.8, 1.0))
	# ruína na clareira central
	for i in 6:
		var a := TAU * i / 6.0
		cyl(Vector3(cos(a) * 6.0, 0, sin(a) * 6.0), 0.45, randf_range(1.0, 3.2), Color(0.5, 0.5, 0.56))
	# ervas lunares (missão secundária s1)
	var herb_pts := [Vector3(-30, 0, 10), Vector3(-36, 0, -10), Vector3(-22, 0, 20), Vector3(12, 0, 22), Vector3(26, 0, 6), Vector3(-12, 0, -34)]
	for i in herb_pts.size():
		Props.pickup(self, "erva%d" % i, "erva_lunar", herb_pts[i], func(): return Game.quests.is_active("s1"))
	# clareira secreta: pergaminho (s2) + baú
	Props.pickup(self, "pergaminho", "pergaminho_antigo", Vector3(-51, 0, -48), func(): return Game.quests.is_active("s2"))
	Props.chest(self, "segredo", Vector3(-53, 0, -50), 0.6, { "coins": 120, "items": { "pergaminho_habilidade": 1, "amuleto_jade": 1 } })
	Props.chest(self, "riacho", Vector3(-30, 0, 34), -0.4, { "coins": 45, "items": { "pocao_vida": 2 } })
	areas.append({ "id": "bosque", "title": "Bosque das Sombras", "pos": Vector3(0, 0, 50), "radius": 20.0 })
	areas.append({ "id": "bosque_segredo", "title": "Clareira Escondida", "pos": Vector3(-50, 0, -48), "radius": 7.0 })
	areas.append({ "id": "bosque_ruinas", "title": "Ruínas do Bosque", "pos": Vector3.ZERO, "radius": 9.0 })
	# Ryo (missão 4)
	if not Game.quests.is_done("m4"):
		add_child(Npc.new().setup("ryo", "ryo", Vector3(42, 0, -12), { "idle": "ryo_idle", "cond": func(): return Game.quests.is_active("m4") }))
	# inimigos
	enemy_groups.append({ "type": "ladrao", "level": 2, "pos": Vector3(-10, 0, 30), "count": 2, "radius": 4.0 })
	enemy_groups.append({ "type": ["ladrao", "guerreiro_cinza"], "level": 3, "pos": Vector3(0, 0, -2), "count": 3, "radius": 5.0 })
	enemy_groups.append({ "type": "arqueiro", "level": 3, "pos": Vector3(20, 0, 6), "count": 2, "radius": 3.0 })
	enemy_groups.append({ "type": ["guerreiro_cinza", "arqueiro"], "level": 3, "pos": Vector3(-28, 0, -16), "count": 3, "radius": 4.0 })
	enemy_groups.append({ "type": "renegado", "level": 4, "pos": Vector3(30, 0, 30), "count": 2, "radius": 3.0, "night_only": true })
	enemy_groups.append({ "type": "guardiao", "level": 4, "pos": Vector3(55, 0, -34), "count": 1, "radius": 1.0 })
	quest_spawns["emboscada"] = { "types": ["renegado", "guerreiro_cinza", "arqueiro"], "level": 3, "tag": "emboscada",
		"points": [Vector3(34, 0, -4), Vector3(46, 0, -4), Vector3(46, 0, -16), Vector3(34, 0, -16)],
		"announce": "Emboscada! Ninjas renegados cercam a clareira!" }
	portal(Vector3(0, 0, 63), "vila", "norte", "Vila de Aokiri")
	portal(Vector3(-63, 0, -10), "neve", "sul", "Picos de Shirayuki", _can_go_west)
	spawns["oeste"] = [Vector3(-58, 0, -10), -PI * 0.5]
	portal(Vector3(60, 0, -46), "templo", "entrada", "Templo Abandonado", _can_enter_temple)
	spawns["sul"] = [Vector3(0, 0, 58), 0.0]
	spawns["templo"] = [Vector3(56, 0, -38), PI * 0.8]
	spawns["respawn"] = [Vector3(0, 0, 56), 0.0]

func _can_go_west() -> bool:
	if Game.quests.is_done("m11"):
		return true
	Events.request_dialogue.emit("neve_trancada", func(): pass)
	return false

func _can_enter_temple() -> bool:
	if Game.quests.is_done("m4") or Game.quests.is_active("m5"):
		return true
	Events.request_dialogue.emit("templo_trancado", func(): pass)
	return false
