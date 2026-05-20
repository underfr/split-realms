extends CanvasLayer

signal dismissed

func _ready() -> void:
	layer = 35
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	vbox.custom_minimum_size = Vector2(420, 0)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Comment jouer"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title)

	var controls: Array = [
		["🕹 Deplacement", "ZQSD  ou  Fleches directionnelles"],
		["⚔ Attaque",      "Espace  ou  Entree"],
		["⏸ Pause",        "Echap"],
	]
	for row: Array in controls:
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 16)
		vbox.add_child(hbox)
		var lbl_key: Label = Label.new()
		lbl_key.text = row[0]
		lbl_key.custom_minimum_size = Vector2(140, 0)
		lbl_key.add_theme_font_size_override("font_size", 20)
		hbox.add_child(lbl_key)
		var lbl_val: Label = Label.new()
		lbl_val.text = row[1]
		lbl_val.add_theme_font_size_override("font_size", 20)
		lbl_val.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
		hbox.add_child(lbl_val)

	var tips: Label = Label.new()
	tips.text = "Completez 10 salles pour affronter le Boss Final.\nLes reliques obtenues changent radicalement votre style de jeu !"
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD
	tips.add_theme_font_size_override("font_size", 18)
	tips.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	tips.custom_minimum_size = Vector2(380, 0)
	vbox.add_child(tips)

	var ok_btn: Button = Button.new()
	ok_btn.text = "C'est parti !"
	ok_btn.custom_minimum_size = Vector2(200, 48)
	ok_btn.pressed.connect(_on_ok)
	vbox.add_child(ok_btn)

func _on_ok() -> void:
	SaveData.tutorial_shown = true
	SaveData.save_data()
	AudioManager.play_sfx("sfx_button")
	dismissed.emit()
	queue_free()
