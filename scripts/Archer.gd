extends "res://scripts/BaseEnemy.gd"

const PROJECTILE_SCENE  = preload("res://scenes/enemies/Projectile.tscn")
const PREFERRED_DIST    = 160.0
const MIN_DIST          = 80.0

func _setup_stats() -> void:
	base_speed      = 70.0
	attack_range    = PREFERRED_DIST
	attack_damage   = 16
	attack_cooldown = 2.0
	max_hp          = 55
	die_color       = Color(1.0, 0.5, 0.1, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Red Units/Archer/"

	var idle_tex = load(base + "Archer_Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	for i in 6:
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Archer_Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 10.0)
	frames.set_animation_loop("run", true)
	for i in 4:
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var shoot_tex = load(base + "Archer_Shoot.png")
	frames.add_animation("shoot")
	frames.set_animation_speed("shoot", 12.0)
	frames.set_animation_loop("shoot", false)
	for i in 8:
		var a = AtlasTexture.new()
		a.atlas = shoot_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("shoot", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.4, 0.4)
	sprite.animation_finished.connect(_on_animation_finished)

func _do_behavior(delta: float) -> void:
	if player == null or is_attacking:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		return
	var speed = base_speed * (0.4 if GameData.Status.SLOW in active_statuses else 1.0)
	var dist  = global_position.distance_to(player.global_position)

	# Face the player
	sprite.flip_h = player.global_position.x < global_position.x

	if dist < MIN_DIST:
		# Too close — back away
		var dir = (global_position - player.global_position).normalized()
		velocity = velocity.lerp(dir * speed, delta * 12.0)
		if sprite.animation != "shoot":
			sprite.play("run")
	elif dist <= PREFERRED_DIST:
		# Sweet spot — stop and shoot
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		attack_timer -= delta
		if attack_timer <= 0.0 and sprite.animation != "shoot":
			attack_timer = attack_cooldown
			_shoot()
		elif sprite.animation != "shoot":
			sprite.play("idle")
	else:
		# Too far — approach
		var dir = _get_move_direction()
		var target_vel = dir * speed if dir.length() > 0.1 else Vector2.ZERO
		velocity = velocity.lerp(target_vel, delta * 12.0)
		if velocity.length() > 5.0 and sprite.animation != "shoot":
			sprite.play("run")
		elif sprite.animation != "shoot":
			sprite.play("idle")

func _shoot() -> void:
	if player == null:
		return
	sprite.play("shoot")
	var proj = PROJECTILE_SCENE.instantiate()
	get_parent().add_child(proj)
	proj.global_position = global_position
	proj.direction = (player.global_position - global_position).normalized()
	proj.damage    = attack_damage

func _on_animation_finished() -> void:
	if sprite.animation == "shoot":
		sprite.play("idle")
