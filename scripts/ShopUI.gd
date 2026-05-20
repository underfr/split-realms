extends CanvasLayer

signal shop_closed

const ITEMS: Array = [
	{"id": "heal",        "name": "Soin",               "desc": "Restaure 40 HP",             "cost": 25, "icon": "❤"},
	{"id": "heal_full",   "name": "Soin complet",        "desc": "Restaure tout les HP",       "cost": 75, "icon": "💖"},
	{"id": "attack",      "name": "Lame affutee",        "desc": "+15 degats",                 "cost": 40, "icon": "⚔"},
	{"id": "attack2",     "name": "Epee tranchante",     "desc": "+25 degats",                 "cost": 65, "icon": "🗡"},
	{"id": "speed",       "name": "Bottes rapides",      "desc": "+50 vitesse",                "cost": 30, "icon": "👟"},
	{"id": "maxhp",       "name": "Vigueur",             "desc": "+30 HP max",                 "cost": 40, "icon": "🛡"},
	{"id": "maxhp2",      "name": "Corps d'acier",       "desc": "+50 HP max + 20 HP",         "cost": 65, "icon": "⚜"},
	{"id": "poison",      "name": "Lame empoisonnee",    "desc": "+25% chance poison",         "cost": 50, "icon": "☠"},
	{"id": "slow",        "name": "Givre",               "desc": "+20% chance ralentissement", "cost": 45, "icon": "❄"},
	{"id": "armor_boost", "name": "Cuirasse",            "desc": "+40 HP max + soin",          "cost": 55, "icon": "🔰"},
	{"id": "relic",       "name": "Relique mysterieuse", "desc": "Relique aleatoire",          "cost": 65, "icon": "✨"},
]

var _items_container: HBoxContainer
var _gold_label: Label

func _ready() -> void:
	_build_ui()
	hide()

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	# En-tete
	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var title: Label = Label.new()
	title.text = "💰  Boutique"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 29)
	top_row.add_child(title)

	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 21)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(_gold_label)

	vbox.add_child(HSeparator.new())

	_items_container = HBoxContainer.new()
	_items_container.add_theme_constant_override("separation", 12)
	_items_container.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_items_container)

	vbox.add_child(HSeparator.new())

	var leave_btn: Button = Button.new()
	leave_btn.text = "Partir  (sortie deverrouillee)"
	leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave_btn.custom_minimum_size = Vector2(0, 44)
	leave_btn.pressed.connect(_on_leave)
	vbox.add_child(leave_btn)

func open() -> void:
	_refresh_gold()
	_build_items()
	show()

func _refresh_gold() -> void:
	_gold_label.text = "Or : %d" % RunManager.player_gold

func _build_items() -> void:
	for child: Node in _items_container.get_children():
		child.queue_free()

	var available: Array = ITEMS.duplicate()
	if RunManager.get_random_relic().is_empty():
		available = available.filter(func(i: Dictionary): return i["id"] != "relic")

	for i: int in range(available.size() - 1, 0, -1):
		var j: int = RunManager.rng.randi_range(0, i)
		var tmp: Dictionary = available[i]; available[i] = available[j]; available[j] = tmp
	var shop_size: int = 4 if RunManager.has_relic("diplomat_relic") else 3
	available = available.slice(0, shop_size)

	for item: Dictionary in available:
		_items_container.add_child(_make_card(item))

func _make_card(item: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(160, 200)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var icon_lbl: Label = Label.new()
	icon_lbl.text = item["icon"]
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 42)
	vbox.add_child(icon_lbl)

	var name_lbl: Label = Label.new()
	name_lbl.text = item["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 20)
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = item["desc"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	var final_cost: int = _get_final_cost(item["cost"])
	var cost_lbl: Label = Label.new()
	cost_lbl.text = "%d or" % final_cost
	if final_cost < item["cost"]:
		var pct: int = int((1.0 - float(final_cost) / float(item["cost"])) * 100.0)
		cost_lbl.text += "  (-%d%%)" % pct
		cost_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_lbl.add_theme_font_size_override("font_size", 18)
	vbox.add_child(cost_lbl)

	var item_with_cost: Dictionary = item.duplicate()
	item_with_cost["cost"] = final_cost

	var btn: Button = Button.new()
	btn.text = "Acheter"
	btn.disabled = RunManager.player_gold < final_cost
	btn.set_meta("cost", final_cost)
	btn.pressed.connect(_on_buy.bind(item_with_cost, card))
	vbox.add_child(btn)

	return card

func _on_buy(item: Dictionary, card: PanelContainer) -> void:
	if RunManager.player_gold < item["cost"]:
		return
	RunManager.player_gold -= item["cost"]
	AudioManager.play_sfx("sfx_buy")
	RunManager.shop_purchases_this_run += 1
	match item["id"]:
		"heal":
			RunManager.player_hp = mini(RunManager.player_hp + 40, RunManager.player_max_hp)
		"heal_full":
			RunManager.player_hp = RunManager.player_max_hp
		"attack":
			RunManager.attack_bonus += 15
		"attack2":
			RunManager.attack_bonus += 25
		"speed":
			RunManager.speed_bonus += 50
		"maxhp":
			RunManager.player_max_hp += 30
			RunManager.player_hp = mini(RunManager.player_hp + 30, RunManager.player_max_hp)
		"maxhp2":
			RunManager.player_max_hp += 50
			RunManager.player_hp = mini(RunManager.player_hp + 20, RunManager.player_max_hp)
		"poison":
			RunManager.poison_chance += 25
		"slow":
			RunManager.slow_chance += 20
		"armor_boost":
			RunManager.player_max_hp += 40
			RunManager.player_hp = mini(RunManager.player_hp + 30, RunManager.player_max_hp)
		"relic":
			var relic: Dictionary = RunManager.get_random_relic()
			if not relic.is_empty():
				RunManager.add_relic(relic["id"])
				AudioManager.play_sfx("sfx_relic")
	card.queue_free()
	_refresh_gold()
	_refresh_buy_buttons()

func _get_final_cost(base_cost: int) -> int:
	var discount: float = SaveData.get_upgrade_level("shop_discount") * 0.10
	if RunManager.has_relic("merchant_guild"): discount += 0.25
	return maxi(1, int(base_cost * (1.0 - discount)))

func _refresh_buy_buttons() -> void:
	for card: Node in _items_container.get_children():
		for btn: Node in card.find_children("", "Button", true, false):
			if btn.has_meta("cost"):
				btn.disabled = RunManager.player_gold < int(btn.get_meta("cost"))

func _on_leave() -> void:
	AudioManager.play_sfx("sfx_button")
	shop_closed.emit()
	hide()
