extends "res://scripts/BaseEnemy.gd"

const HEAL_RANGE   = 120.0
const HEAL_AMOUNT  = 20
const HEAL_COOLDOWN = 3.5

var heal_timer: float = 0.0
var _is_healing: bool = false

func _setup_stats() -> void:
	base_speed      = 65.0
	attack_range    = 42.0
	attack_damage   = 12
	attack_cooldown = 1.6
	max_hp          = 65
	die_color       = Color(0.9, 0.6, 0.2, 0.0)

func _setup_animations() -> void:
	var frames = SpriteFrames.new()
	var base   = "res://assets/sprites/Units/Red Units/Monk/"

	var idle_tex = load(base + "Idle.png")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	for i in int(idle_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = idle_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("idle", a)

	var run_tex = load(base + "Run.png")
	frames.add_animation("run")
	frames.set_animation_speed("run", 10.0)
	frames.set_animation_loop("run", true)
	for i in int(run_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = run_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("run", a)

	var heal_tex = load(base + "Heal.png")
	frames.add_animation("heal")
	frames.set_animation_speed("heal", 12.0)
	frames.set_animation_loop("heal", false)
	for i in int(heal_tex.get_width() / 192):
		var a = AtlasTexture.new()
		a.atlas = heal_tex; a.region = Rect2(i * 192, 0, 192, 192)
		frames.add_frame("heal", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(0.4, 0.4)
	sprite.animation_finished.connect(_on_monk_animation_finished)

func _do_behavior(delta: float) -> void:
	if is_attacking or _is_healing:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		return

	heal_timer -= delta

	var heal_target = _find_heal_target()
	if heal_target != null and heal_timer <= 0.0:
		var dist_to_target = global_position.distance_to(heal_target.global_position)
		if dist_to_target <= HEAL_RANGE:
			_do_heal(heal_target)
			return
		else:
			var dir = (heal_target.global_position - global_position).normalized()
			velocity = velocity.lerp(dir * base_speed, delta * 12.0)
			if velocity.length() > 5.0:
				sprite.flip_h = velocity.x < 0
				sprite.play("run")
			return

	# Fall back to default melee behavior
	super._do_behavior(delta)

func _find_heal_target() -> Node:
	var best: Node = null
	var best_missing = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.is_dying:
			continue
		var missing = e.max_hp - e.hp
		if missing > best_missing:
			best_missing = missing
			best = e
	return best if best_missing > 5 else null

func _do_heal(target: Node) -> void:
	heal_timer = HEAL_COOLDOWN
	_is_healing = true
	sprite.flip_h = target.global_position.x < global_position.x
	sprite.play("heal")
	target.hp = mini(target.hp + HEAL_AMOUNT, target.max_hp)
	target.hp_bar.value = target.hp
	_spawn_heal_number(target)

func _spawn_heal_number(target: Node) -> void:
	var label = Label.new()
	label.text = "+%d" % HEAL_AMOUNT
	label.add_theme_font_size_override("font_size", 23)
	label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	label.z_index = 20
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(label)
	label.global_position = target.global_position + Vector2(randf_range(-12.0, 12.0), -48.0)
	var tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 52.0, 0.75)
	tween.tween_property(label, "modulate:a", 0.0, 0.75)
	tween.chain().tween_callback(label.queue_free)

func _on_monk_animation_finished() -> void:
	if sprite.animation == "heal":
		_is_healing = false
		sprite.play("idle")
	elif sprite.animation == "attack":
		is_attacking = false
		sprite.play("idle")
