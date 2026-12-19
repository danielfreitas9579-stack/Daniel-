## Materiais estilo anime (cel shading + contorno) e utilidades visuais.
class_name Visuals
extends RefCounted

const TOON := preload("res://assets/shaders/toon.gdshader")
const OUTLINE := preload("res://assets/shaders/outline.gdshader")
const ENERGY_SOLID := preload("res://assets/shaders/energy_solid.gdshader")
const ENERGY := preload("res://assets/shaders/energy.gdshader")
const RING := preload("res://assets/shaders/ring.gdshader")

static var _outline_mat: ShaderMaterial
static var _mat_cache: Dictionary = {}

static func outline_mat(thickness := 0.012) -> ShaderMaterial:
	var key := "outline_%.3f" % thickness
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	m.set_shader_parameter("thickness", thickness)
	_mat_cache[key] = m
	return m

## Material toon compartilhado (cenários). Use unique=true para personagens (piscar ao levar dano).
static func toon(color: Color, emission := Color.BLACK, rim := 0.2, outline := 0.0, unique := false) -> ShaderMaterial:
	var key := "t_%s_%s_%.2f_%.3f" % [color.to_html(), emission.to_html(), rim, outline]
	if not unique and _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission", emission)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("shade_color", color.darkened(0.45).lerp(Color(0.35, 0.33, 0.6), 0.45))
	if outline > 0.0 and Settings.outlines():
		m.next_pass = outline_mat(outline)
	if not unique:
		_mat_cache[key] = m
	return m

static func energy(color: Color, intensity := 1.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	# técnicas e explosões (intensidade alta) usam a versão opaca, que aparece de dia
	m.shader = ENERGY_SOLID if intensity >= 1.2 else ENERGY
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("intensity", intensity)
	return m

static func ring(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = RING
	m.set_shader_parameter("color", color)
	return m

## Troca os materiais de um modelo importado (.glb) por materiais toon únicos.
## Retorna a lista de materiais para efeitos (ex.: piscar branco).
static func apply_toon(root: Node, outline := 0.014, tint := Color.WHITE) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for mi in _meshes(root):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Settings.shadows() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			var col := Color(0.8, 0.8, 0.8)
			var nm := ""
			if src is BaseMaterial3D:
				col = (src as BaseMaterial3D).albedo_color
				nm = src.resource_name
			col = col * tint
			var emission := Color.BLACK
			var rim := 0.22
			var ol := outline
			match nm:
				"eye":
					emission = col * 0.6
					rim = 0.0
					ol = 0.0
				"white":
					emission = Color(0.8, 0.8, 0.8)
					ol = 0.0
				"glow":
					emission = col * 1.5
				"blade":
					rim = 0.7
					emission = col * 0.15
			var m := toon(col, emission, rim, ol, true)
			mi.set_surface_override_material(i, m)
			out.append(m)
	return out

static func _meshes(n: Node) -> Array[MeshInstance3D]:
	var arr: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		arr.append(n)
	for c in n.get_children():
		arr.append_array(_meshes(c))
	return arr

static func set_flash(mats: Array[ShaderMaterial], v: float) -> void:
	for m in mats:
		m.set_shader_parameter("flash", v)
