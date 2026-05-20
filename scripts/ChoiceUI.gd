extends CanvasLayer

signal choice_made(room_type: int)

var _panel: Panel
var _container: HBoxContainer
var _room_label: Label
var _panel_anchor_top: float = 1.0
var _panel_offset_top: float = -160.0

func _ready() -> void:
	_build_ui()
	hide()

func _build_ui() -> void:
	_panel = Panel.new()
	# Barre pleine largeur ancree en bas de l'ecran
	_panel.anchor_left   = 0.0
	_panel.anchor_top    = 1.0
	_panel.anchor_right  = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top    = _panel_offset_top
	_panel.offset_bottom = 0.0
	add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	_room_label = Label.new()
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_label.add_theme_font_size_override("font_size", 18)
	_room_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	vbox.add_child(_room_label)

	_container = HBoxContainer.new()
	_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_container.add_theme_constant_override("separation", 16)
	vbox.add_child(_container)

func show_choices(choices: Array) -> void:
	for child: Node in _container.get_children():
		child.queue_free()

	for room_type: int in choices:
		var btn: Button = Button.new()
		btn.text = GameData.ROOM_ICONS[room_type] + "  " + GameData.ROOM_NAMES[room_type]
		btn.custom_minimum_size = Vector2(160, 60)
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(_on_choice_pressed.bind(room_type))
		_container.add_child(btn)

	_room_label.text = "Salle %d — Choisissez votre prochain chemin" % RunManager.room_number

	_panel.modulate.a = 0.0
	_panel.offset_top = _panel_offset_top + 80.0
	show()

	var tween: Tween = create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.3)
	tween.tween_property(_panel, "offset_top", _panel_offset_top, 0.3)

func hide_choices() -> void:
	hide()

func _on_choice_pressed(room_type: int) -> void:
	choice_made.emit(room_type)
	hide_choices()
