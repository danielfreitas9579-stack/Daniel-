## Áudio: música com transição suave e efeitos com várias vozes.
## Ônibus de áudio: Master > Music, SFX (volumes individuais nas configurações).
extends Node

const MUSIC := {
	"menu": "res://assets/audio/music_menu.ogg", "vila": "res://assets/audio/music_vila.ogg",
	"noite": "res://assets/audio/music_noite.ogg", "bosque": "res://assets/audio/music_bosque.ogg",
	"templo": "res://assets/audio/music_templo.ogg", "combate": "res://assets/audio/music_combate.ogg",
	"chefe": "res://assets/audio/music_chefe.ogg",
}
var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current := ""
var _cache: Dictionary = {}
var _voice := 0
var _last_play: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus(1); AudioServer.set_bus_name(1, "Music"); AudioServer.set_bus_send(1, "Master")
		AudioServer.add_bus(2); AudioServer.set_bus_name(2, "SFX"); AudioServer.set_bus_send(2, "Master")
	_music_a = _make_music(); _music_b = _make_music()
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
	if id == _current or not MUSIC.has(id):
		return
	_current = id
	var s := _stream(MUSIC[id])
	if s == null:
		return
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
