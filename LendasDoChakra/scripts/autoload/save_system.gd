## Salvamento local robusto.
##
## Formato do arquivo (JSON):
##   { "format": 1, "game_version": "...", "saved_at": 0, "data": "<json>", "checksum": "<sha256>" }
## O campo "data" é guardado como TEXTO, e o checksum é calculado sobre esse texto
## exato, então qualquer alteração ou corrompimento é detectado.
##
## Escrita segura: grava em save.tmp, confere a leitura, move o save atual para
## save.bak e só então renomeia o tmp para save.json. Se o app fechar no meio,
## sempre sobra um arquivo válido (o .json antigo, o .bak ou o .tmp completo).
extends Node

const FORMAT := 1
const DIR := "user://"
const MAIN := "user://save.json"
const BAK := "user://save.bak"
const TMP := "user://save.tmp"
const SALT := "lendas-do-chakra:aokiri"

var last_error := ""

func has_save() -> bool:
	return _read_valid(MAIN) != null or _read_valid(BAK) != null or _read_valid(TMP) != null

## Salva o dicionário. Retorna true se gravou e conferiu.
func save_data(data: Dictionary) -> bool:
	var payload := JSON.stringify(data)
	var wrapper := {
		"format": FORMAT,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0")),
		"saved_at": int(Time.get_unix_time_from_system()),
		"data": payload,
		"checksum": _hash(payload),
	}
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		last_error = "Não foi possível escrever o arquivo (%s)" % error_string(FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(wrapper))
	f.close()
	if _read_valid(TMP) == null:
		last_error = "Verificação do arquivo temporário falhou"
		return false
	var dir := DirAccess.open(DIR)
	if dir == null:
		last_error = "Sem acesso à pasta de dados"
		return false
	if FileAccess.file_exists(MAIN) and _read_valid(MAIN) != null:
		if FileAccess.file_exists(BAK):
			dir.remove("save.bak")
		dir.rename("save.json", "save.bak")
	elif FileAccess.file_exists(MAIN):
		dir.remove("save.json")  # principal corrompido: descarta
	var err := dir.rename("save.tmp", "save.json")
	if err != OK:
		last_error = "Falha ao finalizar o salvamento (%s)" % error_string(err)
		return false
	last_error = ""
	return true

## Carrega o melhor arquivo válido. Retorna {} se não houver nenhum.
## result["source"] diz de onde veio: main, backup ou tmp.
func load_data() -> Dictionary:
	for pair in [[MAIN, "main"], [TMP, "tmp"], [BAK, "backup"]]:
		var d: Variant = _read_valid(pair[0])
		if d != null:
			return { "data": d, "source": pair[1] }
	return {}

func delete_all() -> void:
	var dir := DirAccess.open(DIR)
	if dir == null:
		return
	for n in ["save.json", "save.bak", "save.tmp"]:
		if dir.file_exists(n):
			dir.remove(n)

func _hash(s: String) -> String:
	return (SALT + s).sha256_text()

func _read_valid(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	var w: Variant = JSON.parse_string(text)
	if typeof(w) != TYPE_DICTIONARY:
		return null
	if int(w.get("format", -1)) > FORMAT or int(w.get("format", -1)) < 1:
		return null
	var payload: Variant = w.get("data")
	if typeof(payload) != TYPE_STRING or str(w.get("checksum", "")) != _hash(payload):
		return null
	var d: Variant = JSON.parse_string(payload)
	if typeof(d) != TYPE_DICTIONARY:
		return null
	return _migrate(d, int(w.get("format", 1)))

## Converte saves antigos para o formato atual (preparado para atualizações).
func _migrate(d: Dictionary, from_format: int) -> Dictionary:
	# FORMAT 1 é o primeiro; futuras versões adicionam conversões aqui.
	return d
