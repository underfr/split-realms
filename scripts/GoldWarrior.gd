extends "res://scripts/BaseEnemy.gd"

const GUARD_REDUCTION = 0.75
var _is_guarding: bool = false

func _setup_stats() -> void:
	base_speed      = 50.0
	attack_range    = 52.0
	attack_damage   = 32
	attack_cooldown = 1.8
	max_hp          = 170
	die_color       = Color(0.9, 0.8, 0.1, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Yellow Units/Warrior/"

	var idle_tex = load(base + "Warrior_Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 6.0)
	frames.set_animation_loop("idle", true)
	for i in int(idle_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Warrior_Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 8.0)
	frames.set_animation_loop("run", true)
	for i in int(run_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var atk_tex = load(base + "Warrior_Attack1.png")
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 10.0)
	frames.set_animation_loop("attack", false)
	for i in int(atk_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = atk_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("attack", a)

	var guard_tex = load(base + "Warrior_Guard.png")
	frames.add_animation("guard")
	frames.set_animation_speed("guard", 6.0)
	frames.set_animation_loop("guard", true)
	for i in int(guard_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = guard_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("guard", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.45, 0.45)
	sprite.animation_finished.connect(_on_attack_animation_finished)

func _do_behavior(delta: float) -> void:
	if is_attacking:
		velocity = velocity.lerp(Vector2.ZERO, delta * 25.0)
		return

	var speed = base_speed * (0.4 if GameData.Status.SLOW in active_statuses else 1.0)
	var dist  = global_position.distance_to(player.global_position)

	velocity += _get_separation() * delta * 55.0

	if dist <= attack_range or dist < PERSONAL_SPACE:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		if dist < PERSONAL_SPACE:
			var push = (global_position - player.global_position).normalized()
			velocity = velocity.lerp(push * speed, delta * 14.0)
		sprite.flip_h = player.global_position.x < global_position.x
		attack_timer -= delta
		if attack_timer <= 0.0:
			_is_guarding = false
			attack_timer = attack_cooldown
			_attack_player()
		elif sprite.animation != "attack":
			# Garde levee entre les attaques (au contact)
			_is_guarding = true
			sprite.play("guard")
	else:
		_is_guarding = false
		var dir = _get_move_direction()
		var target_vel = dir * speed if dir.length() > 0.1 else Vector2.ZERO
		velocity = velocity.lerp(target_vel, delta * 10.0)
		if velocity.length() > 5.0:
			sprite.flip_h = velocity.x < 0
			sprite.play("run")
		else:
			sprite.play("idle")

func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	var actual = int(amount * (1.0 - GUARD_REDUCTION)) if _is_guarding else amount
	super.take_damage(maxi(1, actual), knockback)
