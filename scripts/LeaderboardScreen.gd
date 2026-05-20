extends CanvasLayer

func _ready() -> void:
	SaveData.check_leaderboard_reset()
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28 if side in ["left", "right"] else 22)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.custom_minimum_size = Vector2(460, 0)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Classement local"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title)

	var days: int = SaveData.get_days_until_leaderboard_reset()
	var reset_lbl: Label = Label.new()
	reset_lbl.text = "Remise a zero dans %d jour%s" % [days, "s" if days > 1 else ""]
	reset_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_lbl.add_theme_font_size_override("font_size", 16)
	reset_lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	vbox.add_child(reset_lbl)

	vbox.add_child(_sep())
	vbox.add_child(_make_row("#", "Joueur", "Classe", "Salles", true))
	vbox.add_child(_sep())

	if SaveData.leaderboard.is_empty():
		var empty: Label = Label.new()
		empty.text = "Aucune entree pour le moment."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
		vbox.add_child(empty)
	else:
		for i: int in SaveData.leaderboard.size():
			var entry: Dictionary = SaveData.leaderboard[i]
			vbox.add_child(_make_row(
				str(i + 1),
				entry.get("name", "?"),
				entry.get("icon", "?"),
				str(entry.get("rooms", 0)),
				false,
				i == 0
			))

	vbox.add_child(_sep())

	var close_btn: Button = Button.new()
	close_btn.text = "Fermer"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.custom_minimum_size = Vector2(0, 42)
	close_btn.pressed.connect(queue_free)
	vbox.add_child(close_btn)

func _make_row(rank: String, name_text: String, icon_text: String, rooms_text: String, is_header: bool = false, is_gold: bool = false) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var cols: Array[Dictionary] = [
		{"text": rank,       "min_w": 28,  "expand": false, "align": HORIZONTAL_ALIGNMENT_CENTER},
		{"text": name_text,  "min_w": 0,   "expand": true,  "align": HORIZONTAL_ALIGNMENT_LEFT},
		{"text": icon_text,  "min_w": 36,  "expand": false, "align": HORIZONTAL_ALIGNMENT_CENTER},
		{"text": rooms_text, "min_w": 60,  "expand": false, "align": HORIZONTAL_ALIGNMENT_RIGHT},
	]
	for col: Dictionary in cols:
		var lbl: Label = Label.new()
		lbl.text = col["text"]
		lbl.horizontal_alignment = col["align"]
		lbl.custom_minimum_size = Vector2(col["min_w"], 0)
		if col["expand"]:
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12 if is_header else 14)
		if is_gold:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		elif is_header:
			lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
		row.add_child(lbl)
	return row

func _sep() -> HSeparator:
	return HSeparator.new()
