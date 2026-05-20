extends Node2D

const OPTIONS_SCENE        = preload("res://scenes/ui/OptionsMenu.tscn")
const CHAR_SELECT_SCENE    = preload("res://scenes/ui/CharacterSelect.tscn")
const ACHIEVEMENTS_SCENE   = preload("res://scenes/ui/AchievementsScreen.tscn")
const STATS_SCENE_SCRIPT   = preload("res://scripts/StatsScreen.gd")
const OnlineLeaderboard    = preload("res://scripts/OnlineLeaderboard.gd")

const DIFFICULTIES: Array = [
	{"label": "Facile",    "mult": 0.7,  "id": "Facile"},
	{"label": "Normal",    "mult": 1.0,  "id": "Normal"},
	{"label": "Difficile", "mult": 1.5,  "id": "Difficile"},
	{"label": "Cauchemar", "mult": 2.0,  "id": "Cauchemar"},
]

@onready var _main_panel: VBoxContainer  = %MainPanel
@onready var _play_panel: VBoxContainer  = %PlayPanel
@onready var _achievements_btn: Button   = %AchievementsBtn
@onready var _char_btn: Button           = %CharBtn
@onready var _starter_btn: Button        = %StarterBtn
@onready var _challenge_btn: Button      = %ChallengeBtn
@onready var _seed_input: LineEdit       = %SeedInput
@onready var _daily_btn: Button          = %DailyBtn
@onready var _endless_btn: CheckButton   = %EndlessBtn
@onready var _diff_buttons: Array = [%EasyBtn, %NormalBtn, %HardBtn, %NightmareBtn]

var _options_menu: CanvasLayer
var _challenge_idx: int = -1
var _starter_idx: int = 0
var _lb_entries_vbox: VBoxContainer
var _lb_status_lbl: Label

func _ready() -> void:
	_options_menu = OPTIONS_SCENE.instantiate()
	add_child(_options_menu)

	_achievements_btn.text = "Succes  (%d / %d)" % [
		SaveData.completed_achievements.size(), GameData.ACHIEVEMENTS.size()
	]
	_daily_btn.text = "☀  Run du jour  (seed %d)" % _daily_seed()
	_endless_btn.button_pressed = RunManager.endless_mode

	RunManager.difficulty_mult  = 1.0
	RunManager.difficulty_label = "Normal"
	_refresh_diff_buttons()
	_refresh_starter_btn()
	_refresh_challenge_btn()
	_refresh_char_btn()

	_build_leaderboard_panel()
	_fetch_leaderboard()

	_show_main()
	AudioManager.play_music("music_title")

# ── Visibilite ──────────────────────────────────────────────────────────────

func _show_main() -> void:
	_main_panel.visible = true
	_play_panel.visible = false

func _show_play() -> void:
	AudioManager.play_sfx("sfx_button")
	_main_panel.visible = false
	_play_panel.visible = true

# ── Refresh ─────────────────────────────────────────────────────────────────

func _refresh_char_btn() -> void:
	_char_btn.text = "Personnage : %s" % _char_display()

func _char_display() -> String:
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == RunManager.selected_character:
			return c["icon"] + " " + c["name"]
	return "Guerrier"

func _refresh_diff_buttons() -> void:
	for i: int in _diff_buttons.size():
		_diff_buttons[i].modulate = (
			Color(1.0, 0.85, 0.2) if DIFFICULTIES[i]["id"] == RunManager.difficulty_label
			else Color.WHITE
		)

func _refresh_starter_btn() -> void:
	var s: Dictionary = GameData.STARTERS[_starter_idx]
	_starter_btn.text = "Pack : %s %s" % [s["icon"], s["name"]]
	RunManager.selected_starter = s["id"]

func _refresh_challenge_btn() -> void:
	if _challenge_idx < 0:
		_challenge_btn.text = "Defi : Aucun"
		RunManager.challenge_active = false
		RunManager.challenge_type   = ""
	else:
		var c: Dictionary = GameData.CHALLENGES[_challenge_idx]
		_challenge_btn.text = "Defi : %s %s" % [c["icon"], c["name"]]
		RunManager.challenge_active = true
		RunManager.challenge_type   = c["id"]

# ── Callbacks ──────────────────────────────────────────────────────────────

func _on_difficulty(idx: int) -> void:
	var d: Dictionary = DIFFICULTIES[idx]
	RunManager.difficulty_mult  = d["mult"]
	RunManager.difficulty_label = d["id"]
	_refresh_diff_buttons()
	AudioManager.play_sfx("sfx_button")

func _on_seed_text_changed(new_text: String) -> void:
	var filtered: String = ""
	for c: String in new_text:
		if c.is_valid_int() or (c == "-" and filtered.is_empty()):
			filtered += c
	if filtered != new_text:
		_seed_input.text = filtered
		_seed_input.caret_column = filtered.length()

func _on_random() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	_seed_input.text = str(rng.seed)
	AudioManager.play_sfx("sfx_button")

func _on_starter_cycle() -> void:
	AudioManager.play_sfx("sfx_button")
	var tries: int = 0
	_starter_idx = (_starter_idx + 1) % GameData.STARTERS.size()
	while GameData.STARTERS[_starter_idx]["unlock"] > SaveData.total_wins and tries < GameData.STARTERS.size():
		_starter_idx = (_starter_idx + 1) % GameData.STARTERS.size()
		tries += 1
	_refresh_starter_btn()

func _on_challenge_cycle() -> void:
	AudioManager.play_sfx("sfx_button")
	_challenge_idx += 1
	if _challenge_idx >= GameData.CHALLENGES.size():
		_challenge_idx = -1
	_refresh_challenge_btn()

func _on_endless_toggled(v: bool) -> void:
	RunManager.endless_mode = v

func _on_play() -> void:
	var text: String = _seed_input.text.strip_edges()
	RunManager.pending_seed = int(text) if text != "" else 0
	AudioManager.play_sfx("sfx_button")
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_quit() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().quit()

func _on_meta() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().change_scene_to_file("res://scenes/MetaScreen.tscn")

func _on_credits() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().change_scene_to_file("res://scenes/CreditsScreen.tscn")

func _on_options() -> void:
	AudioManager.play_sfx("sfx_button")
	_options_menu.open()

func _on_char_select() -> void:
	AudioManager.play_sfx("sfx_button")
	var cs: CanvasLayer = CHAR_SELECT_SCENE.instantiate()
	add_child(cs)
	cs.character_selected.connect(func(_id: String): _refresh_char_btn())

func _daily_seed() -> int:
	var date: Dictionary = Time.get_date_dict_from_system()
	return date["year"] * 10000 + date["month"] * 100 + date["day"]

func _on_daily_run() -> void:
	AudioManager.play_sfx("sfx_button")
	RunManager.pending_seed = _daily_seed()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_stats() -> void:
	AudioManager.play_sfx("sfx_button")
	var ss: CanvasLayer = STATS_SCENE_SCRIPT.new()
	add_child(ss)

func _on_achievements() -> void:
	AudioManager.play_sfx("sfx_button")
	var as_: CanvasLayer = ACHIEVEMENTS_SCENE.instantiate()
	add_child(as_)

func _on_bestiary() -> void:
	AudioManager.play_sfx("sfx_button")
	var bs: CanvasLayer = load("res://scripts/BestiaryScreen.gd").new()
	add_child(bs)

func _on_compendium() -> void:
	AudioManager.play_sfx("sfx_button")
	var comp: CanvasLayer = load("res://scripts/RelicCompendium.gd").new()
	comp.layer = 22
	add_child(comp)

# ── Classement en ligne ────────────────────────────────────────────────────────

func _build_leaderboard_panel() -> void:
	var anchor: Control = Control.new()
	anchor.set_anchor(SIDE_LEFT,   1.0)
	anchor.set_anchor(SIDE_RIGHT,  1.0)
	anchor.set_anchor(SIDE_TOP,    1.0)
	anchor.set_anchor(SIDE_BOTTOM, 1.0)
	anchor.offset_left   = -310.0
	anchor.offset_right  = -12.0
	anchor.offset_top    = -380.0
	anchor.offset_bottom = -12.0
	$UI.add_child(anchor)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14 if side in ["left", "right"] else 12)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Classement mondial"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "..."
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.62))
	vbox.add_child(sub_lbl)
	OnlineLeaderboard.fetch_next_reset(self, func(ts: int) -> void:
		if not is_instance_valid(sub_lbl): return
		if ts == 0:
			sub_lbl.text = "Reset mensuel"
			return
		var diff: int = ts - int(Time.get_unix_time_from_system())
		var days: int = diff / 86400
		var hours: int = (diff % 86400) / 3600
		if days > 0:
			sub_lbl.text = "Reset dans %dj %dh" % [days, hours]
		elif diff > 0:
			sub_lbl.text = "Reset dans %dh" % [hours]
		else:
			sub_lbl.text = "Reset imminent"
	)

	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)

	var header: HBoxContainer = _lb_row("#", "Joueur", "Cl.", "Salles", true)
	vbox.add_child(header)
	vbox.add_child(HSeparator.new())

	_lb_entries_vbox = VBoxContainer.new()
	_lb_entries_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(_lb_entries_vbox)

	_lb_status_lbl = Label.new()
	_lb_status_lbl.text = "Chargement..."
	_lb_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_status_lbl.add_theme_font_size_override("font_size", 14)
	_lb_status_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.62))
	_lb_entries_vbox.add_child(_lb_status_lbl)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	var refresh_btn: Button = Button.new()
	refresh_btn.text = "↻ Actualiser"
	refresh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_btn.add_theme_font_size_override("font_size", 14)
	refresh_btn.pressed.connect(_fetch_leaderboard)
	vbox.add_child(refresh_btn)

func _fetch_leaderboard() -> void:
	if not is_instance_valid(_lb_entries_vbox): return
	for c: Node in _lb_entries_vbox.get_children():
		c.queue_free()
	_lb_status_lbl = Label.new()
	_lb_status_lbl.text = "Chargement..."
	_lb_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_status_lbl.add_theme_font_size_override("font_size", 14)
	_lb_status_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.62))
	_lb_entries_vbox.add_child(_lb_status_lbl)
	OnlineLeaderboard.fetch(self, _on_leaderboard_fetched)

func _on_leaderboard_fetched(entries: Array) -> void:
	for c: Node in _lb_entries_vbox.get_children():
		c.queue_free()
	if not OnlineLeaderboard.is_configured():
		var lbl: Label = Label.new()
		lbl.text = "Non configure\n(voir OnlineLeaderboard.gd)"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.6, 0.4, 0.4))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_lb_entries_vbox.add_child(lbl)
		return
	if entries.is_empty():
		var lbl: Label = Label.new()
		lbl.text = "Aucune entree"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.62))
		_lb_entries_vbox.add_child(lbl)
		return
	for i: int in entries.size():
		var e: Dictionary = entries[i]
		_lb_entries_vbox.add_child(_lb_row(
			str(i + 1), e.get("player_name", "?"),
			e.get("char_icon", "⚔"), str(e.get("rooms", 0)),
			false, i == 0
		))

func _lb_row(rank: String, name_text: String, icon_text: String, rooms_text: String, is_header: bool = false, is_gold: bool = false) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var cols: Array[Dictionary] = [
		{"text": rank,       "min_w": 18,  "expand": false, "align": HORIZONTAL_ALIGNMENT_CENTER},
		{"text": name_text,  "min_w": 0,   "expand": true,  "align": HORIZONTAL_ALIGNMENT_LEFT},
		{"text": icon_text,  "min_w": 22,  "expand": false, "align": HORIZONTAL_ALIGNMENT_CENTER},
		{"text": rooms_text, "min_w": 36,  "expand": false, "align": HORIZONTAL_ALIGNMENT_RIGHT},
	]
	for col: Dictionary in cols:
		var lbl: Label = Label.new()
		lbl.text = col["text"]
		lbl.horizontal_alignment = col["align"]
		lbl.custom_minimum_size = Vector2(col["min_w"], 0)
		if col["expand"]:
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13 if is_header else 16)
		if is_gold:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		elif is_header:
			lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.58))
		row.add_child(lbl)
	return row
