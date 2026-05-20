extends CanvasLayer

func _ready() -> void:
	layer = 20
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.07, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var outer: CenterContainer = CenterContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(outer)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	outer.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Succes  (%d / %d)" % [SaveData.completed_achievements.size(), GameData.ACHIEVEMENTS.size()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for ach: Dictionary in GameData.ACHIEVEMENTS:
		grid.add_child(_make_card(ach))

	var back_btn: Button = Button.new()
	back_btn.text = "Retour"
	back_btn.custom_minimum_size = Vector2(160, 44)
	back_btn.pressed.connect(func(): queue_free())
	vbox.add_child(back_btn)

func _make_card(ach: Dictionary) -> PanelContainer:
	var done: bool = SaveData.is_achievement_completed(ach["id"])

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(210, 96)

	if done:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.2, 0.12)
		card.add_theme_stylebox_override("panel", style)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card.add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)

	var icon_lbl: Label = Label.new()
	icon_lbl.text = ach["icon"] if done else "❔"
	icon_lbl.add_theme_font_size_override("font_size", 36)
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(icon_lbl)

	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	hbox.add_child(inner)

	var name_lbl: Label = Label.new()
	name_lbl.text = ach["name"]
	name_lbl.add_theme_font_size_override("font_size", 18)
	if done:
		name_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	else:
		name_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	inner.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = ach["desc"]
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_lbl.custom_minimum_size = Vector2(140, 0)
	inner.add_child(desc_lbl)

	var extras: Array = []
	if ach["reward_souls"] > 0:
		extras.append("+%d ames" % ach["reward_souls"])
	if ach["unlock"] != "":
		extras.append("Debloque : %s" % ach["unlock"])
	if not extras.is_empty():
		var extra_lbl: Label = Label.new()
		extra_lbl.text = "  ".join(extras)
		extra_lbl.add_theme_font_size_override("font_size", 14)
		extra_lbl.add_theme_color_override("font_color", Color(0.6, 0.88, 1.0))
		inner.add_child(extra_lbl)

	return card
