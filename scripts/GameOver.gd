extends CanvasLayer

const OnlineLeaderboard = preload("res://scripts/OnlineLeaderboard.gd")

var _stats_vbox: VBoxContainer
var _coins_label: Label
var _center: Control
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

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.custom_minimum_size = Vector2(480, 0)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 55)
	title.add_theme_color_override("font_color", Color(0.95, 0.18, 0.18))
	vbox.add_child(title)

	vbox.add_child(EndRunUIHelper.sep())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 200)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_stats_vbox = VBoxContainer.new()
	_stats_vbox.add_theme_constant_override("separation", 5)
	_stats_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_stats_vbox)

	vbox.add_child(EndRunUIHelper.sep())

	_coins_label = Label.new()
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 21)
	_coins_label.add_theme_color_override("font_color", Color(0.75, 0.55, 1.0))
	vbox.add_child(_coins_label)

	vbox.add_child(EndRunUIHelper.sep())
	var lb: Dictionary = EndRunUIHelper.build_leaderboard_widget()
	_name_input = lb["name_input"]
	_submit_btn = lb["submit_btn"]
	_submit_btn.pressed.connect(_on_leaderboard_submit)
	vbox.add_child(lb["widget"])
	vbox.add_child(EndRunUIHelper.sep())

	var prog_btn: Button = EndRunUIHelper.btn("Progression")
	prog_btn.pressed.connect(_on_progression)
	vbox.add_child(prog_btn)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var restart_btn: Button = EndRunUIHelper.btn("Rejouer")
	restart_btn.pressed.connect(_on_restart)
	btn_row.add_child(restart_btn)

	var menu_btn: Button = EndRunUIHelper.btn("Menu principal")
	menu_btn.pressed.connect(_on_menu)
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

	var subtitle: Label = Label.new()
	subtitle.text = "Tombe en salle %d / 10" % RunManager.room_number
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.6, 0.72))
	_stats_vbox.add_child(subtitle)

	_stats_vbox.add_child(EndRunUIHelper.sep())

	_stats_vbox.add_child(EndRunUIHelper.stat_row("💀", "Ennemis tues", str(RunManager.enemies_killed)))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("💥", "Degats infliges", str(RunManager.damage_dealt)))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("💰", "Or collecte", str(RunManager.player_gold)))
	_stats_vbox.add_child(EndRunUIHelper.stat_row("❤", "HP max atteint", str(RunManager.player_max_hp), Color(0.9, 0.4, 0.4)))
	if RunManager.skills_used_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("✨", "Competences utilisees", str(RunManager.skills_used_this_run)))
	if RunManager.elite_kills_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("👑", "Elites vaincus", str(RunManager.elite_kills_this_run)))
	if RunManager.events_completed_this_run > 0:
		_stats_vbox.add_child(EndRunUIHelper.stat_row("❓", "Evenements completes", str(RunManager.events_completed_this_run)))

	EndRunUIHelper.fill_run_tail(_stats_vbox, false)

func show_game_over() -> void:
	var coins: int = SaveData.record_run(false)
	AchievementManager.check_end_of_run(false)
	_fill_stats()
	var coins_text: String = "+ %d ames  (total : %d)" % [coins, SaveData.soul_coins]
	if RunManager.challenge_active:
		coins_text += "\n%s" % ("❌ Defi echoue" if RunManager.challenge_failed else "❌ Run perdu")
	_coins_label.text = coins_text
	_center.modulate.a = 0.0
	show()
	create_tween().tween_property(_center, "modulate:a", 1.0, 0.4)

func _on_restart() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_progression() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MetaScreen.tscn")

func _on_menu() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
