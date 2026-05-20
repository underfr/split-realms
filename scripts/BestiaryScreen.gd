extends CanvasLayer

const AVATAR_BASE: String = "res://assets/sprites/UI Elements/UI Elements/Human Avatars/"

const ENEMIES: Array = [
	{
		"name": "Soldat",       "avatar": "Avatars_02.png", "unlock_at": 0,
		"hp": 40,  "attack": 8,  "speed": 80,
		"desc": "Ennemi de base. Fonce sur le joueur en melee.",
	},
	{
		"name": "Brigand",      "avatar": "Avatars_03.png", "unlock_at": 1,
		"hp": 30,  "attack": 10, "speed": 110,
		"desc": "Rapide et agile. Difficile a cibler.",
	},
	{
		"name": "Archer",       "avatar": "Avatars_18.png", "unlock_at": 2,
		"hp": 28,  "attack": 10, "speed": 70,
		"desc": "Tire des projectiles a distance. Recule si approche.",
	},
	{
		"name": "Moine",        "avatar": "Avatars_05.png", "unlock_at": 2,
		"hp": 50,  "attack": 7,  "speed": 75,
		"desc": "Se soigne periodiquement. Cibler en priorite.",
	},
	{
		"name": "Lancier",      "avatar": "Avatars_01.png", "unlock_at": 3,
		"hp": 45,  "attack": 12, "speed": 85,
		"desc": "Longue portee de melee. Frappe puissante.",
	},
	{
		"name": "Colosse",      "avatar": "Avatars_04.png", "unlock_at": 4,
		"hp": 100, "attack": 15, "speed": 50,
		"desc": "Lent mais tres resistant. Ignore les obstacles.",
	},
	{
		"name": "Archer Noir",  "avatar": "Avatars_23.png", "unlock_at": 5,
		"hp": 35,  "attack": 14, "speed": 75,
		"desc": "Projectiles empoisonnes. Eviter les lignes droites.",
	},
	{
		"name": "Guerrier d'Or","avatar": "Avatars_11.png", "unlock_at": 6,
		"hp": 65,  "attack": 13, "speed": 80,
		"desc": "Se met en garde entre les attaques. Bloque les degats.",
	},
	{
		"name": "Lancier d'Or", "avatar": "Avatars_12.png", "unlock_at": 8,
		"hp": 70,  "attack": 16, "speed": 85,
		"desc": "Version doree du lancier. Plus rapide et plus fort.",
	},
	{
		"name": "Elite",        "avatar": "Avatars_16.png", "unlock_at": 0,
		"hp": 150, "attack": 20, "speed": 90,
		"desc": "Ennemi elite avec 2 phases. Donne une recompense a la mort.",
	},
	{
		"name": "Boss Final",   "avatar": "Avatars_21.png", "unlock_at": 0,
		"hp": 300, "attack": 25, "speed": 85,
		"desc": "Boss de fin de run. Phase 2 a 50% HP : +50% vitesse, +30% degats.",
	},
]

var _panel: PanelContainer
var _scroll: ScrollContainer

func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.gui_input.connect(func(_e): pass)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	center.add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	_panel.add_child(margin)

	var outer: VBoxContainer = VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	outer.custom_minimum_size = Vector2(600, 0)
	margin.add_child(outer)

	var title_row: HBoxContainer = HBoxContainer.new()
	outer.add_child(title_row)

	var title: Label = Label.new()
	title.text = "📖 Bestiaire"
	title.add_theme_font_size_override("font_size", 34)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.pressed.connect(func(): queue_free())
	title_row.add_child(close_btn)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 420)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_scroll)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(grid)

	for e: Dictionary in ENEMIES:
		grid.add_child(_make_entry(e))

func _make_entry(e: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(270, 96)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	card.add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)

	var avatar_path: String = AVATAR_BASE + e.get("avatar", "")
	if e.has("avatar") and ResourceLoader.exists(avatar_path):
		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.texture = load(avatar_path)
		tex_rect.custom_minimum_size = Vector2(72, 72)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(tex_rect)
	else:
		var icon: Label = Label.new()
		icon.text = e.get("icon", "?")
		icon.add_theme_font_size_override("font_size", 47)
		icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hbox.add_child(icon)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	hbox.add_child(vbox)

	var name_lbl: Label = Label.new()
	name_lbl.text = e["name"]
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	vbox.add_child(name_lbl)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = "❤ %d  ⚔ %d  💨 %d" % [e["hp"], e["attack"], e["speed"]]
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	vbox.add_child(stats_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = e["desc"]
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	var kills_lbl: Label = Label.new()
	kills_lbl.text = "Apparait des la salle %d" % e["unlock_at"]
	kills_lbl.add_theme_font_size_override("font_size", 14)
	kills_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	vbox.add_child(kills_lbl)

	return card

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
