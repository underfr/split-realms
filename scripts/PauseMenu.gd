extends CanvasLayer

signal resume_requested
signal options_requested
signal quit_to_title_requested

var _bg: ColorRect
var _resume_btn: Button
var _options_btn: Button
var _quit_btn: Button

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _build_ui() -> void:
	_bg = ColorRect.new()
	_bg.color = Color(0.0, 0.0, 0.0, 0.6)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	vbox.add_child(margin)

	var inner: VBoxContainer = VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 16)
	margin.add_child(inner)

	var title: Label = Label.new()
	title.text = "Pause"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	inner.add_child(title)

	_resume_btn = Button.new()
	_resume_btn.text = "Reprendre"
	_resume_btn.custom_minimum_size = Vector2(220, 48)
	_resume_btn.pressed.connect(_on_resume)
	inner.add_child(_resume_btn)

	_options_btn = Button.new()
	_options_btn.text = "Options"
	_options_btn.custom_minimum_size = Vector2(220, 48)
	_options_btn.pressed.connect(_on_options)
	inner.add_child(_options_btn)

	var compendium_btn: Button = Button.new()
	compendium_btn.text = "🎁 Reliques"
	compendium_btn.custom_minimum_size = Vector2(220, 48)
	compendium_btn.pressed.connect(_on_compendium)
	inner.add_child(compendium_btn)

	_quit_btn = Button.new()
	_quit_btn.text = "Quitter au menu"
	_quit_btn.custom_minimum_size = Vector2(220, 48)
	_quit_btn.pressed.connect(_on_quit)
	inner.add_child(_quit_btn)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			_on_resume()
		else:
			_open()
		get_viewport().set_input_as_handled()

func _open() -> void:
	show()
	get_tree().paused = true
	AudioManager.play_sfx("sfx_button")

func _on_resume() -> void:
	hide()
	get_tree().paused = false
	AudioManager.play_sfx("sfx_button")
	resume_requested.emit()

func _on_options() -> void:
	AudioManager.play_sfx("sfx_button")
	options_requested.emit()

func _on_compendium() -> void:
	AudioManager.play_sfx("sfx_button")
	var script: Script = load("res://scripts/RelicCompendium.gd")
	var comp: CanvasLayer = script.new()
	comp.layer = 35
	get_tree().root.add_child(comp)

func _on_quit() -> void:
	hide()
	get_tree().paused = false
	AudioManager.play_sfx("sfx_button")
	quit_to_title_requested.emit()
