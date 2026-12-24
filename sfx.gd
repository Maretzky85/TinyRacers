extends Node
const NAMES = ["bump", "pop", "boost", "rocket", "spin", "pick", "beep", "go", "win", "boom", "splat"]
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var muted := false
var songs: Array = []     # [{id, name}] from music/list.json
var juke := 0             # 0 = shuffle, 1..n = that song, n + 1 = music off
var last_song := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	muted = DisplayServer.get_name() == "headless"
	for n in NAMES:
		if ResourceLoader.exists("res://audio/%s.wav" % n):
			streams[n] = load("res://audio/%s.wav" % n)
	if FileAccess.file_exists("res://music/list.json"):
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://music/list.json"))
		if l is Array: songs = l.filter(func(s): return ResourceLoader.exists("res://music/%s.ogg" % s.id))
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -13
	add_child(music)

func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if muted or not streams.has(n): return
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = vol
			p.pitch_scale = pitch
			p.play()
			return

func juke_name() -> String:
	if juke == 0: return "SHUFFLE"
	return "MUSIC OFF" if juke > songs.size() else str(songs[juke - 1].name).to_upper()

## Left/right on the jukebox: plays the choice straight away.
func juke_step(d: int) -> void:
	juke = posmod(juke + d, songs.size() + 2)
	play_music("race" if juke == 0 else "menu")

func _song(k: int) -> void:
	last_song = k
	var s = load("res://music/%s.ogg" % songs[k].id)
	if music.stream == s and music.playing: return
	s.loop = true
	music.volume_db = -9
	music.stream = s
	music.play()

## "race", "menu", "dance", or "" to stop.
func play_music(n: String) -> void:
	if muted: return
	if n != "" and juke > songs.size():
		music.stop()
		return
	if n != "" and juke > 0:
		_song(juke - 1)
		return
	if n == "race" and not songs.is_empty():   # shuffle, never the same song twice in a row
		var k := randi() % songs.size()
		if k == last_song: k = (k + 1) % songs.size()
		_song(k)
		return
	music.volume_db = -13
	var path := "res://audio/%s.wav" % n
	if n == "" or not ResourceLoader.exists(path):
		music.stop()
		return
	var s: AudioStreamWAV = load(path)
	if music.stream == s and music.playing: return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	music.stream = s
	music.play()
