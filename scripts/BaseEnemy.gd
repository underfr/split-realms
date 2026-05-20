extends CharacterBody2D

signal died

const TILE_SIZE: int = GameData.TILE_SIZE

# Override in _setup_stats()
var base_speed:      float = 60.0
var attack_range:    float = 40.0
var attack_damage:   int   = 10
var attack_cooldown: float = 1.5
var max_hp:          int   = 50
var die_color: Color = Color(1, 0.2, 0.2, 0.0)

var hp: int
var attack_timer: float = 0.0
var player: CharacterBody2D = null
var astar: AStarGrid2D = null
var knockback_velocity: Vector2 = Vector2.ZERO
var is_dying: bool = false

var nav_path: PackedVector2Array = PackedVector2Array()
var path_index: int  = 0
var path_timer: float = 0.0
var _has_direct_los: bool = false
var _stuck_timer: float   = 0.0
var _last_pos: Vector2    = Vector2.ZERO

var active_statuses: Dictionary = {}
var is_attacking: bool = false

const PERSONAL_SPACE: float = 18.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hp_bar: ProgressBar      = $HPBar

func _ready() -> void:
	z_index = 3
	_setup_stats()
	hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value     = max_hp
	_setup_animations()
	sprite.play("idle")
	path_timer = RunManager.rng.randf_range(0.0, 0.25)

func _setup_stats() -> void:
	pass

# Appele par Room.gd apres add_child() pour scaler les stats selon la progression
func apply_difficulty(room_num: int, mult: float = 1.0) -> void:
	var diff_scale: float = (1.0 + room_num * 0.20) * mult
	max_hp = int(max_hp * diff_scale)
	attack_damage = int(attack_damage * diff_scale)
	hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value = max_hp

func _setup_animations() -> void:
	pass

# ---------- physics ----------

func _physics_process(delta: float) -> void:
	if is_dying:
		return

	_process_statuses(delta)

	if knockback_velocity.length() > 1.0:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, delta * 10.0)
		velocity = knockback_velocity
		move_and_slide()
		return

	if player == null:
		return

	if GameData.Status.STUN in active_statuses:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		move_and_slide()
		return

	path_timer -= delta
	if path_timer <= 0.0:
		path_timer = 0.18
		_update_path()
		_has_direct_los = _has_los(global_position, player.global_position)

	# Detection de blocage : impulsion d'echappement si l'ennemi ne bouge pas
	_stuck_timer += delta
	if _stuck_timer >= 0.45:
		_stuck_timer = 0.0
		if global_position.distance_squared_to(_last_pos) < 64.0:
			_escape_stuck()
		_last_pos = global_position

	_do_behavior(delta)
	move_and_slide()

# Override for custom AI (Archer, etc.)
func _do_behavior(delta: float) -> void:
	if is_attacking:
		velocity = velocity.lerp(Vector2.ZERO, delta * 25.0)
		return

	var speed = base_speed * (0.4 if GameData.Status.SLOW in active_statuses else 1.0)
	var dist  = global_position.distance_to(player.global_position)

	velocity += _get_separation().limit_length(base_speed * 0.4) * delta * 14.0

	if dist < PERSONAL_SPACE:
		# Trop proche — reculer pour garder une distance de frappe
		var push = (global_position - player.global_position).normalized()
		velocity = velocity.lerp(push * speed, delta * 14.0)
		sprite.play("idle")
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_timer = attack_cooldown
			_attack_player()
	elif dist <= attack_range:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		sprite.play("idle")
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_timer = attack_cooldown
			_attack_player()
	else:
		var dir = _get_move_direction()
		var target_vel = dir * speed if dir.length() > 0.1 else Vector2.ZERO
		velocity = velocity.lerp(target_vel, delta * 12.0)
		if velocity.length() > 5.0:
			sprite.flip_h = velocity.x < 0
			sprite.play("run")
		else:
			sprite.play("idle")

func _get_separation() -> Vector2:
	var force = Vector2.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.is_dying:
			continue
		var to_self: Vector2 = global_position - e.global_position
		var d_sq: float = to_self.length_squared()
		if d_sq < 28.0 * 28.0 and d_sq > 0.25:
			var d: float = sqrt(d_sq)
			force += (to_self / d) * (28.0 - d)
	return force

func _attack_player() -> void:
	RunManager.take_player_damage(attack_damage)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack"):
		is_attacking = true
		sprite.play("attack")

func _on_attack_animation_finished() -> void:
	if sprite.animation == "attack":
		is_attacking = false
		sprite.play("idle")

# ---------- status effects ----------

func apply_status(status: int, duration: float) -> void:
	if is_dying:
		return
	if RunManager.has_relic("enchanter_relic"):
		duration *= 2.0
	if status in active_statuses:
		active_statuses[status].timer = max(active_statuses[status].timer, duration)
	else:
		var data: Dictionary = {"timer": duration}
		if status == GameData.Status.POISON:
			data["tick_timer"] = 1.0
		active_statuses[status] = data

func _process_statuses(delta: float) -> void:
	var to_remove: Array = []
	for status in active_statuses:
		active_statuses[status].timer -= delta
		if status == GameData.Status.POISON:
			active_statuses[status].tick_timer -= delta
			if active_statuses[status].tick_timer <= 0.0:
				active_statuses[status].tick_timer = 1.0
				take_damage(maxi(3, int(max_hp * 0.02)))
				if is_dying:
					return
		if active_statuses[status].timer <= 0.0:
			to_remove.append(status)
	for s in to_remove:
		active_statuses.erase(s)
	_update_status_color()

func _update_status_color() -> void:
	if active_statuses.is_empty():
		modulate = Color.WHITE
	elif GameData.Status.STUN in active_statuses:
		modulate = GameData.STATUS_COLORS[GameData.Status.STUN]
	elif GameData.Status.SLOW in active_statuses:
		modulate = GameData.STATUS_COLORS[GameData.Status.SLOW]
	elif GameData.Status.POISON in active_statuses:
		modulate = GameData.STATUS_COLORS[GameData.Status.POISON]

func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if is_dying:
		return
	hp -= amount
	hp_bar.value       = hp
	knockback_velocity = knockback
	_spawn_damage_number(amount)
	_spawn_hit_particles()
	AudioManager.play_sfx("sfx_enemy_hit")
	if hp <= 0:
		_die()
	else:
		_flash_hit()

func _flash_hit() -> void:
	modulate = Color(1.4, 1.4, 1.4)
	var orig_scale = sprite.scale
	var tween = create_tween().set_parallel(true)
	tween.tween_property(sprite, "scale", orig_scale * 1.18, 0.06)
	tween.chain().tween_property(sprite, "scale", orig_scale, 0.1)
	get_tree().create_timer(0.08).timeout.connect(func():
		if not is_dying:
			_update_status_color()
	)

func _spawn_damage_number(amount: int) -> void:
	var label = Label.new()
	label.text = "-%d" % amount
	label.add_theme_font_size_override("font_size", 23)
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.15))
	label.z_index = 20
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(label)
	label.global_position = global_position + Vector2(randf_range(-12.0, 12.0), -48.0)
	var tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 52.0, 0.75)
	tween.tween_property(label, "modulate:a", 0.0, 0.75)
	tween.chain().tween_callback(label.queue_free)

func _spawn_hit_particles() -> void:
	if not get_parent():
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.amount              = 8
	p.lifetime            = 0.35
	p.one_shot            = true
	p.explosiveness       = 0.95
	p.emission_shape      = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.direction           = Vector2(0.0, -1.0)
	p.spread              = 180.0
	p.gravity             = Vector2(0.0, 250.0)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.scale_amount_min    = 3.0
	p.scale_amount_max    = 6.0
	var col: Color
	if GameData.Status.POISON in active_statuses:
		col = Color(0.3, 1.0, 0.3)
	elif GameData.Status.SLOW in active_statuses:
		col = Color(0.3, 0.5, 1.0)
	elif GameData.Status.STUN in active_statuses:
		col = Color(1.0, 1.0, 0.2)
	else:
		col = Color(1.0, 0.88, 0.2)
	p.color = col
	p.z_index = 15
	get_parent().add_child(p)
	p.global_position = global_position
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _die() -> void:
	is_dying = true
	set_physics_process(false)
	died.emit()
	AudioManager.play_sfx("sfx_enemy_die")
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", die_color, 0.3)
	tween.parallel().tween_property(sprite, "scale", Vector2(0.0, 0.0), 0.3)
	tween.tween_callback(queue_free)

# ---------- pathfinding ----------

func _escape_stuck() -> void:
	# Pousse vers le centre de la tuile courante pour sortir du coin
	var tile_center: Vector2 = Vector2(
		floor(global_position.x / TILE_SIZE) * TILE_SIZE + TILE_SIZE * 0.5,
		floor(global_position.y / TILE_SIZE) * TILE_SIZE + TILE_SIZE * 0.5
	)
	var to_center: Vector2 = (tile_center - global_position)
	# Ajoute une impulsion aleatoire perpendiculaire pour decoin
	var angle: float = RunManager.rng.randf_range(0.0, TAU)
	var kick: Vector2 = Vector2(cos(angle), sin(angle)) * base_speed * 0.7
	velocity = to_center.normalized() * base_speed + kick
	path_timer = 0.0

func _update_path() -> void:
	if astar == null or player == null:
		return
	var grid_max = Vector2i(astar.region.end.x - 1, astar.region.end.y - 1)
	var from = _world_to_tile(global_position).clamp(Vector2i(0, 0), grid_max)
	var to   = _world_to_tile(player.global_position).clamp(Vector2i(0, 0), grid_max)
	if astar.is_point_solid(from):
		return
	if astar.is_point_solid(to):
		to = _nearest_walkable(to)
	var raw  = astar.get_point_path(from, to)
	nav_path  = _smooth_path(raw)
	path_index = 0

func _get_move_direction() -> Vector2:
	if _has_direct_los and player:
		return (player.global_position - global_position).normalized()
	while path_index < nav_path.size() \
			and global_position.distance_to(nav_path[path_index]) < 20.0:
		path_index += 1
	if path_index < nav_path.size():
		return (nav_path[path_index] - global_position).normalized()
	if player:
		return (player.global_position - global_position).normalized()
	return Vector2.ZERO

func _smooth_path(raw: PackedVector2Array) -> PackedVector2Array:
	if raw.size() <= 2:
		return raw
	var result = PackedVector2Array()
	result.append(raw[0])
	var anchor = 0
	while anchor < raw.size() - 1:
		var furthest = anchor + 1
		for j in range(anchor + 2, raw.size()):
			if _has_los(raw[anchor], raw[j]):
				furthest = j
		result.append(raw[furthest])
		anchor = furthest
	return result

func _has_los(from_world: Vector2, to_world: Vector2) -> bool:
	if astar == null:
		return false
	var x  = _world_to_tile(from_world).x
	var y  = _world_to_tile(from_world).y
	var tx = _world_to_tile(to_world).x
	var ty = _world_to_tile(to_world).y
	var dx = abs(tx - x)
	var dy = abs(ty - y)
	var sx = 1 if tx > x else -1
	var sy = 1 if ty > y else -1
	var err = dx - dy
	while true:
		if astar.is_in_boundsv(Vector2i(x, y)) and astar.is_point_solid(Vector2i(x, y)):
			return false
		if x == tx and y == ty:
			return true
		var e2 = err * 2
		if e2 > -dy:
			err -= dy
			x   += sx
		if e2 < dx:
			err += dx
			y   += sy
	return true

func _world_to_tile(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / TILE_SIZE), int(pos.y / TILE_SIZE))

func _nearest_walkable(tile: Vector2i) -> Vector2i:
	for off in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(-1,1), Vector2i(1,-1), Vector2i(-1,-1)]:
		var n: Vector2i = tile + off
		if astar.is_in_boundsv(n) and not astar.is_point_solid(n):
			return n
	return tile
