## Banco de dados: carrega os arquivos de data/ (configuração separada da lógica).
extends Node

var config: Dictionary = {}
var items: Dictionary = {}
var enemies: Dictionary = {}
var abilities: Dictionary = {}
var quests: Dictionary = {}
var speakers: Dictionary = {}
var voices: Dictionary = {}           # falas gravadas que existem (data/voices.json)
var lines: Dictionary = {}

const RARITY_COLORS := {
	"comum": Color("#c9c9d6"), "rara": Color("#4fa8ff"),
	"epica": Color("#b46bff"), "lendaria": Color("#ffb83d"),
}
const RARITY_NAMES := { "comum": "Comum", "rara": "Rara", "epica": "Épica", "lendaria": "Lendária" }

func _ready() -> void:
	config = _load("res://data/config.json")
	items = _load("res://data/items.json")
	enemies = _load("res://data/enemies.json")
	abilities = _load("res://data/abilities.json")
	quests = _load("res://data/quests.json")
	var d := _load("res://data/dialogues.json")
	speakers = d.get("speakers", {})
	lines = d.get("lines", {})
	voices = _load("res://data/voices.json")

func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Db: não foi possível abrir %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Db: JSON inválido em %s" % path)
		return {}
	return parsed

func item(id: String) -> Dictionary:
	return items.get(id, {})

func item_name(id: String) -> String:
	return str(items.get(id, {}).get("name", id))

func rarity_color(r: String) -> Color:
	return RARITY_COLORS.get(r, Color.WHITE)

func stat(key: String) -> float:
	return float(config.get("stats", {}).get(key, 0.0))
