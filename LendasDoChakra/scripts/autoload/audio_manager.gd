## Áudio: música com transição suave e efeitos com várias vozes.
## Ônibus de áudio: Master > Music, SFX (volumes individuais nas configurações).
extends Node

## Músicas ficam em res://assets/audio/music_<id>.ogg. Aceita "vila" ou "music_vila".
static func _music_path(id: String) -> String:
	return "res://assets/audio/%s.ogg" % (id if id.begins_with("music_") else "music_" + id)

var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current := ""
var _cache: Dictionary = {}
var _voice := 0
var _last_play: Dictionary = {}
var _voice_p: AudioStreamPlayer   # fala do diálogo (uma por vez)
var _bark_p: AudioStreamPlayer    # gritos de combate
var _bark_until := 0
var _amb_p: AudioStreamPlayer     # som ambiente da região (vento, lava, pássaros)
var _amb := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus(1); AudioServer.set_bus_name(1, "Music"); AudioServer.set_bus_send(1, "Master")
		AudioServer.add_bus(2); AudioServer.set_bus_name(2, "SFX"); AudioServer.set_bus_send(2, "Master")
	if AudioServer.get_bus_index("Voice") == -1:
		var vi := AudioServer.bus_count
		AudioServer.add_bus(vi); AudioServer.set_bus_name(vi, "Voice"); AudioServer.set_bus_send(vi, "Master")
	_music_a = _make_music(); _music_b = _make_music()
	_voice_p = AudioStreamPlayer.new()
	_voice_p.bus = "Voice"
	add_child(_voice_p)
	_amb_p = AudioStreamPlayer.new()
	_amb_p.bus = "SFX"
	add_child(_amb_p)
	_bark_p = AudioStreamPlayer.new()
	_bark_p.bus = "Voice"
	add_child(_bark_p)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	apply_volumes()
	Events.settings_changed.connect(apply_volumes)

func _make_music() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	add_child(p)
	return p

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, Settings.master)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, Settings.music)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(0.0001, Settings.sfx)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(maxf(0.0001, Settings.voice)))
	# a música abaixa um pouco enquanto alguém fala
	_duck()

func _stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	_cache[path] = s
	return s

## Troca a música com cruzamento de 1,2 s.
func music(id: String) -> void:
	if id.begins_with("music_"):
		id = id.trim_prefix("music_")
	if id == _current:
		return
	var s := _stream(_music_path(id))
	if s == null:
		push_warning("música não encontrada: " + id)
		return
	_current = id
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	var old := _music_a if _music_a.playing else _music_b
	var nw := _music_b if old == _music_a else _music_a
	nw.stream = s
	nw.volume_db = -40.0
	nw.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nw, "volume_db", 0.0, 1.2)
	if old.playing:
		tw.tween_property(old, "volume_db", -40.0, 1.2)
		tw.chain().tween_callback(old.stop)

func current_music() -> String:
	return _current

func sfx(name: String, pitch_var: float = 0.06, vol_db: float = 0.0) -> void:
	# evita o mesmo som dezenas de vezes no mesmo quadro
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(name, 0)) < 35:
		return
	_last_play[name] = now
	var s := _stream("res://assets/audio/sfx_%s.ogg" % name)
	if s == null:
		return
	var p := _players[_voice]
	_voice = (_voice + 1) % _players.size()
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = vol_db
	p.play()

# ------------------------------------------------------------------ vozes
## Fala de uma linha de diálogo (para a anterior). Só toca se o arquivo existe (data/voices.json).
func voice_line(dialogue_id: String, index: int) -> void:
	stop_voice()
	if Settings.voice <= 0.01:
		return
	var have: Array = Db.voices.get("lines", {}).get(dialogue_id, [])
	if not (have.has(index) or have.has(float(index))):   # JSON guarda números como float
		return
	var s := _stream("res://assets/audio/voice/%s_%d.ogg" % [dialogue_id, index])
	if s == null:
		return
	_voice_p.stream = s
	_voice_p.play()
	_duck()

func stop_voice() -> void:
	if _voice_p and _voice_p.playing:
		_voice_p.stop()
	_duck()

## Grito curto de combate. chance < 1 deixa os golpes comuns sem gritar toda hora.
func bark(id: String, chance := 1.0, force := false) -> void:
	if Settings.voice <= 0.01 or randf() > chance:
		return
	var now := Time.get_ticks_msec()
	if not force and (now < _bark_until or (_voice_p and _voice_p.playing)):
		return
	if not (Db.voices.get("barks", []) as Array).has(id):
		return
	var s := _stream("res://assets/audio/voice/bark_%s.ogg" % id)
	if s == null:
		return
	_bark_p.stream = s
	_bark_p.pitch_scale = randf_range(0.97, 1.03)
	_bark_p.play()
	_bark_until = now + int(s.get_length() * 1000.0) + 350

func _duck() -> void:
	var talking := _voice_p != null and _voice_p.playing
	var mi := AudioServer.get_bus_index("Music")
	var base := linear_to_db(maxf(0.0001, Settings.music))
	AudioServer.set_bus_volume_db(mi, base - (7.0 if talking else 0.0))

func _process(_delta: float) -> void:
	# devolve o volume da música quando a fala termina
	if _voice_p and not _voice_p.playing and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) < linear_to_db(maxf(0.0001, Settings.music)) - 0.5:
		_duck()

## Som ambiente em laço (troca com fade). "" desliga.
func ambience(id: String) -> void:
	if id == _amb:
		return
	_amb = id
	var tw := create_tween()
	if _amb_p.playing:
		tw.tween_property(_amb_p, "volume_db", -40.0, 0.8)
	tw.tween_callback(func():
		_amb_p.stop()
		if _amb == "":
			return
		var s := _stream("res://assets/audio/amb_%s.ogg" % _amb)
		if s == null:
			return
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_amb_p.stream = s
		_amb_p.volume_db = -40.0
		_amb_p.play()
		create_tween().tween_property(_amb_p, "volume_db", -9.0, 1.5))
