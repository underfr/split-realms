extends Node2D

const CREDITS_TEXT: String = """Split Realms

Developpe avec Godot 4 / GDScript

Inspire de :
  Slay the Spire
  Hades
  Dead Cells

Assets graphiques :
  Dungeon Tileset — LimeZu (itch.io)
  Unit Sprites — (a completer)

Musique & SFX :
  (a completer)

Merci d'avoir joue !"""

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 24)
	center.add_child(vbox)

	var title: Label = Label.new()
	title.text = "⚔ SPLIT REALMS ⚔"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 47)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title)

	var credits: Label = Label.new()
	credits.text = CREDITS_TEXT
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size", 21)
	credits.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	vbox.add_child(credits)

	var back_btn: Button = Button.new()
	back_btn.text = "Retour au menu"
	back_btn.custom_minimum_size = Vector2(220, 48)
	back_btn.pressed.connect(_on_back)
	vbox.add_child(back_btn)

func _on_back() -> void:
	AudioManager.play_sfx("sfx_button")
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
