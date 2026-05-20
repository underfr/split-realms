extends CanvasLayer

signal reward_taken

const REWARDS: Array = [
	{"name": "Lame de guerre",   "desc": "+25 degats d'attaque",      "icon": "⚔", "effect": "attack_25"},
	{"name": "Armure lourde",    "desc": "+50 HP max",                 "icon": "🛡", "effect": "maxhp_50"},
	{"name": "Sandales du vent", "desc": "+80 vitesse",                "icon": "💨", "effect": "speed_80"},
	{"name": "Elixir de vie",    "desc": "Soigne jusqu'a HP max",      "icon": "❤", "effect": "full_heal"},
	{"name": "Bourse du chef",   "desc": "+60 or",                     "icon": "💰", "effect": "gold_60"},
	{"name": "Rage du guerrier", "desc": "+15 degats et +30 vitesse",  "icon": "🔥", "effect": "rage"},
]

var _cards_container: HBoxContainer
var _title_label: Label

func _ready() -> void:
	_build_ui()
	hide()

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "👑  Victoire Elite  👑"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 31)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(_title_label)

	var sub: Label = Label.new()
	sub.text = "Choisissez votre recompense"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	vbox.add_child(sub)

	vbox.add_child(HSeparator.new())

	_cards_container = HBoxContainer.new()
	_cards_container.add_theme_constant_override("separation", 16)
	_cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_cards_container)

func open() -> void:
	_title_label.text = "👑  Victoire Elite  👑"
	_build_rewards()
	show()
	AudioManager.play_sfx("sfx_levelup")

func open_treasure() -> void:
	_title_label.text = "💎  Salle Tresor  💎"
	_build_treasure_rewards()
	show()
	AudioManager.play_sfx("sfx_relic")

func _build_treasure_rewards() -> void:
	for child: Node in _cards_container.get_children():
		child.queue_free()
	var offered: Array = []
	for _i: int in 3:
		var relic: Dictionary = _get_unique_relic(offered)
		if relic.is_empty():
			break
		offered.append(relic["id"])
		_cards_container.add_child(_make_relic_card(relic))

func _get_unique_relic(excluded_ids: Array) -> Dictionary:
	var available: Array = []
	for r: Dictionary in GameData.RELICS:
		if not RunManager.has_relic(r["id"]) and not (r["id"] in excluded_ids):
			available.append(r)
	if available.is_empty(): return {}
	return available[RunManager.rng.randi() % available.size()]

func _build_rewards() -> void:
	for child: Node in _cards_container.get_children():
		child.queue_free()
	var pool: Array = REWARDS.duplicate()
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = RunManager.rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]; pool[i] = pool[j]; pool[j] = tmp
	for reward: Dictionary in pool.slice(0, 2):
		_cards_container.add_child(_make_card(reward))
	var relic: Dictionary = RunManager.get_random_relic()
	if not relic.is_empty():
		_cards_container.add_child(_make_relic_card(relic))

func _make_card(reward: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(180, 210)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var icon: Label = Label.new()
	icon.text = reward["icon"]
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 57)
	vbox.add_child(icon)

	var name_lbl: Label = Label.new()
	name_lbl.text = reward["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 21)
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = reward["desc"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 17)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	var btn: Button = Button.new()
	btn.text = "Choisir"
	btn.custom_minimum_size = Vector2(130, 38)
	btn.pressed.connect(_on_pick.bind(reward["effect"]))
	vbox.add_child(btn)

	return card

func _make_relic_card(relic: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(180, 210)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var tag: Label = Label.new()
	tag.text = "RELIQUE"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(tag)

	var icon: Label = Label.new()
	icon.text = relic["icon"]
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 57)
	vbox.add_child(icon)

	var name_lbl: Label = Label.new()
	name_lbl.text = relic["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 20)
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = relic["desc"]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	var btn: Button = Button.new()
	btn.text = "Prendre"
	btn.custom_minimum_size = Vector2(130, 38)
	btn.pressed.connect(_on_pick_relic.bind(relic["id"]))
	vbox.add_child(btn)

	return card

func _on_pick(effect: String) -> void:
	match effect:
		"attack_25": RunManager.attack_bonus += 25
		"maxhp_50":  RunManager.player_max_hp += 50; RunManager.player_hp += 50
		"speed_80":  RunManager.speed_bonus += 80
		"full_heal": RunManager.player_hp = RunManager.player_max_hp
		"gold_60":   RunManager.player_gold += 60; RunManager.gold_earned_this_run += 60
		"rage":      RunManager.attack_bonus += 15; RunManager.speed_bonus += 30
	AudioManager.play_sfx("sfx_levelup")
	reward_taken.emit()
	hide()

func _on_pick_relic(relic_id: String) -> void:
	RunManager.add_relic(relic_id)
	AudioManager.play_sfx("sfx_relic")
	reward_taken.emit()
	hide()
