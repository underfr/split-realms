extends Area2D

const ARROW_TEX = preload("res://assets/sprites/Units/Red Units/Archer/Arrow.png")

var direction: Vector2 = Vector2.RIGHT
var damage: int = 18
var speed: float = 420.0
var piercing: bool = false
var _lifetime: float = 2.0
var _apply_status: bool = true
var _hit_enemies: Array = []

func _ready() -> void:
	rotation = direction.angle()
	collision_layer = 4
	collision_mask  = 3
	body_entered.connect(_on_body_entered)
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = ARROW_TEX
	spr.scale = Vector2(0.28, 0.28)
	add_child(spr)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body in _hit_enemies:
		return
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		_hit_enemies.append(body)
		var knockback: Vector2 = direction * 130.0
		var dmg: int = _get_final_damage(body)
		body.take_damage(dmg, knockback)
		RunManager.damage_dealt += dmg
		if RunManager.has_relic("lifesteal"):
			RunManager.player_hp = mini(RunManager.player_hp + maxi(1, int(dmg * 0.08)), RunManager.player_max_hp)
		if SaveData.get_upgrade_level("deep_pockets") > 0 and RunManager.rng.randi_range(0, 99) < 10:
			RunManager.player_gold += 1
			RunManager.gold_earned_this_run += 1
		if RunManager.has_relic("double_strike") and RunManager.rng.randi_range(0, 99) < 25:
			body.take_damage(dmg, Vector2.ZERO)
			RunManager.damage_dealt += dmg
		if _apply_status:
			_try_status(body)
		if not piercing:
			queue_free()
	elif body is StaticBody2D:
		queue_free()

func _get_final_damage(target: Node = null) -> int:
	var is_elite_or_boss: bool = (RunManager.current_room_type == GameData.RoomType.ELITE
			or RunManager.current_room_type == GameData.RoomType.BOSS)
	var base: int = damage + RunManager.attack_bonus + RunManager.get_attack_modifier() \
		+ RunManager.get_relic_attack_bonus() + RunManager.get_buff_attack_modifier()
	# Boss/elite bonus upgrade
	if is_elite_or_boss:
		base += SaveData.get_upgrade_level("boss_slayer_up") * 15
	# Headhunter relic: +20 vs elites/boss
	if RunManager.has_relic("headhunter") and is_elite_or_boss:
		base += 20
	# Eclipse: +30% dans les salles avec 5+ ennemis
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if RunManager.has_relic("eclipse") and tree != null \
			and tree.get_nodes_in_group("enemies").size() >= 5:
		base = int(base * 1.3)
	# Bourreau: ×3 si ennemi < 20% HP
	if target != null and RunManager.has_relic("executioner") and not is_elite_or_boss:
		var e_hp: int = target.get("hp") if target.get("hp") != null else 999
		var e_max: int = target.get("max_hp") if target.get("max_hp") != null else 999
		if e_max > 0 and float(e_hp) / float(e_max) < 0.2:
			base *= 3
	# Critique
	if SaveData.get_upgrade_level("crit") > 0:
		var crit_chance: int = SaveData.get_upgrade_level("crit") * 10
		if RunManager.rng.randi_range(0, 99) < crit_chance:
			var mult: float = 2.5 if SaveData.get_upgrade_level("crit_power") > 0 else 2.0
			base = int(base * mult)
	return maxi(1, base)

func _try_status(enemy: Node) -> void:
	if not enemy.has_method("apply_status"): return
	var roll: int = RunManager.rng.randi_range(0, 99)
	var extra_poison: int = 25 if RunManager.has_relic("poison_fangs") else 0
	var extra_slow: int   = 20 if RunManager.has_relic("frost_blade")  else 0
	var p_chance: int = RunManager.poison_chance + extra_poison
	var s_chance: int = RunManager.slow_chance   + extra_slow
	if p_chance > 0 and roll < p_chance:
		enemy.apply_status(GameData.Status.POISON, 4.0)
		if not (GameData.Status.POISON in RunManager.statuses_applied_this_run):
			RunManager.statuses_applied_this_run.append(GameData.Status.POISON)
		RunManager.poison_applied_this_run += 1
	elif s_chance > 0 and roll < p_chance + s_chance:
		enemy.apply_status(GameData.Status.SLOW, 3.0)
		if not (GameData.Status.SLOW in RunManager.statuses_applied_this_run):
			RunManager.statuses_applied_this_run.append(GameData.Status.SLOW)
