extends CanvasLayer

signal closed

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
const RESOLUTION_LABELS: Array[String] = ["1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440"]
const WINDOW_MODE_LABELS: Array[String] = ["Fenetre", "Plein ecran (borderless)", "Plein ecran (exclusif)", "Maximise"]
const VSYNC_LABELS: Array[String] = ["Desactive", "Active", "Adaptatif", "Mailbox"]

var _music_slider: HSlider
var _sfx_slider: HSlider
var _music_pct: Label
var _sfx_pct: Label
var _shake_btn: Button
var _win_mode_opt: OptionButton
var _resolution_row: Control
var _resolution_opt: OptionButton
var _vsync_opt: OptionButton

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.7)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.add_theme_constant_override("margin_left", 50)
	margin.add_theme_constant_override("margin_right", 50)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	vbox.custom_minimum_size = Vector2(420, 0)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Options"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(title)

	# --- Audio ---
	_add_section_label(vbox, "Audio")

	_music_slider = _add_slider_row(vbox, "Musique", AudioManager.music_volume)
	_music_slider.value_changed.connect(_on_music_changed)
	_music_pct = _add_pct_label(vbox)

	_sfx_slider = _add_slider_row(vbox, "Effets sonores", AudioManager.sfx_volume)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_sfx_pct = _add_pct_label(vbox)

	# --- Affichage ---
	_add_section_label(vbox, "Affichage")

	_win_mode_opt = _add_option_row(vbox, "Mode fenetre", WINDOW_MODE_LABELS)
	_win_mode_opt.selected = SaveData.window_mode_index
	_win_mode_opt.item_selected.connect(_on_window_mode_changed)

	_resolution_row = _add_option_row_container(vbox, "Resolution")
	_resolution_opt = _resolution_row.get_child(_resolution_row.get_child_count() - 1)
	for lbl: String in RESOLUTION_LABELS:
		_resolution_opt.add_item(lbl)
	_resolution_opt.selected = SaveData.window_size_index
	_resolution_opt.item_selected.connect(_on_resolution_changed)

	_vsync_opt = _add_option_row(vbox, "VSync", VSYNC_LABELS)
	_vsync_opt.selected = SaveData.vsync_mode_index
	_vsync_opt.item_selected.connect(_on_vsync_changed)

	# --- Gameplay ---
	_add_section_label(vbox, "Gameplay")

	_shake_btn = Button.new()
	_shake_btn.custom_minimum_size = Vector2(320, 40)
	_shake_btn.pressed.connect(_on_shake_toggle)
	vbox.add_child(_shake_btn)

	# Fermer
	vbox.add_child(HSeparator.new())
	var close_btn: Button = Button.new()
	close_btn.text = "Fermer"
	close_btn.custom_minimum_size = Vector2(180, 44)
	close_btn.pressed.connect(_on_close)
	vbox.add_child(close_btn)

	_refresh_all()

# ---- helpers UI ----

func _add_section_label(parent: VBoxContainer, text: String) -> void:
	var sep: HSeparator = HSeparator.new()
	parent.add_child(sep)
	var lbl: Label = Label.new()
	lbl.text = text.to_upper()
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	parent.add_child(lbl)

func _add_slider_row(parent: VBoxContainer, label_text: String, initial_value: float) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	return slider

func _add_pct_label(parent: VBoxContainer) -> Label:
	var lbl: Label = Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 16)
	parent.add_child(lbl)
	return lbl

func _add_option_row(parent: VBoxContainer, label_text: String, items: Array[String]) -> OptionButton:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(160, 0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var opt: OptionButton = OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item: String in items:
		opt.add_item(item)
	row.add_child(opt)
	return opt

func _add_option_row_container(parent: VBoxContainer, label_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(160, 0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var opt: OptionButton = OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(opt)
	return row

# ---- open / refresh ----

func open() -> void:
	_music_slider.value = AudioManager.music_volume
	_sfx_slider.value   = AudioManager.sfx_volume
	_refresh_all()
	show()

func _refresh_all() -> void:
	_music_pct.text = "%d%%" % int(AudioManager.music_volume * 100)
	_sfx_pct.text   = "%d%%" % int(AudioManager.sfx_volume * 100)
	if _win_mode_opt:
		_win_mode_opt.selected = SaveData.window_mode_index
	if _resolution_opt:
		_resolution_opt.selected = SaveData.window_size_index
	if _vsync_opt:
		_vsync_opt.selected = SaveData.vsync_mode_index
	_update_resolution_visibility()
	if _shake_btn:
		_shake_btn.text = ("✅ Vibration camera : ON" if SaveData.screen_shake_enabled
				else "❌ Vibration camera : OFF")

func _update_resolution_visibility() -> void:
	if _resolution_row:
		# Resolution uniquement pertinente en mode fenetre
		_resolution_row.visible = (SaveData.window_mode_index == 0)

# ---- callbacks ----

func _on_music_changed(v: float) -> void:
	AudioManager.set_music_volume(v)
	_music_pct.text = "%d%%" % int(v * 100)

func _on_sfx_changed(v: float) -> void:
	AudioManager.set_sfx_volume(v)
	_sfx_pct.text = "%d%%" % int(v * 100)
	AudioManager.play_sfx("sfx_button")

func _on_window_mode_changed(idx: int) -> void:
	SaveData.window_mode_index = idx
	SaveData.apply_display_settings()
	SaveData.save_data()
	_update_resolution_visibility()
	AudioManager.play_sfx("sfx_button")

func _on_resolution_changed(idx: int) -> void:
	SaveData.window_size_index = idx
	SaveData.apply_display_settings()
	SaveData.save_data()
	AudioManager.play_sfx("sfx_button")

func _on_vsync_changed(idx: int) -> void:
	SaveData.vsync_mode_index = idx
	SaveData.apply_display_settings()
	SaveData.save_data()
	AudioManager.play_sfx("sfx_button")

func _on_shake_toggle() -> void:
	SaveData.screen_shake_enabled = not SaveData.screen_shake_enabled
	SaveData.save_data()
	AudioManager.play_sfx("sfx_button")
	_refresh_all()

func _on_close() -> void:
	hide()
	AudioManager.play_sfx("sfx_button")
	closed.emit()
