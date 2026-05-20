extends Node2D

const ACHIEVEMENTS_SCENE = preload("res://scenes/ui/AchievementsScreen.tscn")

var _coins_label: Label
var _stats_label: Label
var _grid: GridContainer
var _prestige_label: Label
var _prestige_bonuses_label: Label
var _prestige_btn: Button
var _confirm_panel: PanelContainer

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var center: CenterContainer = $UI/Center

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28 if side in ["left", "right"] else 20)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.custom_minimum_size = Vector2(680, 0)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PROGRESSION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 47)
	title.add_theme_color_override("font_color", Color(0.75, 0.55, 1.0))
	vbox.add_child(title)

	_coins_label = Label.new()
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 26)
	_coins_label.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
	vbox.add_child(_coins_label)

	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 17)
	_stats_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.75))
	vbox.add_child(_stats_label)

	vbox.add_child(HSeparator.new())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	vbox.add_child(HSeparator.new())

	# ── Prestige ──
	_prestige_label = Label.new()
	_prestige_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prestige_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_prestige_label)

	_prestige_bonuses_label = Label.new()
	_prestige_bonuses_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prestige_bonuses_label.add_theme_font_size_override("font_size", 16)
	_prestige_bonuses_label.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0))
	_prestige_bonuses_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_prestige_bonuses_label)

	_prestige_btn = Button.new()
	_prestige_btn.text = "✦ TRANSCENDER ✦"
	_prestige_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prestige_btn.custom_minimum_size = Vector2(0, 48)
	_prestige_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_prestige_btn.pressed.connect(_on_prestige_clicked)
	vbox.add_child(_prestige_btn)

	vbox.add_child(HSeparator.new())

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var ach_btn: Button = Button.new()
	ach_btn.text = "Succes  (%d / %d)" % [SaveData.completed_achievements.size(), GameData.ACHIEVEMENTS.size()]
	ach_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_btn.custom_minimum_size = Vector2(0, 44)
	ach_btn.pressed.connect(_on_achievements)
	btn_row.add_child(ach_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Retour au menu"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 44)
	menu_btn.pressed.connect(_on_menu)
	btn_row.add_child(menu_btn)

	_refresh()

func _refresh() -> void:
	_coins_label.text = "Ames : %d" % SaveData.soul_coins
	_stats_label.text = "Runs : %d  |  Victoires : %d  |  Ennemis tues : %d" % [
		SaveData.total_runs, SaveData.total_wins, SaveData.total_enemies_killed
	]
	_build_upgrades()
	_refresh_prestige()

func _refresh_prestige() -> void:
	var p: int = SaveData.prestige_level
	if p <= 0:
		_prestige_label.text = "Prestige : —"
		_prestige_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	elif p >= SaveData.MAX_PRESTIGE:
		_prestige_label.text = "✦ Transcendant ✦  (niveau max)"
		_prestige_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	else:
		_prestige_label.text = "Prestige  %s  (niv. %d / %d)" % [
			SaveData.get_prestige_title(), p, SaveData.MAX_PRESTIGE
		]
		_prestige_label.add_theme_color_override("font_color", Color(0.75, 0.55, 1.0))

	if p > 0:
		var relics_txt: String = ""
		var bonus_relics: int = SaveData.get_prestige_bonus_relics()
		if bonus_relics > 0:
			relics_txt = "  •  %d relique%s bonus au depart" % [bonus_relics, "s" if bonus_relics > 1 else ""]
		_prestige_bonuses_label.text = \
			"+%d HP max  •  +%d degats  •  +%d vitesse  •  +%d or%s\n+%d%% revenu d'ames  •  %s" % [
				p * SaveData.PRESTIGE_HP_PER_LEVEL,
				p * SaveData.PRESTIGE_ATTACK_PER_LEVEL,
				p * SaveData.PRESTIGE_SPEED_PER_LEVEL,
				p * SaveData.PRESTIGE_GOLD_PER_LEVEL,
				relics_txt,
				p * int(SaveData.PRESTIGE_SOUL_PCT_PER_LEVEL * 100),
				_next_prestige_milestone_text(p),
			]
		_prestige_bonuses_label.visible = true
	else:
		_prestige_bonuses_label.visible = false

	var available: bool = SaveData.is_prestige_available()
	_prestige_btn.visible = available or p >= SaveData.MAX_PRESTIGE
	if p >= SaveData.MAX_PRESTIGE:
		_prestige_btn.text = "Prestige maximum atteint"
		_prestige_btn.disabled = true
	elif available:
		_prestige_btn.text = "✦  TRANSCENDER  (prestige %d → %d)  ✦" % [p, p + 1]
		_prestige_btn.disabled = false
	else:
		_prestige_btn.visible = false

func _next_prestige_milestone_text(p: int) -> String:
	if p < 3:
		return "Prochain palier P3 : relique bonus au depart"
	elif p < 6:
		return "Prochain palier P6 : 2 reliques bonus au depart"
	elif p < 10:
		return "Prochain palier P10 : 3 reliques + titre Transcendant"
	return "Tous les paliers debloques !"

func _build_upgrades() -> void:
	for child: Node in _grid.get_children():
		child.queue_free()
	for upgrade: Dictionary in SaveData.UPGRADES:
		_grid.add_child(_make_card(upgrade))

func _make_card(upgrade: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(148, 210)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var icon_lbl: Label = Label.new()
	icon_lbl.text = upgrade["icon"]
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 42)
	vbox.add_child(icon_lbl)

	var name_lbl: Label = Label.new()
	name_lbl.text = upgrade["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = upgrade["desc"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.75))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	var level: int = SaveData.get_upgrade_level(upgrade["id"])
	var level_lbl: Label = Label.new()
	level_lbl.text = "Niv. %d / %d" % [level, upgrade["max_level"]]
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_lbl.add_theme_font_size_override("font_size", 16)
	level_lbl.add_theme_color_override("font_color",
		Color(0.4, 1.0, 0.4) if level >= upgrade["max_level"] else Color(0.7, 0.7, 0.85))
	vbox.add_child(level_lbl)

	var btn: Button = Button.new()
	if level >= upgrade["max_level"]:
		btn.text = "Max"
		btn.disabled = true
	else:
		btn.text = "%d ames" % SaveData.get_upgrade_cost(upgrade["id"])
		btn.disabled = not SaveData.can_buy(upgrade["id"])
	btn.custom_minimum_size = Vector2(110, 32)
	btn.pressed.connect(_on_buy.bind(upgrade["id"]))
	vbox.add_child(btn)

	return card

func _on_buy(id: String) -> void:
	if SaveData.buy_upgrade(id):
		AudioManager.play_sfx("sfx_buy")
		_refresh()

func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")

func _on_achievements() -> void:
	AudioManager.play_sfx("sfx_button")
	var as_: CanvasLayer = ACHIEVEMENTS_SCENE.instantiate()
	add_child(as_)

func _on_prestige_clicked() -> void:
	AudioManager.play_sfx("sfx_button")
	_show_prestige_confirm()

func _show_prestige_confirm() -> void:
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return

	# CanvasLayer pour garantir l'affichage en screen-space par-dessus tout
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 50
	add_child(canvas)

	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(overlay)

	_confirm_panel = PanelContainer.new()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(center)
	center.add_child(_confirm_panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28 if side in ["left","right"] else 22)
	_confirm_panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(400, 0)
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "✦  TRANSCENDANCE  ✦"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 29)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title_lbl)

	var p_next: int = SaveData.prestige_level + 1
	var warn_lbl: Label = Label.new()
	warn_lbl.text = "Tu vas atteindre le Prestige %d.\n\nTous tes upgrades seront reinitialises a 0\net tes ames remises a zero.\n\nEn echange, chaque run sera ameliore :\n+%d HP max  •  +%d degats  •  +%d vitesse\n+%d or de depart  •  +%d%% revenu d'ames" % [
		p_next,
		p_next * SaveData.PRESTIGE_HP_PER_LEVEL,
		p_next * SaveData.PRESTIGE_ATTACK_PER_LEVEL,
		p_next * SaveData.PRESTIGE_SPEED_PER_LEVEL,
		p_next * SaveData.PRESTIGE_GOLD_PER_LEVEL,
		p_next * int(SaveData.PRESTIGE_SOUL_PCT_PER_LEVEL * 100),
	]
	warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_lbl.add_theme_font_size_override("font_size", 17)
	warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(warn_lbl)

	var bonus_relics: int = SaveData.get_prestige_bonus_relics() if p_next < 3 \
		else mini(p_next / 3, 3)
	if bonus_relics > 0:
		var relic_lbl: Label = Label.new()
		relic_lbl.text = "✨ %d relique%s aleatoire%s au debut de chaque run" % [
			bonus_relics,
			"s" if bonus_relics > 1 else "",
			"s" if bonus_relics > 1 else "",
		]
		relic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		relic_lbl.add_theme_font_size_override("font_size", 17)
		relic_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
		vbox.add_child(relic_lbl)

	vbox.add_child(HSeparator.new())

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Annuler"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 40)
	cancel_btn.pressed.connect(func() -> void:
		canvas.queue_free()
		_confirm_panel = null
	)
	btn_row.add_child(cancel_btn)

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "✦ Confirmer"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.custom_minimum_size = Vector2(0, 40)
	confirm_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	confirm_btn.pressed.connect(func() -> void:
		SaveData.do_prestige()
		AudioManager.play_sfx("sfx_levelup")
		canvas.queue_free()
		_confirm_panel = null
		_refresh()
	)
	btn_row.add_child(confirm_btn)
