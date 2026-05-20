extends "res://scripts/BaseEnemy.gd"

func _setup_stats() -> void:
	base_speed      = 35.0
	attack_range    = 48.0
	attack_damage   = 28
	attack_cooldown = 2.0
	max_hp          = 250
	die_color       = Color(0.5, 0.1, 0.8, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Purple Units/Warrior/"

	var idle_tex = load(base + "Warrior_Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 6.0)
	frames.set_animation_loop("idle", true)
	for i in 8:
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Warrior_Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 7.0)
	frames.set_animation_loop("run", true)
	for i in 6:
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var atk_tex = load(base + "Warrior_Attack1.png")
	var atk_frames = int(atk_tex.get_width() / 192)
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 10.0)
	frames.set_animation_loop("attack", false)
	for i in atk_frames:
		var a = AtlasTexture.new()
		a.atlas = atk_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("attack", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.45, 0.45)
	sprite.animation_finished.connect(_on_attack_animation_finished)
