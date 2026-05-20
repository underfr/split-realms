extends "res://scripts/Archer.gd"

func _setup_stats() -> void:
	base_speed      = 80.0
	attack_range    = 180.0
	attack_damage   = 24
	attack_cooldown = 1.6
	max_hp          = 80
	die_color       = Color(0.2, 0.1, 0.4, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Black Units/Archer/"

	var idle_tex = load(base + "Archer_Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	for i in int(idle_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Archer_Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 10.0)
	frames.set_animation_loop("run", true)
	for i in int(run_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var shoot_tex = load(base + "Archer_Shoot.png")
	frames.add_animation("shoot")
	frames.set_animation_speed("shoot", 14.0)
	frames.set_animation_loop("shoot", false)
	for i in int(shoot_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = shoot_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("shoot", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.4, 0.4)
	sprite.animation_finished.connect(_on_animation_finished)
