extends CharacterBody2D

const PROJECTILE_SCENE = preload("res://scenes/player/PlayerProjectile.tscn")

var BASE_SPEED: float    = 200.0
var BASE_ATTACK: int     = 25
var ATTACK_RANGE: float  = 60.0
var ATTACK_COOLDOWN: float = 0.5
var SKILL_COOLDOWN: float  = 8.0
var _char_id: String     = "warrior"

var attack_timer: float = 0.0
var skill_timer: float  = 0.0
var displayed_skill_cooldown: float = 8.0
var is_attacking: bool  = false
var _consecutive_hits: int = 0
var _battle_fury_active: bool = false
var combo_count: int = 0
var is_dashing: bool    = false
var _dash_timer: float  = 0.0
var _invincible: bool   = false
var facing_dir: Vector2 = Vector2.RIGHT

var _shake_timer: float = 0.0
const _SHAKE_DURATION: float  = 0.22
const _SHAKE_INTENSITY: float = 5.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D         = $Camera2D

func _ready() -> void:
	add_to_group("player")
	z_index = 3
	_load_character()
	sprite.play("idle")
	sprite.animation_finished.connect(_on_animation_finished)
	RunManager.player_damaged.connect(_on_player_damaged)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var ev_space: InputEventKey = InputEventKey.new()
		ev_space.keycode = KEY_SPACE
		InputMap.action_add_event("attack", ev_space)
		var ev_enter: InputEventKey = InputEventKey.new()
		ev_enter.keycode = KEY_ENTER
		InputMap.action_add_event("attack", ev_enter)
	if not InputMap.has_action("skill"):
		InputMap.add_action("skill")
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_Q
		InputMap.action_add_event("skill", ev)

func _load_character() -> void:
	_char_id = RunManager.selected_character
	var char_data: Dictionary = {}
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == _char_id:
			char_data = c
			break
	if char_data.is_empty():
		char_data = GameData.CHARACTERS[0]

	BASE_SPEED      = float(char_data["base_speed"])
	BASE_ATTACK     = int(char_data["base_attack"])
	ATTACK_RANGE    = float(char_data["attack_range"])
	ATTACK_COOLDOWN = float(char_data["attack_cooldown"])
	# Cooldown par defaut = premier skill du personnage, sinon 8s
	var default_cd: float = 8.0
	var skills_arr: Array = char_data.get("skills", [])
	if not skills_arr.is_empty():
		default_cd = float(skills_arr[0]["cooldown"])
	SKILL_COOLDOWN = default_cd
	# Skill cooldown upgrade
	SKILL_COOLDOWN *= maxf(0.3, 1.0 - SaveData.get_upgrade_level("skill_cd") * 0.15)

	_setup_animations(char_data)

func _setup_animations(char_data: Dictionary) -> void:
	var folder: String = char_data["sprite_folder"]
	var prefix: String = char_data["sprite_prefix"]
	var w: int         = char_data["sprite_width"]
	var sc: float      = char_data["sprite_scale"]
	var frame_counts: Dictionary = char_data["sprite_frames"]

	var frames: SpriteFrames = SpriteFrames.new()

	var warrior_base: String = "res://assets/sprites/Units/Blue Units/Warrior/"
	var idle_tex: Texture2D = null
	var anim_files: Dictionary = char_data.get("sprite_anim_files", {})
	var attack_fps: float = char_data.get("sprite_attack_fps", 12.0)

	for anim: String in ["idle", "run", "attack"]:
		var path: String = ""
		if anim in anim_files:
			path = folder + anim_files[anim]
		else:
			var suffix: String = ""
			match anim:
				"idle":   suffix = "_Idle.png"
				"run":    suffix = "_Run.png"
				"attack": suffix = char_data.get("sprite_attack_suffix", "_Attack1.png")
			path = folder + prefix + suffix

		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		elif anim != "idle" and idle_tex != null:
			tex = idle_tex
		else:
			var fb: String = warrior_base + "Warrior_Idle.png"
			if ResourceLoader.exists(fb):
				tex = load(fb)

		if anim == "idle" and tex != null:
			idle_tex = tex

		frames.add_animation(anim)
		if tex == null:
			continue
		var count: int = frame_counts.get(anim, 4)
		var fps: float = attack_fps if anim == "attack" else 10.0
		frames.set_animation_speed(anim, fps)
		frames.set_animation_loop(anim, anim != "attack")
		for i: int in count:
			var a: AtlasTexture = AtlasTexture.new()
			a.atlas  = tex
			a.region = Rect2(i * w, 0, w, w)
			frames.add_frame(anim, a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(sc, sc)

func _on_player_damaged(_amount: int) -> void:
	if _invincible: return
	_shake_timer = _SHAKE_DURATION
	modulate = Color(1.4, 0.3, 0.3)
	get_tree().create_timer(0.15).timeout.connect(func(): modulate = Color.WHITE)
	AudioManager.play_sfx("sfx_player_hit")
	_consecutive_hits = 0
	_battle_fury_active = false
	combo_count = 0

func _physics_process(delta: float) -> void:
	attack_timer -= delta
	skill_timer  = maxf(0.0, skill_timer - delta)

	if _shake_timer > 0.0:
		_shake_timer -= delta
		if SaveData.screen_shake_enabled:
			camera.offset = Vector2(randf_range(-_SHAKE_INTENSITY, _SHAKE_INTENSITY),
					randf_range(-_SHAKE_INTENSITY, _SHAKE_INTENSITY))
		if _shake_timer <= 0.0:
			camera.offset = Vector2.ZERO

	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_invincible = false
			is_dashing  = false

	if Input.is_action_just_pressed("skill") and skill_timer <= 0.0:
		_use_skill()
		return

	if Input.is_action_just_pressed("attack") and attack_timer <= 0.0:
		_attack()
		return

	if is_attacking or is_dashing:
		velocity = velocity.lerp(Vector2.ZERO, delta * 20.0)
		move_and_slide()
		return

	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var eff_speed: float = _get_effective_speed()
	velocity = direction * eff_speed
	move_and_slide()

	if direction.length() > 0:
		facing_dir = direction.normalized()
		sprite.play("run")
	else:
		sprite.play("idle")
	if direction.x < 0:  sprite.flip_h = true
	elif direction.x > 0: sprite.flip_h = false

func _get_effective_speed() -> float:
	var spd: float = BASE_SPEED + RunManager.speed_bonus + RunManager.get_speed_modifier() + RunManager.get_buff_speed_modifier()
	if RunManager.has_relic("adrenaline") and RunManager.player_hp < int(RunManager.player_max_hp * 0.5):
		spd *= 1.5
	if RunManager.has_relic("turtle_shell"):
		spd = minf(spd, 160.0)  # hard cap when wearing shell
	return maxf(60.0, spd)

# ── Attaque ──────────────────────────────────────────────────────────────────

func _attack() -> void:
	is_attacking = true
	attack_timer = _get_attack_cooldown()
	sprite.play("attack")
	AudioManager.play_sfx("sfx_player_attack")

	# Blood price: -2 HP per attack
	if RunManager.has_relic("blood_price"):
		RunManager.player_hp = maxi(1, RunManager.player_hp - 2)

	match _char_id:
		"archer": _attack_archer()
		"mage":   _attack_mage()
		_:        _attack_melee()

func _get_attack_cooldown() -> float:
	var cd: float = ATTACK_COOLDOWN
	if RunManager.has_relic("haste_relic"): cd *= 0.8
	return cd

func _attack_melee() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	var hit_primary: bool = false
	for enemy in enemies:
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() <= ATTACK_RANGE and to_enemy.normalized().dot(facing_dir) >= -0.1:
			_deal_damage(enemy, to_enemy.normalized() * 180.0)
			hit_primary = true
	if hit_primary and RunManager.has_relic("cleave_relic"):
		for enemy in enemies:
			var dist: float = global_position.distance_to(enemy.global_position)
			if dist <= ATTACK_RANGE * 1.3:
				var to_e: Vector2 = enemy.global_position - global_position
				if to_e.normalized().dot(facing_dir) < -0.1:
					_deal_damage(enemy, to_e.normalized() * 120.0)

func _attack_archer() -> void:
	var proj: Area2D = PROJECTILE_SCENE.instantiate()
	proj.direction = facing_dir
	proj.damage    = BASE_ATTACK
	get_parent().add_child(proj)
	proj.global_position = global_position + facing_dir * 24.0
	if SaveData.get_upgrade_level("multi_hit") > 0 and RunManager.rng.randi_range(0,99) < 10:
		var proj2: Area2D = PROJECTILE_SCENE.instantiate()
		proj2.direction = facing_dir.rotated(deg_to_rad(12))
		proj2.damage    = BASE_ATTACK
		get_parent().add_child(proj2)
		proj2.global_position = global_position + facing_dir * 24.0

func _attack_mage() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= ATTACK_RANGE:
			_deal_damage(enemy, (enemy.global_position - global_position).normalized() * 120.0)
	_spawn_mage_ring()

func _spawn_mage_ring() -> void:
	_spawn_color_ring(ATTACK_RANGE, Color(0.4, 0.2, 1.0, 0.35), 0.3)

func _deal_damage(enemy: Node, knockback: Vector2) -> void:
	var dmg: int = _calc_damage(enemy)
	enemy.take_damage(dmg, knockback)
	RunManager.damage_dealt += dmg
	_on_damage_dealt(dmg)
	_try_apply_status(enemy)
	# Double frappe relique
	if RunManager.has_relic("double_strike") and RunManager.rng.randi_range(0, 99) < 25:
		enemy.take_damage(dmg, Vector2.ZERO)
		RunManager.damage_dealt += dmg
		_on_damage_dealt(dmg)
	# Maitre d'armes upgrade
	if SaveData.get_upgrade_level("multi_hit") > 0 and RunManager.rng.randi_range(0, 99) < 10:
		enemy.take_damage(dmg, Vector2.ZERO)
		RunManager.damage_dealt += dmg
		_on_damage_dealt(dmg)
	# Lifesteal: 8% of damage → HP
	if RunManager.has_relic("lifesteal"):
		var heal: int = maxi(1, int(dmg * 0.08))
		RunManager.player_hp = mini(RunManager.player_hp + heal, RunManager.player_max_hp)
	# Lifedrain: 5% chance de voler 10 HP
	if RunManager.has_relic("lifedrain") and RunManager.rng.randi_range(0, 99) < 5:
		if enemy.has_method("take_damage"):
			enemy.take_damage(10, Vector2.ZERO)
		RunManager.player_hp = mini(RunManager.player_hp + 10, RunManager.player_max_hp)
	# Chain strike: 20% chance de toucher un ennemi proche (50% degats)
	if RunManager.has_relic("chain_strike") and RunManager.rng.randi_range(0, 99) < 20:
		var nearby: Array = get_tree().get_nodes_in_group("enemies")
		for other in nearby:
			if other != enemy and global_position.distance_to(other.global_position) <= 50.0:
				other.take_damage(maxi(1, dmg / 2), (other.global_position - global_position).normalized() * 80.0)
				RunManager.damage_dealt += maxi(1, dmg / 2)
				break
	# Bleeding edge: applique poison 3s (saignement)
	if RunManager.has_relic("bleeding_edge"):
		if enemy.has_method("apply_status"):
			enemy.apply_status(GameData.Status.POISON, 3.0)
	# Volatile relic: 5% explosion AoE 80px ×1.5 degats
	if RunManager.has_relic("volatile_relic") and RunManager.rng.randi_range(0, 99) < 5:
		var explosion_dmg: int = maxi(1, int(dmg * 1.5))
		var all_enemies: Array = get_tree().get_nodes_in_group("enemies")
		for e in all_enemies:
			if global_position.distance_to(e.global_position) <= 80.0:
				e.take_damage(explosion_dmg, Vector2.ZERO)
				RunManager.damage_dealt += explosion_dmg
		_spawn_color_ring(80.0, Color(1.0, 0.5, 0.0, 0.6), 0.35)
	# Battle fury: compteur de hits consecutifs
	_consecutive_hits += 1
	if _consecutive_hits >= 5 and not _battle_fury_active:
		_battle_fury_active = true
	# Systeme de combo melee
	if _char_id != "archer":
		combo_count += 1
		_show_combo_feedback()

func _on_damage_dealt(_dmg: int) -> void:
	# Deep pockets upgrade: 10% of damage dealt → gold
	if SaveData.get_upgrade_level("deep_pockets") > 0 and RunManager.rng.randi_range(0,99) < 10:
		RunManager.player_gold += 1
		RunManager.gold_earned_this_run += 1

func _calc_damage(enemy: Node) -> int:
	var is_elite_or_boss: bool = (RunManager.current_room_type == GameData.RoomType.ELITE
			or RunManager.current_room_type == GameData.RoomType.BOSS)
	var base: int = BASE_ATTACK + RunManager.attack_bonus + RunManager.get_attack_modifier() \
					+ RunManager.get_relic_attack_bonus() + RunManager.get_buff_attack_modifier()
	# Boss/elite bonus upgrade
	if is_elite_or_boss:
		base += SaveData.get_upgrade_level("boss_slayer_up") * 15
	# Headhunter relic: +20 vs elites/boss
	if RunManager.has_relic("headhunter") and is_elite_or_boss:
		base += 20
	# Eclipse: +30% in rooms with 5+ enemies
	if RunManager.has_relic("eclipse") and get_tree().get_nodes_in_group("enemies").size() >= 5:
		base = int(base * 1.3)
	# Battle fury: +40% apres 5 hits consecutifs sans degats recus
	if _battle_fury_active:
		base = int(base * 1.4)
	# Combo melee: +25% des ×5 coups
	if _char_id != "archer":
		base = int(base * _get_combo_damage_bonus())
	# Colossus fist: +25% HP max ennemi (max 40)
	if RunManager.has_relic("colossus_fist") and enemy != null and enemy.has_method("get"):
		var e_max: int = enemy.get("max_hp") if enemy.get("max_hp") != null else 0
		base += mini(40, int(e_max * 0.25))
	# Critique
	if SaveData.get_upgrade_level("crit") > 0:
		if RunManager.rng.randi_range(0, 99) < SaveData.get_upgrade_level("crit") * 10:
			var mult: float = 2.5 if SaveData.get_upgrade_level("crit_power") > 0 else 2.0
			base = int(base * mult)
	# Bourreau: ×3 si ennemi < 20% HP
	if RunManager.has_relic("executioner") and enemy.has_method("get"):
		var e_hp: int = enemy.get("hp") if enemy.get("hp") != null else 999
		var e_max: int = enemy.get("max_hp") if enemy.get("max_hp") != null else 999
		if e_max > 0 and float(e_hp) / float(e_max) < 0.2:
			base *= 3
	# Vorpal edge: 3% instakill
	if RunManager.has_relic("vorpal_edge") and not is_elite_or_boss:
		if RunManager.rng.randi_range(0, 99) < 3 and enemy.has_method("get"):
			var e_hp: int = enemy.get("hp") if enemy.get("hp") != null else 1
			return maxi(1, e_hp)  # deal exactly current HP → kill
	return maxi(1, base)

func _try_apply_status(enemy: Node) -> void:
	if not enemy.has_method("apply_status"): return
	var roll: int = RunManager.rng.randi_range(0, 99)
	# Frost blade relic: 20% slow
	var extra_slow: int = 20 if RunManager.has_relic("frost_blade") else 0
	# Poison fangs relic: 25% poison
	var extra_poison: int = 25 if RunManager.has_relic("poison_fangs") else 0
	# Fire spirit relic: 15% burn (= poison)
	var extra_burn: int = 15 if RunManager.has_relic("fire_spirit") else 0

	var p_chance: int = RunManager.poison_chance + extra_poison + extra_burn
	var s_chance: int = RunManager.slow_chance + extra_slow

	if p_chance > 0 and roll < p_chance:
		enemy.apply_status(GameData.Status.POISON, 4.0)
		if not (GameData.Status.POISON in RunManager.statuses_applied_this_run):
			RunManager.statuses_applied_this_run.append(GameData.Status.POISON)
		RunManager.poison_applied_this_run += 1
	elif s_chance > 0 and roll < p_chance + s_chance:
		enemy.apply_status(GameData.Status.SLOW, 3.0)
		if not (GameData.Status.SLOW in RunManager.statuses_applied_this_run):
			RunManager.statuses_applied_this_run.append(GameData.Status.SLOW)

# ── Competence active ────────────────────────────────────────────────────────

func _use_skill() -> void:
	skill_timer = _get_skill_cooldown()
	displayed_skill_cooldown = skill_timer
	RunManager.skills_used_this_run += 1
	AudioManager.play_sfx("sfx_button")
	# Battle bond: +5 HP per skill use
	if RunManager.has_relic("battle_bond"):
		RunManager.player_hp = mini(RunManager.player_hp + 5, RunManager.player_max_hp)
	_dispatch_skill()
	# Echo relic: 25% chance to activate twice
	if RunManager.has_relic("echo_relic") and RunManager.rng.randi_range(0, 99) < 25:
		_dispatch_skill()

func _get_skill_cooldown() -> float:
	# Look up per-skill cooldown
	var cd: float = SKILL_COOLDOWN
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == _char_id:
			for s: Dictionary in c["skills"]:
				if s["id"] == RunManager.selected_skill:
					cd = float(s["cooldown"])
					break
			break
	cd *= maxf(0.3, 1.0 - SaveData.get_upgrade_level("skill_cd") * 0.15)
	if RunManager.has_relic("time_keeper"): cd *= 0.7
	return maxf(1.0, cd)

func _dispatch_skill() -> void:
	match RunManager.selected_skill:
		"warrior_charge":    _skill_warrior_charge()
		"warrior_warcry":    _skill_warrior_warcry()
		"warrior_whirlwind": _skill_warrior_whirlwind()
		"archer_volley":     _skill_archer_volley()
		"archer_pierce":     _skill_archer_pierce()
		"archer_rain":       _skill_archer_rain()
		"mage_nova":         _skill_mage_nova()
		"mage_bolt":         _skill_mage_bolt()
		"mage_freeze":       _skill_mage_freeze()
		"tank_bash":         _skill_tank_bash()
		"tank_divine":       _skill_tank_divine()
		"tank_provoke":      _skill_tank_provoke()
		_:
			# Fallback to character default
			match _char_id:
				"warrior": _skill_warrior_charge()
				"archer":  _skill_archer_volley()
				"mage":    _skill_mage_nova()
				"tank":    _skill_tank_bash()

# ── Warrior skills ────────────────────────────────────────────────────────────

func _skill_warrior_charge() -> void:
	is_dashing  = true
	_invincible = true
	_dash_timer = 0.3
	velocity    = facing_dir * 700.0

func _skill_warrior_warcry() -> void:
	RunManager.add_buff("attack", 30, 2, "Cri de guerre (+30 degats)")
	_spawn_flash(Color(1.0, 0.8, 0.2, 0.4))

func _skill_warrior_whirlwind() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= 90.0:
			_deal_damage(enemy, (enemy.global_position - global_position).normalized() * 250.0)
	_spawn_color_ring(90.0, Color(1.0, 0.6, 0.1, 0.45), 0.4)

# ── Archer skills ─────────────────────────────────────────────────────────────

func _skill_archer_volley() -> void:
	for angle: float in [-20.0, 0.0, 20.0]:
		var proj: Area2D = PROJECTILE_SCENE.instantiate()
		proj.direction = facing_dir.rotated(deg_to_rad(angle))
		proj.damage    = BASE_ATTACK
		get_parent().add_child(proj)
		proj.global_position = global_position + proj.direction * 20.0

func _skill_archer_pierce() -> void:
	var proj: Area2D = PROJECTILE_SCENE.instantiate()
	proj.direction = facing_dir
	proj.damage    = BASE_ATTACK
	proj.piercing  = true
	get_parent().add_child(proj)
	proj.global_position = global_position + facing_dir * 24.0

func _skill_archer_rain() -> void:
	for i: int in 8:
		var proj: Area2D = PROJECTILE_SCENE.instantiate()
		proj.direction = Vector2.RIGHT.rotated(deg_to_rad(i * 45.0))
		proj.damage    = int(BASE_ATTACK * 0.7)
		get_parent().add_child(proj)
		proj.global_position = global_position

# ── Mage skills ───────────────────────────────────────────────────────────────

func _skill_mage_nova() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= ATTACK_RANGE * 1.6:
			_deal_damage(enemy, (enemy.global_position - global_position).normalized() * 300.0)
	_spawn_nova_ring()

func _skill_mage_bolt() -> void:
	var proj: Area2D = PROJECTILE_SCENE.instantiate()
	proj.direction = facing_dir
	proj.damage    = BASE_ATTACK * 3
	proj.speed     = 600.0
	get_parent().add_child(proj)
	proj.global_position = global_position + facing_dir * 24.0

func _skill_mage_freeze() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= ATTACK_RANGE * 1.4:
			if enemy.has_method("apply_status"):
				enemy.apply_status(GameData.Status.STUN, 2.0)
				if not (GameData.Status.STUN in RunManager.statuses_applied_this_run):
					RunManager.statuses_applied_this_run.append(GameData.Status.STUN)
	_spawn_flash(Color(0.4, 0.8, 1.0, 0.4))

# ── Tank skills ───────────────────────────────────────────────────────────────

func _skill_tank_bash() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= 80.0:
			if enemy.has_method("apply_status"):
				enemy.apply_status(GameData.Status.STUN, 1.5)
				if not (GameData.Status.STUN in RunManager.statuses_applied_this_run):
					RunManager.statuses_applied_this_run.append(GameData.Status.STUN)
			_deal_damage(enemy, (enemy.global_position - global_position).normalized() * 200.0)

func _skill_tank_divine() -> void:
	is_dashing  = true
	_invincible = true
	_dash_timer = 2.0
	RunManager.player_hp = mini(RunManager.player_hp + 20, RunManager.player_max_hp)
	_spawn_flash(Color(1.0, 1.0, 0.4, 0.5))

func _skill_tank_provoke() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	var nearby: int = 0
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= 150.0:
			nearby += 1
			if enemy.has_method("apply_status"):
				enemy.apply_status(GameData.Status.SLOW, 2.0)
	RunManager.player_hp = mini(RunManager.player_hp + nearby * 3, RunManager.player_max_hp)
	_spawn_flash(Color(1.0, 0.3, 0.3, 0.4))

# ── Visual helpers ────────────────────────────────────────────────────────────

func _spawn_nova_ring() -> void:
	var r: float = ATTACK_RANGE * 1.6
	var ring: ColorRect = ColorRect.new()
	ring.size = Vector2(r * 2, r * 2)
	ring.color = Color(0.6, 0.3, 1.0, 0.5)
	ring.z_index = 10
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(ring)
	ring.global_position = global_position - Vector2(r, r)
	var tween: Tween = ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(1.5, 1.5), 0.4)
	tween.tween_property(ring, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(ring.queue_free)

func _spawn_color_ring(radius: float, color: Color, duration: float) -> void:
	var ring: ColorRect = ColorRect.new()
	ring.size = Vector2(radius * 2, radius * 2)
	ring.color = color
	ring.z_index = 10
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(ring)
	ring.global_position = global_position - Vector2(radius, radius)
	var tween: Tween = ring.create_tween()
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.tween_callback(ring.queue_free)

func _spawn_flash(color: Color) -> void:
	_spawn_color_ring(100.0, color, 0.35)

func _on_animation_finished() -> void:
	if sprite.animation == "attack":
		is_attacking = false
		sprite.play("idle")

func _show_combo_feedback() -> void:
	if combo_count == 3:
		_spawn_combo_label("COMBO ×3", Color(1.0, 0.9, 0.3))
	elif combo_count == 5:
		_spawn_combo_label("COMBO ×5  +25%", Color(1.0, 0.6, 0.1))
		_spawn_color_ring(80.0, Color(1.0, 0.5, 0.0, 0.35), 0.4)
	elif combo_count >= 10 and combo_count % 5 == 0:
		_spawn_combo_label("COMBO ×%d  🔥" % combo_count, Color(1.0, 0.2, 0.0))
		_spawn_color_ring(100.0, Color(1.0, 0.2, 0.0, 0.5), 0.45)

func _get_combo_damage_bonus() -> float:
	if combo_count >= 5:
		return 1.25
	return 1.0

func _spawn_combo_label(text: String, col: Color) -> void:
	if not get_parent():
		return
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", col)
	lbl.z_index = 25
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(lbl)
	lbl.global_position = global_position + Vector2(-40.0, -80.0)
	var t: Tween = lbl.create_tween().set_parallel(true)
	t.tween_property(lbl, "global_position:y", lbl.global_position.y - 40.0, 0.8)
	t.tween_property(lbl, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(lbl.queue_free)

func play_death() -> void:
	set_physics_process(false)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate", Color(1.2, 0.1, 0.1, 0.0), 0.7) \
		.set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", sprite.scale * 0.3, 0.7) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation", deg_to_rad(90.0), 0.7) \
		.set_trans(Tween.TRANS_SINE)
	await tween.finished
