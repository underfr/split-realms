extends Node

# AudioManager — autoload
# Charge automatiquement les fichiers audio depuis assets/audio/.
# Nommez vos fichiers selon les cles definies dans _AUDIO_PATHS.
# Voir config.md section "Audio" pour toutes les instructions.

const _AUDIO_PATHS: Dictionary = {
	# Musiques (activer "Loop" dans les parametres d'import Godot)
	"music_title":    "res://assets/sounds/music_title.ogg",
	"music_combat":   "res://assets/sounds/music_combat.ogg",
	"music_boss":     "res://assets/sounds/music_boss.ogg",
	"music_victory":  "res://assets/sounds/music_victory.ogg",
	"music_gameover": "res://assets/sounds/music_gameover.ogg",
	# Effets sonores
	"sfx_player_attack":  "res://assets/sounds/sfx_player_attack.ogg",
	"sfx_player_hit":     "res://assets/sounds/sfx_player_hit.ogg",
	"sfx_enemy_hit":      "res://assets/sounds/sfx_enemy_hit.ogg",
	"sfx_enemy_die":      "res://assets/sounds/sfx_enemy_die.ogg",
	"sfx_coin":           "res://assets/sounds/sfx_coin.ogg",
	"sfx_buy":            "res://assets/sounds/sfx_buy.ogg",
	"sfx_relic":          "res://assets/sounds/sfx_relic.ogg",
	"sfx_button":         "res://assets/sounds/sfx_button.ogg",
	"sfx_room_complete":  "res://assets/sounds/sfx_room_complete.ogg",
	"sfx_boss_die":       "res://assets/sounds/sfx_boss_die.ogg",
	"sfx_boss_phase2":    "res://assets/sounds/sfx_boss_phase2.ogg",
	"sfx_levelup":        "res://assets/sounds/sfx_levelup.ogg",
}

var _streams: Dictionary = {}
var _music_player: AudioStreamPlayer
var _sfx_pool: Array = []
const _SFX_POOL_SIZE: int = 5
var _stop_tween: Tween = null

var music_volume: float = 0.8
var sfx_volume: float = 1.0

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)
	for i in _SFX_POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFXPlayer%d" % i
		add_child(p)
		_sfx_pool.append(p)
	_load_streams()
	# Charger les volumes apres que tous les autoloads soient prets
	call_deferred("_init_volumes")

func _init_volumes() -> void:
	if has_node("/root/SaveData"):
		music_volume = SaveData.music_volume
		sfx_volume   = SaveData.sfx_volume
	_apply_volumes()

func _load_streams() -> void:
	for key: String in _AUDIO_PATHS:
		var path: String = _AUDIO_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

# Joue une musique (ignoree silencieusement si le fichier est absent).
func play_music(key: String) -> void:
	if not _streams.has(key):
		return
	if _music_player.stream == _streams[key] and _music_player.playing:
		return
	_music_player.stream = _streams[key]
	_music_player.play()

func stop_music(fade_duration: float = 0.5) -> void:
	if not _music_player.playing:
		return
	if _stop_tween and _stop_tween.is_valid():
		_stop_tween.kill()
	_stop_tween = create_tween()
	_stop_tween.tween_property(_music_player, "volume_db", -80.0, fade_duration)
	await _stop_tween.finished
	_music_player.stop()
	_music_player.volume_db = _vol_to_db(music_volume)
	_stop_tween = null

# Joue un SFX (ignore silencieusement si le fichier est absent).
func play_sfx(key: String) -> void:
	if not _streams.has(key):
		return
	for p: AudioStreamPlayer in _sfx_pool:
		if not p.playing:
			p.stream = _streams[key]
			p.play()
			return
	_sfx_pool[0].stream = _streams[key]
	_sfx_pool[0].play()

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	SaveData.music_volume = music_volume
	SaveData.save_data()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	SaveData.sfx_volume = sfx_volume
	SaveData.save_data()

func _apply_volumes() -> void:
	if _music_player:
		_music_player.volume_db = _vol_to_db(music_volume)
	for p: AudioStreamPlayer in _sfx_pool:
		p.volume_db = _vol_to_db(sfx_volume)

func _vol_to_db(v: float) -> float:
	return linear_to_db(maxf(0.001, v))
