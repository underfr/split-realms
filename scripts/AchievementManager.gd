extends Node

signal achievement_unlocked(achievement: Dictionary)

func _ready() -> void:
	RunManager.boss_died.connect(_on_boss_died)

func check_end_of_run(won: bool) -> void:
	# --- Deblocage personnages ---
	_check("archer_unlock", SaveData.total_enemies_killed >= 50)
	_check("mage_unlock",   SaveData.total_wins >= 3)
	_check("tank_unlock",   SaveData.total_runs >= 5)

	# --- Victoires ---
	_check("first_win",    won)
	_check("wins_5",       won and SaveData.total_wins >= 5)
	_check("wins_10",      won and SaveData.total_wins >= 10)
	_check("wins_25",      won and SaveData.total_wins >= 25)
	_check("wins_50",      won and SaveData.total_wins >= 50)
	_check("win_streak_3", won and SaveData.consecutive_wins >= 3)
	_check("win_streak_5", won and SaveData.consecutive_wins >= 5)

	# --- Runs ---
	_check("veteran",       SaveData.total_runs >= 10)
	_check("experienced",   SaveData.total_runs >= 25)
	_check("seasoned",      SaveData.total_runs >= 50)
	_check("legend_runner", SaveData.total_runs >= 100)

	# --- Kills (cumulatifs) ---
	_check("kills_100",   SaveData.total_enemies_killed >= 100)
	_check("kills_500",   SaveData.total_enemies_killed >= 500)
	_check("kills_1000",  SaveData.total_enemies_killed >= 1000)
	_check("kills_5000",  SaveData.total_enemies_killed >= 5000)
	_check("kills_10000", SaveData.total_enemies_killed >= 10000)

	# --- Kills par run ---
	_check("kills_run_50",  RunManager.enemies_killed >= 50)
	_check("kills_run_100", RunManager.enemies_killed >= 100)
	_check("kills_run_200", RunManager.enemies_killed >= 200)

	# --- Boss ---
	_check("boss_5",  SaveData.total_boss_kills >= 5)
	_check("boss_10", SaveData.total_boss_kills >= 10)
	_check("boss_25", SaveData.total_boss_kills >= 25)
	_check("boss_no_damage", RunManager.boss_room_no_damage)
	_check("boss_low_hp",    RunManager.boss_low_hp_kill)

	# --- Elites ---
	_check("elite_kills_10", SaveData.total_elite_kills >= 10)
	_check("elite_kills_50", SaveData.total_elite_kills >= 50)

	# --- Degats par run ---
	_check("berserker",    RunManager.damage_dealt >= 500)
	_check("damage_1000",  RunManager.damage_dealt >= 1000)
	_check("damage_5000",  RunManager.damage_dealt >= 5000)
	_check("damage_10000", RunManager.damage_dealt >= 10000)

	# --- Degats totaux ---
	_check("total_dmg_100k", SaveData.total_damage_dealt >= 100000)
	_check("total_dmg_500k", SaveData.total_damage_dealt >= 500000)

	# --- Combat speciaux ---
	_check("comeback",     won and RunManager.was_at_5hp_or_less)
	_check("full_hp_win",  won and RunManager.player_hp >= RunManager.player_max_hp)
	_check("all_status",   RunManager.statuses_applied_this_run.size() >= 3)
	_check("poison_run",   RunManager.poison_applied_this_run >= 10)
	_check("speed_demon",  won and _check_speed_demon())
	_check("tank_win",     won and RunManager.player_max_hp >= 200)
	_check("never_debuffed", won and RunManager.debuffs_received_this_run == 0)

	# --- Collection reliques ---
	_check("collector",    RunManager.active_relics.size() >= 3)
	_check("relics_5",     RunManager.active_relics.size() >= 5)
	_check("relics_8",     RunManager.active_relics.size() >= 8)
	_check("relics_10",    RunManager.active_relics.size() >= 10)
	_check("total_relics_20",  SaveData.total_relics_collected >= 20)
	_check("total_relics_100", SaveData.total_relics_collected >= 100)
	_check("relics_combo", RunManager.has_relic("relic_resonance") and RunManager.has_relic("fury") and RunManager.has_relic("vampire"))

	# --- Reliques speciales ---
	_check("glass_cannon_win", won and RunManager.has_relic("glass_cannon"))
	_check("blood_price_win",  won and RunManager.has_relic("blood_price"))
	_check("demon_pact_win",   won and RunManager.has_relic("demon_pact"))
	_check("no_relics",        won and RunManager.active_relics.is_empty())

	# --- Or ---
	_check("miser",    won and RunManager.player_gold >= 100)
	_check("gold_200", won and RunManager.player_gold >= 200)
	_check("gold_earned_1k",  SaveData.total_gold_earned >= 1000)
	_check("gold_earned_10k", SaveData.total_gold_earned >= 10000)

	# --- Difficulte ---
	_check("win_easy",      won and RunManager.difficulty_label == "Facile")
	_check("win_hard",      won and RunManager.difficulty_label == "Difficile")
	_check("win_nightmare", won and RunManager.difficulty_label == "Cauchemar")
	_check("no_shop",       won and RunManager.shop_purchases_this_run == 0)
	_check("win_no_upgrades", won and _no_upgrades_active())

	# --- Competences ---
	_check("skill_10_run",  RunManager.skills_used_this_run >= 10)
	_check("skill_25_run",  RunManager.skills_used_this_run >= 25)
	_check("skills_50",     SaveData.total_skills_used >= 50)
	_check("skills_200",    SaveData.total_skills_used >= 200)
	_check("skill_master",  SaveData.total_skills_used >= 500)

	# --- Victoires par personnage ---
	var cid: String = RunManager.selected_character
	_check("warrior_10", won and cid == "warrior" and SaveData.wins_by_char.get("warrior", 0) >= 10)
	_check("archer_10",  won and cid == "archer"  and SaveData.wins_by_char.get("archer",  0) >= 10)
	_check("mage_10",    won and cid == "mage"    and SaveData.wins_by_char.get("mage",    0) >= 10)
	_check("tank_10",    won and cid == "tank"    and SaveData.wins_by_char.get("tank",    0) >= 10)
	var all_won: bool = SaveData.wins_by_char.get("warrior",0)>=1 and SaveData.wins_by_char.get("archer",0)>=1 \
		and SaveData.wins_by_char.get("mage",0)>=1 and SaveData.wins_by_char.get("tank",0)>=1
	_check("all_chars_win", all_won)

	# --- Mode sans fin ---
	_check("endless_3",  RunManager.bosses_defeated >= 3)
	_check("endless_5",  RunManager.bosses_defeated >= 5)
	_check("endless_10", RunManager.bosses_defeated >= 10)

	# --- Exploration ---
	_check("all_rooms",   _visited_all_room_types())
	_check("event_10",    SaveData.total_events_completed >= 10)
	_check("event_50",    SaveData.total_events_completed >= 50)
	_check("event_100",   SaveData.total_events_completed >= 100)
	_check("shop_3",      RunManager.shop_purchases_this_run >= 3)
	_check("shop_run_5",  RunManager.shop_purchases_this_run >= 5)

	# --- Meta ---
	_check("souls_100",   SaveData.soul_coins >= 100)
	_check("souls_500",   SaveData.soul_coins >= 500)
	_check("souls_1000",  SaveData.soul_coins >= 1000)
	_check("souls_5000",  SaveData.soul_coins >= 5000)
	_check("upgrades_5",  SaveData.count_upgrades_owned() >= 5)
	_check("upgrades_10", SaveData.count_upgrades_owned() >= 10)

	# --- Succes debloques ---
	_check("achievements_10", SaveData.completed_achievements.size() >= 10)
	_check("achievements_25", SaveData.completed_achievements.size() >= 25)
	_check("achievements_50", SaveData.completed_achievements.size() >= 50)
	_check("achievements_75", SaveData.completed_achievements.size() >= 75)
	_check("completionist",   SaveData.completed_achievements.size() >= 90)

	_check_character_unlocks()

func check_boss_entry_low_hp() -> void:
	_check("survivor", RunManager.player_hp <= 25)

func check_room_no_damage() -> void:
	_check("no_hit_room", RunManager.room_damage_taken == 0)

func _on_boss_died() -> void:
	_check("boss_slayer", true)
	_check("no_hit_boss", RunManager.boss_room_no_damage)
	if RunManager.player_hp <= 10:
		RunManager.boss_low_hp_kill = true

func _check(id: String, condition: bool) -> void:
	if not condition: return
	if SaveData.is_achievement_completed(id): return
	var bonus: int = SaveData.unlock_achievement(id)
	for a: Dictionary in GameData.ACHIEVEMENTS:
		if a["id"] == id:
			achievement_unlocked.emit(a)
			_show_popup(a, bonus)
			break

func _check_character_unlocks() -> void:
	var dirty: bool = false
	if SaveData.total_enemies_killed >= 50 and not SaveData.is_character_unlocked("archer"):
		SaveData.unlocked_characters["archer"] = true
		dirty = true
	if SaveData.total_wins >= 3 and not SaveData.is_character_unlocked("mage"):
		SaveData.unlocked_characters["mage"] = true
		dirty = true
	if SaveData.total_runs >= 5 and not SaveData.is_character_unlocked("tank"):
		SaveData.unlocked_characters["tank"] = true
		dirty = true
	if dirty:
		SaveData.save_data()

func _visited_all_room_types() -> bool:
	var visited: Array = []
	for t: GameData.RoomType in RunManager.room_history:
		if not (t in visited) and t != GameData.RoomType.BOSS:
			visited.append(t)
	return visited.size() >= 4

func _check_speed_demon() -> bool:
	var char_speed: float = 200.0
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == RunManager.selected_character:
			char_speed = float(c["base_speed"])
			break
	var total: float = char_speed + RunManager.speed_bonus \
		+ RunManager.get_speed_modifier() + RunManager.get_buff_speed_modifier()
	return total >= 300.0

func _no_upgrades_active() -> bool:
	for key: String in SaveData.upgrade_levels:
		if SaveData.upgrade_levels[key] > 0:
			return false
	return true

var _popup_queue: Array = []
var _popup_active: bool = false

func _show_popup(achievement: Dictionary, bonus: int) -> void:
	_popup_queue.append({"achievement": achievement, "bonus": bonus})
	if not _popup_active:
		_dequeue_popup()

func _dequeue_popup() -> void:
	if _popup_queue.is_empty():
		_popup_active = false
		return
	_popup_active = true
	var item: Dictionary = _popup_queue.pop_front()
	_create_popup(item["achievement"], item["bonus"])

func _create_popup(achievement: Dictionary, bonus: int) -> void:
	var root: Node = get_tree().root.get_child(get_tree().root.get_child_count() - 1)
	if not root:
		_popup_active = false
		_dequeue_popup()
		return

	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.position = Vector2(20.0, 24.0)
	layer.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(270, 0)
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)

	var header: Label = Label.new()
	header.text = "🏅  Succes debloque !"
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(header)

	var name_lbl: Label = Label.new()
	name_lbl.text = "%s  %s" % [achievement["icon"], achievement["name"]]
	name_lbl.add_theme_font_size_override("font_size", 21)
	vbox.add_child(name_lbl)

	if achievement.has("desc") and achievement["desc"] != "":
		var desc_lbl: Label = Label.new()
		desc_lbl.text = achievement["desc"]
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.78))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		vbox.add_child(desc_lbl)

	if bonus > 0:
		var bonus_lbl: Label = Label.new()
		bonus_lbl.text = "+%d ames" % bonus
		bonus_lbl.add_theme_font_size_override("font_size", 16)
		bonus_lbl.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
		vbox.add_child(bonus_lbl)

	var progress: ProgressBar = ProgressBar.new()
	progress.max_value = 1.0
	progress.value = 1.0
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(progress)

	const SHOW_TIME: float = 4.0
	const SLIDE_IN: float = 0.35
	const SLIDE_OUT: float = 0.28

	# Barre de progression qui se vide
	var ptween: Tween = layer.create_tween()
	ptween.tween_interval(SLIDE_IN)
	ptween.tween_property(progress, "value", 0.0, SHOW_TIME)

	# Animation slide
	var tween: Tween = layer.create_tween()
	tween.tween_property(panel, "position:x", -320.0, SLIDE_IN)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(panel, "position:x", 20.0, SLIDE_OUT)\
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		if is_instance_valid(self) and get_tree() != null:
			get_tree().create_timer(0.1).timeout.connect(_dequeue_popup)
	)

	AudioManager.play_sfx("sfx_levelup")
