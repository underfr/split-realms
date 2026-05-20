extends "res://scripts/BaseEnemy.gd"

func _setup_stats() -> void:
	base_speed      = 130.0
	attack_range    = 38.0
	attack_damage   = 22
	attack_cooldown = 0.85
	max_hp          = 45
	die_color       = Color(1.0, 0.3, 0.3, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Red Units/Pawn/"

	var idle_tex = load(base + "Pawn_Idle Knife.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	for i in int(idle_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Pawn_Run Knife.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 14.0)
	frames.set_animation_loop("run", true)
	for i in int(run_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var atk_tex = load(base + "Pawn_Interact Knife.png")
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 14.0)
	frames.set_animation_loop("attack", false)
	for i in int(atk_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = atk_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("attack", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.4, 0.4)
	sprite.animation_finished.connect(_on_attack_animation_finished)
