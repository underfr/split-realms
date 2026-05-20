extends Node2D

@onready var room_container: Node2D       = $RoomContainer
@onready var choice_ui: CanvasLayer       = $ChoiceUI
@onready var player: CharacterBody2D      = $Player
@onready var game_over: CanvasLayer       = $GameOver
@onready var shop_ui: CanvasLayer         = $ShopUI
@onready var event_ui: CanvasLayer        = $EventUI
@onready var elite_reward_ui: CanvasLayer = $EliteRewardUI
@onready var victory_screen: CanvasLayer  = $VictoryScreen
@onready var fade_rect: ColorRect         = $FadeLayer/FadeRect
@onready var damage_vignette: ColorRect   = $VignetteLayer/DamageVignette
@onready var camera: Camera2D             = $Player/Camera2D

const ROOM_SCENE          = preload("res://scenes/rooms/Room.tscn")
const PAUSE_MENU_SCENE    = preload("res://scenes/ui/PauseMenu.tscn")
const OPTIONS_MENU_SCENE  = preload("res://scenes/ui/OptionsMenu.tscn")
const TUTORIAL_SCENE      = preload("res://scenes/ui/TutorialOverlay.tscn")
const MAP_UI_SCENE        = preload("res://scenes/ui/MapUI.tscn")

var current_room: Node2D   = null
var _pause_menu: CanvasLayer   = null
var _options_menu: CanvasLayer = null
var _map_ui: CanvasLayer       = null
var _low_hp_vignette: ColorRect = null
var _low_hp_tween: Tween = null
var _boss_hp_layer: CanvasLayer = null
var _boss_hp_bar: ProgressBar   = null
var _boss_hp_label: Label       = null
var _boss_phase_label: Label    = null
var _notify_layer: CanvasLayer  = null
var _notify_label: Label        = null

func _ready() -> void:
	fade_rect.color = Color(0, 0, 0, 1)
	RunManager.room_completed.connect(_load_room)
	RunManager.player_damaged.connect(_on_player_damaged)
	RunManager.map_updated.connect(_on_map_updated)

	_map_ui = MAP_UI_SCENE.instantiate()
	_map_ui.layer = 18  # above HUD(10), ShopUI/ChoiceUI/EliteRewardUI(15), below GameOver(20)
	add_child(_map_ui)
	_map_ui.node_selected.connect(_on_map_node_selected)

	_pause_menu = PAUSE_MENU_SCENE.instantiate()
	add_child(_pause_menu)
	_pause_menu.options_requested.connect(_on_pause_options)
	_pause_menu.quit_to_title_requested.connect(_on_quit_to_title)

	_options_menu = OPTIONS_MENU_SCENE.instantiate()
	add_child(_options_menu)
	_options_menu.closed.connect(func(): pass)

	# Barre de boss (layer=9, sous le HUD)
	_boss_hp_layer = CanvasLayer.new()
	_boss_hp_layer.layer = 9
	add_child(_boss_hp_layer)
	var boss_margin: MarginContainer = MarginContainer.new()
	boss_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_margin.add_theme_constant_override("margin_left", 60)
	boss_margin.add_theme_constant_override("margin_right", 60)
	boss_margin.add_theme_constant_override("margin_top", 8)
	_boss_hp_layer.add_child(boss_margin)
	var boss_vbox: VBoxContainer = VBoxContainer.new()
	boss_vbox.add_theme_constant_override("separation", 2)
	boss_margin.add_child(boss_vbox)
	_boss_phase_label = Label.new()
	_boss_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_phase_label.add_theme_font_size_override("font_size", 14)
	_boss_phase_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.2))
	boss_vbox.add_child(_boss_phase_label)
	var boss_hp_row: HBoxContainer = HBoxContainer.new()
	boss_hp_row.add_theme_constant_override("separation", 8)
	boss_vbox.add_child(boss_hp_row)
	var boss_name_lbl: Label = Label.new()
	boss_name_lbl.text = "💀 Boss Final"
	boss_name_lbl.add_theme_font_size_override("font_size", 17)
	boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	boss_hp_row.add_child(boss_name_lbl)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0, 18)
	_boss_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_hp_bar.show_percentage = false
	var boss_bar_style: StyleBoxFlat = StyleBoxFlat.new()
	boss_bar_style.bg_color = Color(0.8, 0.1, 0.1)
	_boss_hp_bar.add_theme_stylebox_override("fill", boss_bar_style)
	boss_hp_row.add_child(_boss_hp_bar)
	_boss_hp_label = Label.new()
	_boss_hp_label.add_theme_font_size_override("font_size", 16)
	_boss_hp_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.8))
	boss_hp_row.add_child(_boss_hp_label)
	_boss_hp_layer.hide()

	# Vignette HP critique (AMELIO-03)
	var vl: CanvasLayer = $VignetteLayer
	_low_hp_vignette = ColorRect.new()
	_low_hp_vignette.color = Color(0.7, 0.0, 0.0, 0.0)
	_low_hp_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_low_hp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vl.add_child(_low_hp_vignette)

	# Banniere de notification modificateur de salle (layer=11, sous MapUI=12)
	_notify_layer = CanvasLayer.new()
	_notify_layer.layer = 11
	add_child(_notify_layer)
	_notify_label = Label.new()
	_notify_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notify_label.offset_top = 60
	_notify_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notify_label.add_theme_font_size_override("font_size", 23)
	_notify_label.modulate.a = 0.0
	_notify_layer.add_child(_notify_label)

	RunManager.start_run(RunManager.pending_seed)
	_load_room()

func _load_room() -> void:
	await _fade_out()

	if current_room:
		current_room.queue_free()

	current_room = ROOM_SCENE.instantiate()
	room_container.add_child(current_room)
	current_room.room_finished.connect(_on_room_finished)
	current_room.shop_requested.connect(_on_shop_requested)
	current_room.event_requested.connect(_on_event_requested)
	current_room.elite_reward_requested.connect(_on_elite_reward_requested)
	current_room.treasure_reward_requested.connect(_on_treasure_reward_requested)
	current_room.setup(RunManager.current_room_type)

	var bounds: Rect2 = current_room.get_bounds()
	camera.limit_left   = int(bounds.position.x)
	camera.limit_top    = int(bounds.position.y)
	camera.limit_right  = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)

	player.global_position = current_room.get_spawn_position()

	choice_ui.hide_choices()
	if _map_ui:
		_map_ui.close()
	# SHOP and EVENT rooms disable the player themselves via _on_shop_requested / _on_event_requested
	# (emitted synchronously inside setup()). Re-enabling here would undo that.
	if RunManager.current_room_type not in [GameData.RoomType.SHOP, GameData.RoomType.EVENT]:
		player.process_mode = Node.PROCESS_MODE_INHERIT

	# Musique boss si applicable
	if RunManager.current_room_type == GameData.RoomType.BOSS:
		AudioManager.play_music("music_boss")
	elif RunManager.current_room_type == GameData.RoomType.SHOP \
			or RunManager.current_room_type == GameData.RoomType.EVENT \
			or RunManager.current_room_type == GameData.RoomType.TREASURE:
		pass  # garder la musique actuelle
	else:
		AudioManager.play_music("music_combat")

	# Hooks reliques en debut de salle
	RunManager.relic_on_room_start()

	# Joueur invisible avant le fade-in pour eviter le double flash
	player.modulate.a = 0.0
	player.scale = Vector2(0.7, 0.7)

	await _fade_in()

	_show_modifier_banner()

	if RunManager.current_room_type == GameData.RoomType.BOSS:
		AchievementManager.check_boss_entry_low_hp()

	# Tutoriel premier lancement
	if not SaveData.tutorial_shown and RunManager.room_number == 0:
		player.process_mode = Node.PROCESS_MODE_DISABLED
		var tuto: CanvasLayer = TUTORIAL_SCENE.instantiate()
		add_child(tuto)
		await tuto.dismissed
		player.process_mode = Node.PROCESS_MODE_INHERIT

	# Animation d'apparition du joueur
	var spawn_tween: Tween = create_tween().set_parallel(true)
	spawn_tween.tween_property(player, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	spawn_tween.tween_property(player, "scale", Vector2(1.0, 1.0), 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await spawn_tween.finished

	# Lancer l'IA des ennemis en cascade
	if current_room:
		current_room.start_combat()

func _get_room_fade_color() -> Color:
	match RunManager.current_room_type:
		GameData.RoomType.BOSS:     return Color(0.15, 0.0,  0.0,  1.0)
		GameData.RoomType.ELITE:    return Color(0.08, 0.0,  0.12, 1.0)
		GameData.RoomType.SHOP:     return Color(0.1,  0.08, 0.0,  1.0)
		GameData.RoomType.EVENT:    return Color(0.0,  0.05, 0.12, 1.0)
		GameData.RoomType.TREASURE: return Color(0.0,  0.08, 0.08, 1.0)
		_:                           return Color(0.0,  0.0,  0.0,  1.0)

func _show_modifier_banner() -> void:
	var mod_id: String = RunManager.get_current_room_modifier()
	if mod_id == "none" or mod_id == "":
		return
	var mod_data: Dictionary = {}
	for m: Dictionary in RunManager.ROOM_MODIFIERS:
		if m["id"] == mod_id:
			mod_data = m
			break
	if mod_data.is_empty():
		return
	var color: Color = Color(1.0, 1.0, 0.6)
	match mod_id:
		"cursed":  color = Color(1.0, 0.4, 0.4)
		"blessed": color = Color(0.6, 1.0, 0.7)
		"echo":    color = Color(0.6, 0.8, 1.0)
		"enraged": color = Color(1.0, 0.7, 0.3)
	_notify_label.text = "%s  %s" % [mod_data.get("icon",""), mod_data.get("label","")]
	_notify_label.add_theme_color_override("font_color", color)
	_notify_label.modulate.a = 0.0
	var t: Tween = create_tween()
	t.tween_property(_notify_label, "modulate:a", 1.0, 0.3)
	t.tween_interval(1.8)
	t.tween_property(_notify_label, "modulate:a", 0.0, 0.5)

func _fade_out() -> void:
	var target: Color = _get_room_fade_color()
	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color", target, 0.3)
	await tween.finished

func _fade_in() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color", Color(0, 0, 0, 0), 0.4)
	await tween.finished

func _process(_delta: float) -> void:
	# Barre HP boss
	if _boss_hp_layer:
		var is_boss_room: bool = (RunManager.current_room_type == GameData.RoomType.BOSS)
		_boss_hp_layer.visible = is_boss_room
		if is_boss_room:
			var boss_nodes: Array = get_tree().get_nodes_in_group("enemies")
			if not boss_nodes.is_empty():
				var b = boss_nodes[0]
				var b_hp: int = b.get("hp") if b.get("hp") != null else 0
				var b_max: int = b.get("max_hp") if b.get("max_hp") != null else 1
				_boss_hp_bar.max_value = b_max
				_boss_hp_bar.value = lerp(_boss_hp_bar.value, float(b_hp), 0.12)
				_boss_hp_label.text = "%d / %d" % [b_hp, b_max]
				var phase2: bool = b.get("_phase2_triggered") if b.get("_phase2_triggered") != null else false
				_boss_phase_label.text = "⚡ PHASE 2 — ENRAGE !" if phase2 else "Phase 1"
				_boss_phase_label.add_theme_color_override("font_color",
					Color(1.0, 0.2, 0.0) if phase2 else Color(1.0, 0.5, 0.2))

	# Vignette HP critique pulsante (AMELIO-03)
	if _low_hp_vignette:
		var hp_pct: float = float(RunManager.player_hp) / float(maxi(1, RunManager.player_max_hp))
		if hp_pct <= 0.25 and RunManager.player_hp > 0:
			if _low_hp_tween == null or not _low_hp_tween.is_valid():
				_low_hp_tween = create_tween().set_loops()
				_low_hp_tween.tween_property(_low_hp_vignette, "color:a", 0.35, 0.55) \
					.set_trans(Tween.TRANS_SINE)
				_low_hp_tween.tween_property(_low_hp_vignette, "color:a", 0.08, 0.55) \
					.set_trans(Tween.TRANS_SINE)
		else:
			if _low_hp_tween and _low_hp_tween.is_valid():
				_low_hp_tween.kill()
				_low_hp_tween = null
			_low_hp_vignette.color.a = 0.0

	if RunManager.player_hp <= 0:
		if RunManager.has_revive and not RunManager.revive_used:
			RunManager.revive_used = true
			RunManager.player_hp = 30
			AudioManager.play_sfx("sfx_levelup")
			if RunManager.has_relic("phoenix_ash"):
				RunManager.add_buff("attack", int(RunManager.attack_bonus * 0.5) + 10, 1, "Phenix (+50% degats)")
		else:
			_trigger_game_over()

var _game_over_triggered: bool = false

func _trigger_game_over() -> void:
	if _game_over_triggered:
		return
	_game_over_triggered = true
	set_process(false)
	_stop_vfx()
	if RunManager.player_damaged.is_connected(_on_player_damaged):
		RunManager.player_damaged.disconnect(_on_player_damaged)
	choice_ui.hide_choices()
	AudioManager.stop_music()
	AudioManager.play_sfx("sfx_player_hit")
	if player.has_method("play_death"):
		await player.play_death()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = true
	AudioManager.play_music("music_gameover")
	game_over.show_game_over()

func _on_room_finished() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _fade_out()
	RunManager.complete_room()
	var non_endless_done: bool = not RunManager.endless_mode and RunManager.room_number >= RunManager.ROOMS_TO_WIN
	var endless_cycle_done: bool = RunManager.endless_mode and RunManager.room_number % RunManager.ROOMS_TO_WIN == 0
	if non_endless_done or endless_cycle_done:
		await _fade_in()
		_trigger_victory()

func _stop_vfx() -> void:
	if _low_hp_tween and _low_hp_tween.is_valid():
		_low_hp_tween.kill()
		_low_hp_tween = null
	if _low_hp_vignette:
		_low_hp_vignette.color.a = 0.0
	damage_vignette.color = Color(0.75, 0, 0, 0)

func _trigger_victory() -> void:
	set_process(false)
	_stop_vfx()
	get_tree().paused = true
	choice_ui.hide_choices()
	AudioManager.stop_music()
	AudioManager.play_music("music_victory")
	victory_screen.show_victory()

func _on_map_updated() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	AudioManager.play_sfx("sfx_room_complete")
	_map_ui.open(RunManager.map_data, RunManager.map_player_row, RunManager.map_player_col)
	await _fade_in()

func _on_map_node_selected(row: int, col: int) -> void:
	AudioManager.play_sfx("sfx_button")
	RunManager.select_map_node(row, col)

func _on_shop_requested() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	shop_ui.open()
	shop_ui.shop_closed.connect(_on_shop_closed, CONNECT_ONE_SHOT)

func _on_shop_closed() -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT

func _on_event_requested() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	event_ui.open()
	event_ui.event_closed.connect(_on_event_closed, CONNECT_ONE_SHOT)

func _on_event_closed() -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT

func _on_elite_reward_requested() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	elite_reward_ui.open()
	elite_reward_ui.reward_taken.connect(_on_elite_reward_taken, CONNECT_ONE_SHOT)

func _on_elite_reward_taken() -> void:
	AudioManager.play_sfx("sfx_room_complete")
	player.process_mode = Node.PROCESS_MODE_INHERIT
	if current_room:
		current_room.unlock_exit()

func _on_treasure_reward_requested() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	elite_reward_ui.open_treasure()
	elite_reward_ui.reward_taken.connect(_on_treasure_taken, CONNECT_ONE_SHOT)

func _on_treasure_taken() -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT
	AudioManager.play_sfx("sfx_room_complete")
	if current_room:
		current_room.unlock_exit()

func _on_player_damaged(_amount: int) -> void:
	damage_vignette.color = Color(0.75, 0, 0, 0.38)
	var tween: Tween = create_tween()
	tween.tween_property(damage_vignette, "color", Color(0.75, 0, 0, 0), 0.45)

func _on_pause_options() -> void:
	_options_menu.open()

func _on_quit_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
