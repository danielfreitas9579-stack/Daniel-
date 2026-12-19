## Minimapa leve desenhado em 2D (sem câmera extra): jogador, inimigos, NPCs,
## saídas e o objetivo atual (estrela dourada presa à borda quando está longe).
class_name Minimap
extends Control

const SCALE := 1.7   # pixels por metro
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	if _t > 0.1:
		_t = 0.0
		queue_redraw()

func _draw() -> void:
	var r := size.x * 0.5
	var c := size * 0.5
	draw_circle(c, r, Color(0.04, 0.05, 0.12, 0.82))
	draw_arc(c, r - 1, 0, TAU, 48, Color(0.45, 0.55, 1.0, 0.7), 2.0, true)
	var pl := Game.player
	var main := get_tree().current_scene
	if pl == null or not is_instance_valid(pl) or main == null:
		return
	var map: MapBase = main.get("map")
	if map == null:
		return
	var pp: Vector3 = pl.global_position
	var to_map := func(w: Vector3) -> Vector2:
		return c + Vector2(w.x - pp.x, w.z - pp.z) * SCALE
	for p in map.portals:
		var v: Vector2 = to_map.call(p.pos)
		if v.distance_to(c) < r - 6:
			draw_circle(v, 5, Color(0.45, 0.75, 1.0))
	for n in get_tree().get_nodes_in_group("npcs"):
		if (n as Node3D).visible:
			var v: Vector2 = to_map.call((n as Node3D).global_position)
			if v.distance_to(c) < r - 4:
				draw_circle(v, 3.5, Color(0.5, 1.0, 0.6))
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e as Enemy).dead:
			var v: Vector2 = to_map.call((e as Node3D).global_position)
			if v.distance_to(c) < r - 4:
				draw_circle(v, 4.5 if e.type_id == "varkun" else 3.0, Color(1.0, 0.3, 0.35))
	var op: Variant = map.objective_pos()
	if op != null:
		var v: Vector2 = to_map.call(op)
		if v.distance_to(c) > r - 10:
			v = c + (v - c).normalized() * (r - 10)
		_star(v, 8.0, Color(1.0, 0.8, 0.3))
	# jogador: seta na direção em que ele olha
	var f: Vector3 = (pl as Player).facing
	var dir := Vector2(f.x, f.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([c + dir * 9, c - dir * 6 + side * 6, c - dir * 3, c - dir * 6 - side * 6]), Color(0.5, 0.9, 1.0))

func _star(p: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.45))
	draw_colored_polygon(pts, col)
