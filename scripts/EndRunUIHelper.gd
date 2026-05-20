class_name EndRunUIHelper

static func sep() -> HSeparator:
	return HSeparator.new()

static func btn(label: String) -> Button:
	var b: Button = Button.new()
	b.text = label
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	return b

static func stat_row(icon: String, label_text: String, value_text: String, col: Color = Color(1.0, 0.88, 0.5)) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon_lbl: Label = Label.new()
	icon_lbl.text = icon
	icon_lbl.add_theme_font_size_override("font_size", 18)
	icon_lbl.custom_minimum_size = Vector2(24, 0)
	row.add_child(icon_lbl)
	var name_lbl: Label = Label.new()
	name_lbl.text = label_text
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)
	var val_lbl: Label = Label.new()
	val_lbl.text = value_text
	val_lbl.add_theme_font_size_override("font_size", 17)
	val_lbl.add_theme_color_override("font_color", col)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.custom_minimum_size = Vector2(60, 0)
	row.add_child(val_lbl)
	return row

static func get_char_icon() -> String:
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == RunManager.selected_character:
			return c["icon"]
	return "⚔"

static func build_leaderboard_widget() -> Dictionary:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var lbl: Label = Label.new()
	lbl.text = "Enregistrer dans le classement :"
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.75))
	box.add_child(lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)

	var name_input: LineEdit = LineEdit.new()
	name_input.placeholder_text = "Ton nom"
	name_input.text = SaveData.player_name if SaveData.player_name != "Joueur" else ""
	name_input.max_length = 20
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.custom_minimum_size = Vector2(0, 36)
	row.add_child(name_input)

	var submit_btn: Button = Button.new()
	submit_btn.text = "Valider"
	submit_btn.custom_minimum_size = Vector2(72, 36)
	row.add_child(submit_btn)

	return {"widget": box, "name_input": name_input, "submit_btn": submit_btn}

# Fills the shared tail section: relics, challenge result, route, seed.
# is_victory controls whether challenge success is evaluated.
static func fill_run_tail(stats_vbox: VBoxContainer, is_victory: bool) -> void:
	if not RunManager.active_relics.is_empty():
		stats_vbox.add_child(sep())
		var relic_row: HBoxContainer = HBoxContainer.new()
		relic_row.add_theme_constant_override("separation", 5)
		var rl: Label = Label.new()
		rl.text = "Reliques"
		rl.add_theme_font_size_override("font_size", 16)
		rl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.78))
		relic_row.add_child(rl)
		for rid: String in RunManager.active_relics:
			for r: Dictionary in GameData.RELICS:
				if r["id"] == rid:
					var il: Label = Label.new()
					il.text = r["icon"]
					il.add_theme_font_size_override("font_size", 22)
					relic_row.add_child(il)
					break
		stats_vbox.add_child(relic_row)

	if RunManager.challenge_active:
		stats_vbox.add_child(sep())
		var ok: bool = is_victory and RunManager.is_challenge_success(true)
		for c: Dictionary in GameData.CHALLENGES:
			if c["id"] == RunManager.challenge_type:
				var cl: Label = Label.new()
				cl.text = "Defi : %s %s  —  %s" % [c["icon"], c["name"], "✅ Reussi !" if ok else "❌ Echec"]
				cl.add_theme_font_size_override("font_size", 16)
				cl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if ok else Color(1.0, 0.38, 0.38))
				cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				stats_vbox.add_child(cl)
				break

	stats_vbox.add_child(sep())

	var icons: Dictionary = {
		GameData.RoomType.COMBAT: "⚔", GameData.RoomType.SHOP: "💰",
		GameData.RoomType.EVENT: "❓", GameData.RoomType.ELITE: "👑",
		GameData.RoomType.BOSS: "💀", GameData.RoomType.TREASURE: "💎",
	}
	var parts: Array[String] = []
	for t: GameData.RoomType in RunManager.room_history:
		parts.append(icons.get(t, "?"))
	var route_lbl: Label = Label.new()
	route_lbl.text = "Parcours : " + (" → ".join(parts) if not parts.is_empty() else "—")
	route_lbl.add_theme_font_size_override("font_size", 17)
	route_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.78))
	route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	stats_vbox.add_child(route_lbl)

	var seed_lbl: Label = Label.new()
	seed_lbl.text = "Seed : %d" % RunManager.current_seed
	seed_lbl.add_theme_font_size_override("font_size", 14)
	seed_lbl.add_theme_color_override("font_color", Color(0.42, 0.42, 0.52))
	seed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_vbox.add_child(seed_lbl)
