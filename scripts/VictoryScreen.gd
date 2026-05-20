extends CanvasLayer

const OnlineLeaderboard = preload("res://scripts/OnlineLeaderboard.gd")

var _stats_vbox: VBoxContainer
var _coins_label: Label
var _center: Control
var _vbox: VBoxContainer
var _progression_btn: Button
var _endless_btn: Button
var _name_input: LineEdit
var _submit_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)

	var panel: PanelContainer = PanelContainer.new()
	_center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28 if side in ["left", "right"] else 22)
	panel.add_child(margin)

	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 10)
	_vbox.custom_minimum_size = Vector2(480, 0)
	margin.add_child(_vbox)

	var title: Label = Label.new()
	title.text = "VICTOIRE !"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 55)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_vbox.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Tu as survecu aux 10 salles !"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.6, 1.0, 0.65))
	_vbox.add_child(sub)

	_vbox.add_child(EndRunUIHelper.sep())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 200)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_vbox.add_child(scroll)

	_stats_vbox = VBoxContainer.new()
	_stats_vbox.add_theme_constant_override("separation", 5)
	_stats_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_stats_vbox)

	_vbox.add_child(EndRunUIHelper.sep())

	_coins_label = Label.new()
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 21)
	_coins_label.add_theme_color_override("font_color", Color(0.75, 0.55, 1.0))
	_vbox.add_child(_coins_label)

	_vbox.add_child(EndRunUIHelper.sep())
	var lb: Dictionary = EndRunUIHelper.build_leaderboard_widget()
	_name_input = lb["name_input"]
	_submit_btn = lb["submit_btn"]
	_submit_btn.pressed.connect(_on_leaderboard_submit)
	_vbox.add_child(lb["widget"])
	_vbox.add_child(EndRunUIHelper.sep())

	_endless_btn = EndRunUIHelper.btn("♾  Continuer (mode sans fin)")
	_endless_btn.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
	_endless_btn.pressed.connect(_on_continue_endless)
	_endless_btn.visible = false
	_vbox.add_child(_endless_btn)

	_progression_btn = EndRunUIHelper.btn("Progression")
	_progression_btn.pressed.connect(_on_progression)
	_vbox.add_child(_progression_btn)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	_vbox.add_child(btn_row)

	var restart_btn: Button = EndRunUIHelper.btn("Rejouer")
	restart_btn.pressed.connect(_on_restart)
	btn_row.add_child(restart_btn)

	var menu_btn: Button = EndRunUIHelper.btn("Menu principal")
	menu_btn.pressed.connect(_on_title)
	btn_row.add_child(menu_btn)

func _on_leaderboard_submit() -> void:
	var name_text: String = _name_input.text.strip_edges()
	if name_text.is_empty():
		name_text = "Joueur"
	var char_icon: String = EndRunUIHelper.get_char_icon()
	SaveData.add_leaderboard_entry(name_text, char_icon, RunManager.room_number)
	OnlineLeaderboard.submit(self, name_text, char_icon, RunManager.room_number)
	_submit_btn.text = "✅"
	_submit_btn.disabled = true
	_name_input.editable = false

func _fill_stats() -> void:
	for c: Node in _stats_vbox.get_children():
		c.queue_free()

	var hp_pct: float = float(RunManager.player_hp) / float(maxi(1, RunManager.player_max_hp))
	var hp_col: Color = Color(0.4, 1.0, 0.4) if hp_pct >= 0.5 else (Color(1.0, 0.85, 0.2) if hp_pct >= 0.25 else Color(1.0, 0.38, 0.38))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("❤", "HP restants", "%d / %d" % [RunManager.player_hp, RunManager.player_max_hp], hp_col))

	_stats_vbox.add_child(EndRunUIHelper.sep())

	_stats_vbox.add_child(EndRunUIHelper.stat_row("💀", "Ennemis tues", str(RunManager.enemies_killed)))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("💥", "Degats infliges", str(RunManager.damage_dealt)))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("💰", "Or collecte", str(RunManager.player_gold)))
	if RunManager.skills_used_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("✨", "Competences utilisees", str(RunManager.skills_used_this_run)))
	if RunManager.elite_kills_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("👑", "Elites vaincus", str(RunManager.elite_kills_this_run)))
	if RunManager.events_completed_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("❓", "Evenements completes", str(RunManager.events_completed_this_run)))
	if RunManager.endless_mode and RunManager.bosses_defeated > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("♾", "Boss vaincus (sans fin)", str(RunManager.bosses_defeated), Color(0.5, 1.0, 0.7)))

	EndRunUIHelper.fill_run_tail(_stats_vbox, true)

func show_victory() -> void:
	var coins: int = SaveData.record_run(true)
	AchievementManager.check_end_of_run(true)
	_fill_stats()
	var coins_text: String = "+ %d ames  (total : %d)" % [coins, SaveData.soul_coins]
	if RunManager.challenge_active and RunManager.is_challenge_success(true):
		var bonus: int = RunManager.get_challenge_reward()
		SaveData.soul_coins += bonus
		SaveData.save_data()
		coins_text += "\n🏆 Defi accompli : +%d ames bonus !" % bonus
	_coins_label.text = coins_text
	_endless_btn.visible = RunManager.endless_mode
	_center.modulate.a = 0.0
	show()
	create_tween().tween_property(_center, "modulate:a", 1.0, 0.4)

func _on_continue_endless() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	hide()
	RunManager.endless_mode = true
	RunManager.enemies_killed = 0
	RunManager.damage_dealt = 0
	RunManager.gold_earned_this_run = 0
	RunManager.skills_used_this_run = 0
	RunManager.events_completed_this_run = 0
	RunManager.elite_kills_this_run = 0
	RunManager.statuses_applied_this_run = []
	RunManager.poison_applied_this_run = 0
	RunManager.was_at_5hp_or_less = false
	RunManager.debuffs_received_this_run = 0
	RunManager.shop_purchases_this_run = 0
	RunManager.boss_low_hp_kill = false
	RunManager.boss_room_no_damage = false
	RunManager.begin_endless_next_cycle()

func _on_restart() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_title() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")

func _on_progression() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MetaScreen.tscn")
