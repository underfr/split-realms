extends "res://scripts/BaseEnemy.gd"

func _setup_stats() -> void:
	base_speed      = 95.0
	attack_range    = 55.0
	attack_damage   = 20
	attack_cooldown = 1.1
	max_hp          = 70
	die_color       = Color(1.0, 0.4, 0.1, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Red Units/Lancer/"

	var idle_tex = load(base + "Lancer_Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 10.0)
	frames.set_animation_loop("idle", true)
	for i in int(idle_tex.get_width() / 320):
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 320, 0, 320, 320)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Lancer_Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 12.0)
	frames.set_animation_loop("run", true)
	for i in int(run_tex.get_width() / 320):
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 320, 0, 320, 320)
		frames.add_frame("run", a)

	var atk_tex = load(base + "Lancer_Right_Attack.png")
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 16.0)
	frames.set_animation_loop("attack", false)
	for i in int(atk_tex.get_width() / 320):
		var a = AtlasTexture.new()
		a.atlas = atk_tex; a.region = Rect2(i * 320, 0, 320, 320)
		frames.add_frame("attack", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.5, 0.5)
	sprite.animation_finished.connect(_on_attack_animation_finished)
