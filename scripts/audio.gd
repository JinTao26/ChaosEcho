extends Node

const NAMES := [
	"shoot_pistol", "shoot_shotgun", "shoot_staff", "hit", "enemy_die", "hurt",
	"dash", "pulse", "explosion", "pickup", "card", "wave", "boss_roar",
	"victory", "defeat", "click", "freeze", "lightning"
]

var streams := {}
var players: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var next_player := 0
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		streams[n] = load("res://assets/audio/%s.wav" % n)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	var bgm: AudioStreamWAV = load("res://assets/audio/bgm.wav")
	if bgm != null:
		bgm.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bgm.loop_begin = 0
		bgm.loop_end = int(bgm.get_length() * bgm.mix_rate)
		music.stream = bgm
		music.volume_db = -13.0
		music.play()


func play(n: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not enabled or not streams.has(n):
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = streams[n]
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = vol_db
	p.play()


func toggle() -> bool:
	enabled = not enabled
	if music != null:
		music.volume_db = -13.0 if enabled else -80.0
	return enabled