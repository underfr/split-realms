extends Node

const SAVE_PATH: String        = "user://save.dat"
const SAVE_PATH_LEGACY: String = "user://save.json"

const MAX_PRESTIGE: int             = 10
const PRESTIGE_HP_PER_LEVEL: int    = 10
const PRESTIGE_ATTACK_PER_LEVEL: int = 3
const PRESTIGE_SPEED_PER_LEVEL: int = 5
const PRESTIGE_GOLD_PER_LEVEL: int  = 5
const PRESTIGE_SOUL_PCT_PER_LEVEL: float = 0.04
const SAVE_KEY: PackedByteArray = [
	0x53, 0x70, 0x4C, 0x69, 0x54, 0x52, 0x65, 0x41,
	0x6C, 0x4D, 0x73, 0x4B, 0x33, 0x59, 0x21, 0x2A,
	0x7A, 0x51, 0x4E, 0x6D, 0x42, 0x56, 0x63, 0x4A,
	0x68, 0x44, 0x72, 0x78, 0x30, 0x39, 0x46, 0x57,
]

const UPGRADES: Array = [
	{"id":"hp",           "name":"Endurance",        "desc":"+20 HP max\nde depart",           "cost":15, "max_level":3, "icon":"🛡"},
	{"id":"attack",       "name":"Lame forgee",       "desc":"+8 degats\nde depart",            "cost":15, "max_level":3, "icon":"⚔"},
	{"id":"gold",         "name":"Poche profonde",    "desc":"+20 or\nau depart",               "cost":10, "max_level":3, "icon":"💰"},
	{"id":"speed",        "name":"Semelles legeres",  "desc":"+40 vitesse\nde depart",          "cost":16, "max_level":2, "icon":"💨"},
	{"id":"heal",         "name":"Bandage de guerre", "desc":"+25 HP max\n(soin depart)",       "cost":20, "max_level":1, "icon":"❤"},
	{"id":"crit",         "name":"Frappe critique",   "desc":"+10% chance\ncritique (×2 dmg)", "cost":18, "max_level":3, "icon":"💥"},
	{"id":"revive",       "name":"Ame resiliente",    "desc":"1 resurrection\npar run",         "cost":40, "max_level":1, "icon":"✝"},
	{"id":"soul_bonus",   "name":"Ame avide",         "desc":"+25% ames\ngagnees",              "cost":18, "max_level":3, "icon":"💫"},
	{"id":"armor",        "name":"Armure forgee",     "desc":"-2 degats\nrecus (permanent)",   "cost":22, "max_level":2, "icon":"🔰"},
	{"id":"relic_start",  "name":"Heritage",          "desc":"Relique aleatoire\nen debut de run","cost":35,"max_level":1,"icon":"🎁"},
	{"id":"poison_up",    "name":"Alchimiste",        "desc":"+25% chance\npoison au depart",  "cost":12, "max_level":2, "icon":"☠"},
	{"id":"multi_hit",    "name":"Maitre d'armes",    "desc":"10% chance\nde frapper 2×",      "cost":28, "max_level":1, "icon":"⚡"},
	{"id":"slow_start",   "name":"Venin glacial",     "desc":"+20% chance\nde ralentir",       "cost":12, "max_level":2, "icon":"🐌"},
	{"id":"skill_cd",     "name":"Fluidite",          "desc":"-15% cooldown\ncompetence",      "cost":18, "max_level":2, "icon":"⏱"},
	{"id":"boss_slayer_up","name":"Brise-titans",     "desc":"+15 degats\ncontre boss/elites", "cost":20, "max_level":2, "icon":"🐉"},
	{"id":"shop_discount","name":"Ami du marchand",   "desc":"-10% prix\nen boutique",         "cost":16, "max_level":2, "icon":"🏪"},
	{"id":"regen_passive","name":"Regeneration",      "desc":"+5 HP\nen debut de salle",       "cost":15, "max_level":3, "icon":"💚"},
	{"id":"dodge",        "name":"Esquive naturelle", "desc":"+10% chance\nd'esquiver",        "cost":35, "max_level":1, "icon":"🌀"},
	{"id":"crit_power",   "name":"Critique mortel",   "desc":"Critiques ×2.5\nau lieu de ×2", "cost":35, "max_level":1, "icon":"💢"},
	{"id":"deep_pockets", "name":"Profiteur",         "desc":"10% des degats\ninfliges → or",  "cost":22, "max_level":1, "icon":"🏦"},
]

var prestige_level: int = 0

var leaderboard: Array = []
var leaderboard_next_reset: int = 0
var player_name: String = "Joueur"

var soul_coins: int = 0
var total_runs: int = 0
var total_wins: int = 0
var total_enemies_killed: int = 0
var total_damage_dealt: int = 0
var total_boss_kills: int = 0
var total_elite_kills: int = 0
var total_relics_collected: int = 0
var total_skills_used: int = 0
var total_gold_earned: int = 0
var total_events_completed: int = 0
var consecutive_wins: int = 0
var wins_by_char: Dictionary = {"warrior":0,"archer":0,"mage":0,"tank":0}
var wins_by_difficulty: Dictionary = {"Facile":0,"Normal":0,"Difficile":0,"Cauchemar":0}

var upgrade_levels: Dictionary = {
	"hp":0,"attack":0,"gold":0,"speed":0,"heal":0,
	"crit":0,"revive":0,"soul_bonus":0,"armor":0,"relic_start":0,"poison_up":0,"multi_hit":0,
	"slow_start":0,"skill_cd":0,"boss_slayer_up":0,"shop_discount":0,"regen_passive":0,
	"dodge":0,"crit_power":0,"deep_pockets":0,
}
var completed_achievements: Array = []
var unlocked_characters: Dictionary = {"warrior":true,"archer":false,"mage":false,"tank":false}
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var screen_shake_enabled: bool = true
var tutorial_shown: bool = false
var window_mode_index: int = 0
var window_size_index: int = 0
var vsync_mode_index: int = 1

func _ready() -> void:
	load_data()

func get_upgrade_level(id: String) -> int:
	return upgrade_levels.get(id, 0)

func get_upgrade_cost(id: String) -> int:
	var upg: Dictionary = _find_upgrade(id)
	if upg.is_empty():
		return 0
	return upg["cost"] * (get_upgrade_level(id) + 1)

func can_buy(id: String) -> bool:
	var upg: Dictionary = _find_upgrade(id)
	if upg.is_empty():
		return false
	return soul_coins >= get_upgrade_cost(id) and get_upgrade_level(id) < upg["max_level"]

func buy_upgrade(id: String) -> bool:
	if not can_buy(id):
		return false
	soul_coins -= get_upgrade_cost(id)
	upgrade_levels[id] += 1
	save_data()
	return true

func record_run(won: bool) -> int:
	var coins: int = RunManager.room_number * 1 + int(RunManager.enemies_killed * 0.2)
	if won:
		coins += 8
	if RunManager.has_relic("soul_harvest"):
		coins += int(RunManager.enemies_killed * 0.15)
	if RunManager.has_relic("sage_wisdom"):
		coins += RunManager.room_number * 1
	var bonus_mult: float = (1.0 + get_upgrade_level("soul_bonus") * 0.25) \
		* (1.0 + prestige_level * PRESTIGE_SOUL_PCT_PER_LEVEL)
	coins = maxi(1, int(coins * bonus_mult))
	soul_coins += coins
	total_runs += 1
	if won:
		total_wins += 1
		consecutive_wins += 1
		var cid: String = RunManager.selected_character
		if cid in wins_by_char:
			wins_by_char[cid] += 1
		var dlabel: String = RunManager.difficulty_label
		if dlabel in wins_by_difficulty:
			wins_by_difficulty[dlabel] += 1
	else:
		consecutive_wins = 0
	total_enemies_killed += RunManager.enemies_killed
	total_damage_dealt   += RunManager.damage_dealt
	total_boss_kills     += RunManager.bosses_defeated
	total_relics_collected += RunManager.active_relics.size()
	total_skills_used    += RunManager.skills_used_this_run
	total_gold_earned    += RunManager.gold_earned_this_run
	total_events_completed += RunManager.events_completed_this_run
	total_elite_kills    += RunManager.elite_kills_this_run
	save_data()
	return coins

func unlock_achievement(id: String) -> int:
	if id in completed_achievements:
		return 0
	completed_achievements.append(id)
	var bonus: int = 0
	for a: Dictionary in GameData.ACHIEVEMENTS:
		if a["id"] == id:
			bonus = a["reward_souls"]
			if a["unlock"] != "":
				unlocked_characters[a["unlock"]] = true
			break
	if bonus > 0:
		soul_coins += bonus
	save_data()
	return bonus

func is_achievement_completed(id: String) -> bool:
	return id in completed_achievements

func is_character_unlocked(id: String) -> bool:
	return unlocked_characters.get(id, false)

func count_upgrades_owned() -> int:
	var count: int = 0
	for key: String in upgrade_levels:
		if upgrade_levels[key] > 0:
			count += 1
	return count

func is_prestige_available() -> bool:
	if prestige_level >= MAX_PRESTIGE:
		return false
	for upg: Dictionary in UPGRADES:
		if get_upgrade_level(upg["id"]) < upg["max_level"]:
			return false
	return true

func get_prestige_bonus_relics() -> int:
	return mini(prestige_level / 3, 3)

func get_prestige_title() -> String:
	if prestige_level <= 0:
		return ""
	if prestige_level >= MAX_PRESTIGE:
		return "✦ Transcendant ✦"
	return "★".repeat(prestige_level)

func do_prestige() -> void:
	if not is_prestige_available():
		return
	prestige_level += 1
	for key: String in upgrade_levels:
		upgrade_levels[key] = 0
	soul_coins = 0
	save_data()

func save_data() -> void:
	var data: Dictionary = {
		"prestige_level": prestige_level,
		"leaderboard": leaderboard,
		"leaderboard_next_reset": leaderboard_next_reset,
		"player_name": player_name,
		"soul_coins": soul_coins,
		"total_runs": total_runs,
		"total_wins": total_wins,
		"total_enemies_killed": total_enemies_killed,
		"total_damage_dealt": total_damage_dealt,
		"total_boss_kills": total_boss_kills,
		"total_elite_kills": total_elite_kills,
		"total_relics_collected": total_relics_collected,
		"total_skills_used": total_skills_used,
		"total_gold_earned": total_gold_earned,
		"total_events_completed": total_events_completed,
		"consecutive_wins": consecutive_wins,
		"wins_by_char": wins_by_char,
		"wins_by_difficulty": wins_by_difficulty,
		"upgrade_levels": upgrade_levels,
		"completed_achievements": completed_achievements,
		"unlocked_characters": unlocked_characters,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"screen_shake_enabled": screen_shake_enabled,
		"tutorial_shown": tutorial_shown,
		"window_mode_index": window_mode_index,
		"window_size_index": window_size_index,
		"vsync_mode_index": vsync_mode_index,
	}
	var file: FileAccess = FileAccess.open_encrypted(SAVE_PATH, FileAccess.WRITE, SAVE_KEY)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
	else:
		push_error("SaveData: echec ecriture chiffree")

func load_data() -> void:
	# Fichier chiffre (format actuel)
	if FileAccess.file_exists(SAVE_PATH):
		var file: FileAccess = FileAccess.open_encrypted(SAVE_PATH, FileAccess.READ, SAVE_KEY)
		if file:
			var raw: String = file.get_as_text()
			file.close()
			if _apply_save(raw):
				apply_display_settings()
				return
		else:
			push_error("SaveData: impossible de dechiffrer la sauvegarde")

	# Migration depuis l'ancien format JSON lisible
	if FileAccess.file_exists(SAVE_PATH_LEGACY):
		var old_file: FileAccess = FileAccess.open(SAVE_PATH_LEGACY, FileAccess.READ)
		if old_file:
			var raw: String = old_file.get_as_text()
			old_file.close()
			if _apply_save(raw):
				save_data()
				DirAccess.remove_absolute(
					ProjectSettings.globalize_path(SAVE_PATH_LEGACY))
				apply_display_settings()

func _apply_save(raw: String) -> bool:
	var result: Variant = JSON.parse_string(raw)
	if result == null:
		push_error("SaveData: fichier corrompu, progression reinitialisee")
		return false
	prestige_level         = result.get("prestige_level", 0)
	leaderboard            = result.get("leaderboard", [])
	leaderboard_next_reset = result.get("leaderboard_next_reset", 0)
	player_name            = result.get("player_name", "Joueur")
	soul_coins             = result.get("soul_coins", 0)
	total_runs             = result.get("total_runs", 0)
	total_wins             = result.get("total_wins", 0)
	total_enemies_killed   = result.get("total_enemies_killed", 0)
	total_damage_dealt     = result.get("total_damage_dealt", 0)
	total_boss_kills       = result.get("total_boss_kills", 0)
	total_elite_kills      = result.get("total_elite_kills", 0)
	total_relics_collected = result.get("total_relics_collected", 0)
	total_skills_used      = result.get("total_skills_used", 0)
	total_gold_earned      = result.get("total_gold_earned", 0)
	total_events_completed = result.get("total_events_completed", 0)
	consecutive_wins       = result.get("consecutive_wins", 0)
	completed_achievements = result.get("completed_achievements", [])
	var saved_chars: Dictionary = result.get("unlocked_characters", {})
	for key: String in unlocked_characters:
		unlocked_characters[key] = saved_chars.get(key, key == "warrior")
	var saved_levels: Dictionary = result.get("upgrade_levels", {})
	for key: String in upgrade_levels:
		upgrade_levels[key] = saved_levels.get(key, 0)
	var saved_wbc: Dictionary = result.get("wins_by_char", {})
	for key: String in wins_by_char:
		wins_by_char[key] = saved_wbc.get(key, 0)
	var saved_wbd: Dictionary = result.get("wins_by_difficulty", {})
	for key: String in wins_by_difficulty:
		wins_by_difficulty[key] = saved_wbd.get(key, 0)
	music_volume         = result.get("music_volume", 0.8)
	sfx_volume           = result.get("sfx_volume", 1.0)
	screen_shake_enabled = result.get("screen_shake_enabled", true)
	tutorial_shown       = result.get("tutorial_shown", false)
	window_mode_index    = result.get("window_mode_index", 0)
	window_size_index    = result.get("window_size_index", 0)
	vsync_mode_index     = result.get("vsync_mode_index", 1)
	return true

func apply_display_settings() -> void:
	const RESOLUTIONS: Array[Vector2i] = [
		Vector2i(1280, 720), Vector2i(1600, 900),
		Vector2i(1920, 1080), Vector2i(2560, 1440),
	]
	const VSYNC_MODES: Array[int] = [
		DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED,
		DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX,
	]
	var vmode: int = clamp(vsync_mode_index, 0, VSYNC_MODES.size() - 1)
	DisplayServer.window_set_vsync_mode(VSYNC_MODES[vmode])
	match window_mode_index:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var sz: int = clamp(window_size_index, 0, RESOLUTIONS.size() - 1)
			DisplayServer.window_set_size(RESOLUTIONS[sz])
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		3:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func check_leaderboard_reset() -> void:
	var now: int = int(Time.get_unix_time_from_system())
	if leaderboard_next_reset == 0:
		leaderboard_next_reset = now + 30 * 24 * 3600
		save_data()
	elif now >= leaderboard_next_reset:
		leaderboard.clear()
		leaderboard_next_reset = now + 30 * 24 * 3600
		save_data()

func add_leaderboard_entry(entry_name: String, char_icon: String, rooms: int) -> void:
	check_leaderboard_reset()
	player_name = entry_name if entry_name.strip_edges() != "" else "Joueur"
	leaderboard.append({
		"name":  player_name,
		"icon":  char_icon,
		"rooms": rooms,
		"ts":    int(Time.get_unix_time_from_system()),
	})
	leaderboard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["rooms"] > b["rooms"]
	)
	if leaderboard.size() > 10:
		leaderboard = leaderboard.slice(0, 10)
	save_data()

func get_days_until_leaderboard_reset() -> int:
	var diff: int = leaderboard_next_reset - int(Time.get_unix_time_from_system())
	return maxi(0, diff / 86400)

func _find_upgrade(id: String) -> Dictionary:
	for u: Dictionary in UPGRADES:
		if u["id"] == id:
			return u
	return {}
