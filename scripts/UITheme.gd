extends Node

func _enter_tree() -> void:
	var font: FontFile = load("res://assets/fonts/ThaleahFat.ttf")
	ThemeDB.fallback_font      = font
	ThemeDB.fallback_font_size = 21
	var default_theme: Theme = ThemeDB.get_default_theme()
	if default_theme:
		default_theme.default_font      = font
		default_theme.default_font_size = 21
