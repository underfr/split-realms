extends CanvasLayer

const BAR_BASE_TEX = preload("res://assets/sprites/UI Elements/UI Elements/Bars/BigBar_Base.png")
const BAR_FILL_TEX = preload("res://assets/sprites/UI Elements/UI Elements/Bars/BigBar_Fill.png")

var hp_bar: TextureProgressBar
var hp_label: Label
var gold_label: Label
var room_label: Label
var bonus_label: Label
var debuffs_label: Label

var _relic_container: HBoxContainer
var _tooltip_panel: PanelContainer
var _tooltip_label: Label
var _buffs_label: Label
var _map_label: Label
var _skill_row: HBoxContainer
var _skill_bar: ProgressBar
var _player_ref: Node
var _last_relics: Array = []

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	# Conteneur plein ecran invisible — sert uniquement a l'ancrage
	var outer: Control = Control.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(outer)

	# Panneau HUD ancre en haut-a-gauche avec une taille explicite en pixels virtuels
	var panel: MarginContainer = MarginContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.0
	panel.anchor_right  = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_right  = 440.0
	panel.offset_bottom = 320.0
	panel.add_theme_constant_override("margin_left",   14)
	panel.add_theme_constant_override("margin_top",    14)
	panel.add_theme_constant_override("margin_right",  14)
	panel.add_theme_constant_override("margin_bottom", 14)
	outer.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	# ── Barre de vie ──
	var hp_row: HBoxContainer = HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	vbox.add_child(hp_row)

	var hp_icon: Label = Label.new()
	hp_icon.text = "HP"
	hp_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_icon.add_theme_font_size_override("font_size", 21)
	hp_row.add_child(hp_icon)

	var bar_wrapper: HBoxContainer = HBoxContainer.new()
	bar_wrapper.custom_minimum_size = Vector2(200, 28)
	bar_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_wrapper.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	bar_wrapper.add_theme_constant_override("separation", 0)
	hp_row.add_child(bar_wrapper)

	var left_cap: TextureRect = TextureRect.new()
	left_cap.custom_minimum_size = Vector2(12, 28)
	left_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_cap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bar_wrapper.add_child(left_cap)

	var center_area: Control = Control.new()
	center_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_area.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	bar_wrapper.add_child(center_area)

	hp_bar = TextureProgressBar.new()
	hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bar.nine_patch_stretch = true
	center_area.add_child(hp_bar)

	var right_cap: TextureRect = TextureRect.new()
	right_cap.custom_minimum_size = Vector2(12, 28)
	right_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_cap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bar_wrapper.add_child(right_cap)

	hp_label = Label.new()
	hp_label.text = "100 / 100"
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 18)
	hp_row.add_child(hp_label)

	# ── Or ──
	var gold_row: HBoxContainer = HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 6)
	vbox.add_child(gold_row)

	var gold_icon: Label = Label.new()
	gold_icon.text = "Or"
	gold_icon.add_theme_font_size_override("font_size", 18)
	gold_icon.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	gold_row.add_child(gold_icon)

	gold_label = Label.new()
	gold_label.text = "0"
	gold_label.add_theme_font_size_override("font_size", 18)
	gold_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	gold_row.add_child(gold_label)

	# ── Salle ──
	room_label = Label.new()
	room_label.add_theme_font_size_override("font_size", 17)
	room_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	vbox.add_child(room_label)

	# ── Bonus & Debuffs ──
	bonus_label = Label.new()
	bonus_label.add_theme_font_size_override("font_size", 16)
	bonus_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	vbox.add_child(bonus_label)

	debuffs_label = Label.new()
	debuffs_label.add_theme_font_size_override("font_size", 16)
	debuffs_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	vbox.add_child(debuffs_label)

	# ── Buffs ──
	_buffs_label = Label.new()
	_buffs_label.add_theme_font_size_override("font_size", 16)
	_buffs_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	vbox.add_child(_buffs_label)

	# ── Reliques ──
	_relic_container = HBoxContainer.new()
	_relic_container.add_theme_constant_override("separation", 4)
	vbox.add_child(_relic_container)

	# ── Competence ──
	_skill_row = HBoxContainer.new()
	_skill_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_skill_row)

	var skill_lbl: Label = Label.new()
	skill_lbl.text = "Q"
	skill_lbl.add_theme_font_size_override("font_size", 16)
	skill_lbl.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	_skill_row.add_child(skill_lbl)

	_skill_bar = ProgressBar.new()
	_skill_bar.custom_minimum_size = Vector2(80, 14)
	_skill_bar.max_value = 1.0
	_skill_bar.value = 1.0
	_skill_bar.show_percentage = false
	_skill_row.add_child(_skill_bar)

	# ── Prestige ──
	if SaveData.prestige_level > 0:
		var prestige_lbl: Label = Label.new()
		prestige_lbl.text = SaveData.get_prestige_title()
		prestige_lbl.add_theme_font_size_override("font_size", 16)
		prestige_lbl.add_theme_color_override("font_color",
			Color(1.0, 0.85, 0.2) if SaveData.prestige_level >= SaveData.MAX_PRESTIGE \
			else Color(0.75, 0.55, 1.0))
		vbox.add_child(prestige_lbl)

	# ── Mini-carte ──
	_map_label = Label.new()
	_map_label.add_theme_font_size_override("font_size", 17)
	_map_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	vbox.add_child(_map_label)

	# ── Tooltip ──
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.z_index = 100
	_tooltip_panel.visible = false
	var tt_margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		tt_margin.add_theme_constant_override("margin_" + side, 6)
	_tooltip_panel.add_child(tt_margin)
	_tooltip_label = Label.new()
	_tooltip_label.add_theme_font_size_override("font_size", 16)
	_tooltip_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tooltip_label.custom_minimum_size = Vector2(180, 0)
	tt_margin.add_child(_tooltip_label)
	outer.add_child(_tooltip_panel)

	_build_hp_bar_textures(left_cap, center_area, right_cap)

func _build_hp_bar_textures(left_cap: TextureRect, center_area: Control, right_cap: TextureRect) -> void:
	var fill_atlas := AtlasTexture.new()
	fill_atlas.atlas  = BAR_FILL_TEX
	fill_atlas.region = Rect2(0, 16, 64, 32)
	hp_bar.texture_progress = fill_atlas

	var left_tex := AtlasTexture.new()
	left_tex.atlas  = BAR_BASE_TEX
	left_tex.region = Rect2(40, 0, 24, 64)
	left_cap.texture = left_tex

	var center_tex := AtlasTexture.new()
	center_tex.atlas  = BAR_BASE_TEX
	center_tex.region = Rect2(128, 0, 64, 64)
	var center_bg := TextureRect.new()
	center_bg.texture      = center_tex
	center_bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	center_bg.stretch_mode = TextureRect.STRETCH_TILE
	center_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_area.add_child(center_bg)
	center_area.move_child(center_bg, 0)

	var right_tex := AtlasTexture.new()
	right_tex.atlas  = BAR_BASE_TEX
	right_tex.region = Rect2(256, 0, 24, 64)
	right_cap.texture = right_tex

func _process(delta: float) -> void:
	hp_bar.max_value = RunManager.player_max_hp
	hp_bar.value = lerp(hp_bar.value, float(RunManager.player_hp), delta * 9.0)
	hp_label.text = "%d / %d" % [RunManager.player_hp, RunManager.player_max_hp]
	gold_label.text = str(RunManager.player_gold)

	var type_name: String = GameData.ROOM_ICONS[RunManager.current_room_type] + " " + GameData.ROOM_NAMES[RunManager.current_room_type]
	var diff: String = "" if RunManager.difficulty_label == "Normal" else "  [%s]" % RunManager.difficulty_label
	room_label.text = "Salle %d  —  %s%s" % [RunManager.room_number + 1, type_name, diff]

	var bonuses: Array = []
	if RunManager.attack_bonus > 0:
		bonuses.append("⚔ +%d" % RunManager.attack_bonus)
	if RunManager.speed_bonus > 0:
		bonuses.append("💨 +%d" % RunManager.speed_bonus)
	bonus_label.text = "  ".join(bonuses)
	bonus_label.visible = not bonuses.is_empty()

	var debuffs: Array = []
	for d: Dictionary in RunManager.active_debuffs:
		debuffs.append("⚠ %s (%d)" % [d["label"], d["rooms_left"]])
	debuffs_label.text = "\n".join(debuffs)
	debuffs_label.visible = not RunManager.active_debuffs.is_empty()

	var buffs: Array = []
	for b: Dictionary in RunManager.active_buffs:
		buffs.append("✨ %s (%d)" % [b["label"], b["rooms_left"]])
	_buffs_label.text = "\n".join(buffs)
	_buffs_label.visible = not RunManager.active_buffs.is_empty()

	_relic_container.visible = not RunManager.active_relics.is_empty()
	if RunManager.active_relics != _last_relics:
		_last_relics = RunManager.active_relics.duplicate()
		for child: Node in _relic_container.get_children():
			child.queue_free()
		for rid: String in RunManager.active_relics:
			for r: Dictionary in GameData.RELICS:
				if r["id"] == rid:
					var lbl: Label = Label.new()
					lbl.text = r["icon"]
					lbl.add_theme_font_size_override("font_size", 21)
					lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
					lbl.mouse_filter = Control.MOUSE_FILTER_STOP
					var rname: String = r["name"]
					var rdesc: String = r["desc"]
					lbl.mouse_entered.connect(func():
						_tooltip_label.text = "%s\n%s" % [rname, rdesc]
						_tooltip_panel.visible = true
						_tooltip_panel.global_position = lbl.global_position + Vector2(20, 20)
					)
					lbl.mouse_exited.connect(func(): _tooltip_panel.visible = false)
					_relic_container.add_child(lbl)
					break

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player")
	if _player_ref != null:
		var st: float = _player_ref.get("skill_timer") if _player_ref.get("skill_timer") != null else 0.0
		var sc: float = _player_ref.get("displayed_skill_cooldown") if _player_ref.get("displayed_skill_cooldown") != null else 1.0
		if sc <= 0.0:
			sc = _player_ref.get("SKILL_COOLDOWN") if _player_ref.get("SKILL_COOLDOWN") != null else 1.0
		if sc > 0.0:
			_skill_bar.value = 1.0 - clampf(st / sc, 0.0, 1.0)
	_skill_row.visible = _player_ref != null

	var map_icons: Array = []
	for t: GameData.RoomType in RunManager.room_history:
		map_icons.append(GameData.ROOM_ICONS[t])
	map_icons.append("▶")
	var prefix: String = ""
	if map_icons.size() > 11:
		prefix = "… "
		map_icons = map_icons.slice(map_icons.size() - 11)
	_map_label.text = prefix + " ".join(map_icons)
