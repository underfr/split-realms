extends CanvasLayer

signal closed

func _ready() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical   = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560, 560)
	add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side, 16)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "🎁 Compendium des Reliques  (%d / %d)" % [
		RunManager.active_relics.size(), GameData.RELICS.size()
	]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	vbox.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for r: Dictionary in GameData.RELICS:
		var owned: bool = RunManager.has_relic(r["id"])
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(160, 72)
		if not owned:
			var style: StyleBoxFlat = StyleBoxFlat.new()
			style.bg_color = Color(0.1, 0.1, 0.1, 0.6)
			card.add_theme_stylebox_override("panel", style)
		grid.add_child(card)

		var cm: MarginContainer = MarginContainer.new()
		for side: String in ["left","right","top","bottom"]:
			cm.add_theme_constant_override("margin_"+side, 6)
		card.add_child(cm)

		var ch: HBoxContainer = HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		cm.add_child(ch)

		var icon_lbl: Label = Label.new()
		icon_lbl.text = r["icon"] if owned else "?"
		icon_lbl.add_theme_font_size_override("font_size", 34)
		icon_lbl.add_theme_color_override("font_color",
			Color(1.0, 0.85, 0.3) if owned else Color(0.35, 0.35, 0.35))
		ch.add_child(icon_lbl)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch.add_child(cv)

		var name_lbl: Label = Label.new()
		name_lbl.text = r["name"] if owned else "???"
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color",
			Color(1.0, 1.0, 1.0) if owned else Color(0.4, 0.4, 0.4))
		name_lbl.clip_text = true
		cv.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = r["desc"] if owned else "Pas encore decouverte"
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color",
			Color(0.75, 0.75, 0.75) if owned else Color(0.3, 0.3, 0.3))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		cv.add_child(desc_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Fermer"
	close_btn.custom_minimum_size = Vector2(120, 38)
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.pressed.connect(_on_close)
	vbox.add_child(close_btn)

	panel.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)

func _on_close() -> void:
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close()
