extends CanvasLayer

signal character_selected(id: String)

var _selected_char_id: String = ""
var _skill_panel: VBoxContainer = null

func _ready() -> void:
	layer = 20
	_selected_char_id = RunManager.selected_character
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.08, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_theme_constant_override("separation", 18)
	add_child(root_vbox)

	var title: Label = Label.new()
	title.text = "Choisir un personnage"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	root_vbox.add_child(title)

	# Character cards row
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 14)
	root_vbox.add_child(hbox)
	for char_data: Dictionary in GameData.CHARACTERS:
		hbox.add_child(_make_char_card(char_data))

	# Skill selection panel (built dynamically)
	var skill_wrapper: PanelContainer = PanelContainer.new()
	skill_wrapper.custom_minimum_size = Vector2(700, 120)
	root_vbox.add_child(skill_wrapper)
	_skill_panel = VBoxContainer.new()
	_skill_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_panel.add_theme_constant_override("separation", 8)
	skill_wrapper.add_child(_skill_panel)
	_refresh_skill_panel()

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "✓ Confirmer"
	confirm_btn.custom_minimum_size = Vector2(180, 44)
	confirm_btn.add_theme_font_size_override("font_size", 21)
	confirm_btn.pressed.connect(_on_confirm)
	root_vbox.add_child(confirm_btn)

	var back_btn: Button = Button.new()
	back_btn.text = "Retour"
	back_btn.custom_minimum_size = Vector2(120, 36)
	back_btn.pressed.connect(func(): queue_free())
	root_vbox.add_child(back_btn)

func _make_char_card(char_data: Dictionary) -> PanelContainer:
	var cid: String = char_data["id"]
	var unlocked: bool = SaveData.is_character_unlocked(cid)
	var is_selected: bool = _selected_char_id == cid

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(170, 200)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.18, 0.32) if is_selected else Color(0.06, 0.07, 0.12)
	style.border_width_left = 2; style.border_width_right = 2
	style.border_width_top = 2; style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.6, 1.0) if is_selected else Color(0.2, 0.2, 0.3)
	card.add_theme_stylebox_override("panel", style)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var icon_lbl: Label = Label.new()
	icon_lbl.text = char_data["icon"] if unlocked else "🔒"
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 49)
	vbox.add_child(icon_lbl)

	var name_lbl: Label = Label.new()
	name_lbl.text = char_data["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 22)
	if not unlocked:
		name_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = char_data["desc"] if unlocked else char_data["unlock_condition"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_lbl.custom_minimum_size = Vector2(148, 0)
	vbox.add_child(desc_lbl)

	if unlocked:
		var stats_lbl: Label = Label.new()
		stats_lbl.text = "HP%d  SPD%d  ATK%d" % [char_data["base_hp"], char_data["base_speed"], char_data["base_attack"]]
		stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_lbl.add_theme_font_size_override("font_size", 13)
		stats_lbl.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
		vbox.add_child(stats_lbl)

	var select_btn: Button = Button.new()
	select_btn.custom_minimum_size = Vector2(130, 32)
	if is_selected:
		select_btn.text = "✓ Selectionne"
		select_btn.disabled = true
	elif not unlocked:
		select_btn.text = "Verrouille"
		select_btn.disabled = true
	else:
		select_btn.text = "Choisir"
		select_btn.pressed.connect(func():
			_selected_char_id = cid
			AudioManager.play_sfx("sfx_button")
			_rebuild_cards()
			_refresh_skill_panel()
		)
	vbox.add_child(select_btn)

	return card

func _rebuild_cards() -> void:
	# Re-build the whole UI to update card highlights
	for child: Node in get_children():
		child.queue_free()
	await get_tree().process_frame
	_build_ui()

func _refresh_skill_panel() -> void:
	if _skill_panel == null: return
	for child: Node in _skill_panel.get_children():
		child.queue_free()

	var char_data: Dictionary = {}
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == _selected_char_id:
			char_data = c
			break
	if char_data.is_empty() or not SaveData.is_character_unlocked(_selected_char_id):
		return

	var skills: Array = char_data.get("skills", [])
	if skills.is_empty(): return

	var label: Label = Label.new()
	label.text = "Choisir une competence active (Q)"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))
	_skill_panel.add_child(label)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	_skill_panel.add_child(hbox)

	for skill: Dictionary in skills:
		hbox.add_child(_make_skill_card(skill))

func _make_skill_card(skill: Dictionary) -> PanelContainer:
	var sid: String = skill["id"]
	var is_selected: bool = RunManager.selected_skill == sid

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(200, 80)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.2, 0.12) if is_selected else Color(0.06, 0.08, 0.10)
	style.border_width_left = 2; style.border_width_right = 2
	style.border_width_top = 2; style.border_width_bottom = 2
	style.border_color = Color(0.2, 0.9, 0.3) if is_selected else Color(0.2, 0.25, 0.3)
	card.add_theme_stylebox_override("panel", style)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)

	var top_lbl: Label = Label.new()
	top_lbl.text = "%s %s" % [skill["icon"], skill["name"]]
	top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_lbl.add_theme_font_size_override("font_size", 18)
	vbox.add_child(top_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = skill["desc"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_lbl.custom_minimum_size = Vector2(178, 0)
	vbox.add_child(desc_lbl)

	var cd_lbl: Label = Label.new()
	cd_lbl.text = "CD : %.0fs" % skill["cooldown"]
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.add_theme_font_size_override("font_size", 13)
	cd_lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	vbox.add_child(cd_lbl)

	if is_selected:
		var sel_lbl: Label = Label.new()
		sel_lbl.text = "✓ Selectionnee"
		sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sel_lbl.add_theme_font_size_override("font_size", 14)
		sel_lbl.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		vbox.add_child(sel_lbl)
	else:
		var btn: Button = Button.new()
		btn.text = "Choisir"
		btn.custom_minimum_size = Vector2(110, 28)
		btn.pressed.connect(func():
			RunManager.selected_skill = sid
			AudioManager.play_sfx("sfx_button")
			_refresh_skill_panel()
		)
		vbox.add_child(btn)

	return card

func _on_confirm() -> void:
	RunManager.selected_character = _selected_char_id
	# Set default skill if none selected for this character
	if RunManager.selected_skill.is_empty():
		for c: Dictionary in GameData.CHARACTERS:
			if c["id"] == _selected_char_id and not c["skills"].is_empty():
				RunManager.selected_skill = c["skills"][0]["id"]
				break
	character_selected.emit(_selected_char_id)
	AudioManager.play_sfx("sfx_button")
	queue_free()
