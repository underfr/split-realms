extends CanvasLayer

signal closed

func _ready() -> void:
	layer = 20
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical   = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(480, 520)
	add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side, 20)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "📊 Statistiques globales"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	vbox.add_child(title)

	vbox.add_child(_separator())

	var stats: Array = [
		["🎮 Runs totaux",           str(SaveData.total_runs)],
		["🏆 Victoires",             str(SaveData.total_wins)],
		["📈 Taux de victoire",       "%d%%" % (int(float(SaveData.total_wins) / maxi(1, SaveData.total_runs) * 100))],
		["🔥 Serie en cours",        str(SaveData.consecutive_wins) + " victoires"],
		["⚔ Ennemis tues",          str(SaveData.total_enemies_killed)],
		["💥 Degats infliges",       str(SaveData.total_damage_dealt)],
		["💀 Boss vaincus",          str(SaveData.total_boss_kills)],
		["👑 Elites vaincus",        str(SaveData.total_elite_kills)],
		["🎁 Reliques collectees",   str(SaveData.total_relics_collected)],
		["💰 Or gagne au total",     str(SaveData.total_gold_earned)],
		["❓ Evenements completes",  str(SaveData.total_events_completed)],
		["✨ Competences utilisees",  str(SaveData.total_skills_used)],
		["💫 Ames totales gagnees",  str(SaveData.soul_coins)],
		["🏅 Succes debloques",      "%d / %d" % [SaveData.completed_achievements.size(), GameData.ACHIEVEMENTS.size()]],
	]

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	for row: Array in stats:
		var key_lbl: Label = Label.new()
		key_lbl.text = row[0]
		key_lbl.add_theme_font_size_override("font_size", 18)
		key_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
		grid.add_child(key_lbl)
		var val_lbl: Label = Label.new()
		val_lbl.text = row[1]
		val_lbl.add_theme_font_size_override("font_size", 18)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(val_lbl)

	vbox.add_child(_separator())

	# Victoires par personnage
	var char_title: Label = Label.new()
	char_title.text = "Victoires par personnage"
	char_title.add_theme_font_size_override("font_size", 18)
	char_title.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	vbox.add_child(char_title)

	var char_row: HBoxContainer = HBoxContainer.new()
	char_row.alignment = BoxContainer.ALIGNMENT_CENTER
	char_row.add_theme_constant_override("separation", 20)
	vbox.add_child(char_row)
	for entry: Array in [["⚔ Guerrier","warrior"],["🏹 Archer","archer"],["🔮 Mage","mage"],["🛡 Paladin","tank"]]:
		var c_vbox: VBoxContainer = VBoxContainer.new()
		c_vbox.add_theme_constant_override("separation", 2)
		var c_icon: Label = Label.new()
		c_icon.text = entry[0]
		c_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_icon.add_theme_font_size_override("font_size", 17)
		c_vbox.add_child(c_icon)
		var c_val: Label = Label.new()
		c_val.text = str(SaveData.wins_by_char.get(entry[1], 0))
		c_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_val.add_theme_font_size_override("font_size", 23)
		c_val.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		c_vbox.add_child(c_val)
		char_row.add_child(c_vbox)

	var close_btn: Button = Button.new()
	close_btn.text = "Fermer"
	close_btn.custom_minimum_size = Vector2(120, 40)
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.pressed.connect(_on_close)
	vbox.add_child(close_btn)

	# Entrance anim
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.9, 0.9)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)
	tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.2).set_trans(Tween.TRANS_BACK)

func _separator() -> HSeparator:
	return HSeparator.new()

func _on_close() -> void:
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close()
