## Configurações do jogador (volume, gráficos, controles), salvas em user://settings.cfg.
extends Node

const PATH := "user://settings.cfg"
var master := 0.9
var music := 0.7
var sfx := 0.9
var voice := 1.0          # volume das falas (0 = sem vozes)
var quality := 1            # 0 baixa, 1 média, 2 alta
var controls_scale := 1.0   # 0.7 a 1.4
var camera_sensitivity := 1.0
var attack_cinematics := 2  # 0 desligadas, 1 curtas, 2 completas

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		master = clampf(float(cf.get_value("audio", "master", master)), 0.0, 1.0)
		music = clampf(float(cf.get_value("audio", "music", music)), 0.0, 1.0)
		sfx = clampf(float(cf.get_value("audio", "sfx", sfx)), 0.0, 1.0)
		voice = clampf(float(cf.get_value("audio", "voice", voice)), 0.0, 1.0)
		quality = clampi(int(cf.get_value("video", "quality", quality)), 0, 2)
		controls_scale = clampf(float(cf.get_value("controls", "scale", controls_scale)), 0.7, 1.4)
		camera_sensitivity = clampf(float(cf.get_value("controls", "camera", camera_sensitivity)), 0.3, 2.5)
		attack_cinematics = clampi(int(cf.get_value("video", "attack_cinematics", attack_cinematics)), 0, 2)
	elif OS.has_feature("web") or OS.has_feature("mobile"):
		quality = 1

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "master", master)
	cf.set_value("audio", "music", music)
	cf.set_value("audio", "sfx", sfx)
	cf.set_value("audio", "voice", voice)
	cf.set_value("video", "quality", quality)
	cf.set_value("video", "attack_cinematics", attack_cinematics)
	cf.set_value("controls", "scale", controls_scale)
	cf.set_value("controls", "camera", camera_sensitivity)
	cf.save(PATH)
	Events.settings_changed.emit()

## Parâmetros gráficos por qualidade (usados pelos mapas e efeitos).
func shadows() -> bool: return quality >= 1
func outlines() -> bool: return quality >= 1
func particles_mult() -> float: return [0.35, 0.7, 1.0][quality]
func render_scale() -> float: return [0.7, 0.85, 1.0][quality]
func fog() -> bool: return quality >= 1
func view_distance() -> float: return [45.0, 70.0, 110.0][quality]
