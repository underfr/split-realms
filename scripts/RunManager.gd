extends Node

signal choices_ready(choices: Array)
signal room_completed
signal player_damaged(amount: int)
signal boss_died
signal map_updated

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var current_seed: int = 0
var pending_seed: int = 0

var current_room_type: GameData.RoomType = GameData.RoomType.COMBAT
var room_history: Array = []
var room_number: int = 0
var player_hp: int = 100
var player_max_hp: int = 100
var player_gold: int = 0
var attack_bonus: int = 0
var speed_bonus: int = 0
var poison_chance: int = 0
var slow_chance: int = 0
var enemies_killed: int = 0
var damage_dealt: int = 0
var shop_purchases_this_run: int = 0
var boss_room_no_damage: bool = false

# Per-run tracking for achievements
var skills_used_this_run: int = 0
var gold_earned_this_run: int = 0
var events_completed_this_run: int = 0
var elite_kills_this_run: int = 0
var statuses_applied_this_run: Array = []
var poison_applied_this_run: int = 0
var was_at_5hp_or_less: bool = false
var debuffs_received_this_run: int = 0
var boss_low_hp_kill: bool = false  # player had ≤10 HP when boss died

# Per-room tracking
var room_damage_taken: int = 0

# Relic state
var aegis_active: bool = false
var immortal_spirit_used: bool = false
var second_wind_triggered: bool = false
var endurance_bonus: int = 0

# Personnage et competence selectionnes
var selected_character: String = "warrior"
var selected_skill: String = ""

# Difficulte
var difficulty_mult: float = 1.0
var difficulty_label: String = "Normal"

# Mode sans fin
var endless_mode: bool = false
var bosses_defeated: int = 0

# Defis de run
var challenge_type: String = ""
var challenge_active: bool = false
var challenge_failed: bool = false
var run_start_time: float = 0.0

# Pack de depart
var selected_starter: String = "none"

# Resurrection
var has_revive: bool = false
var revive_used: bool = false

# Effets temporaires
var active_debuffs: Array = []
var active_buffs: Array = []
var active_relics: Array = []

const ROOMS_TO_WIN: int = 10
const SHOP_GUARANTEE_INTERVAL: int = 4

# ── Carte du Donjon pre-generee ───────────────────────────────────────────────
# Chaque noeud : { type, row, col, connections: Array[int], visited, reachable, current }
const MAP_ROW_SIZES: Array = [1, 3, 2, 3, 2, 3, 2, 3, 2, 1]  # 10 rangees, boss en dernier

const ROOM_MODIFIERS: Array = [
	{"id": "none",     "label": "",                       "icon": ""},
	{"id": "enraged",  "label": "⚡ Enragee",              "icon": "⚡", "desc": "Ennemis +20% degats"},
	{"id": "blessed",  "label": "✨ Benie",                "icon": "✨", "desc": "+15 HP en entrant"},
	{"id": "cursed",   "label": "💀 Maudite",              "icon": "💀", "desc": "-20 HP en entrant"},
	{"id": "echo",     "label": "🌀 Echo",                 "icon": "🌀", "desc": "Doublement relique"},
]

var map_data: Array = []       # map_data[row][col] = Dictionary
var map_player_row: int = 0
var map_player_col: int = 0

func start_run(seed_value: int = 0) -> void:
	if seed_value == 0:
		rng.randomize()
		current_seed = rng.seed
	else:
		current_seed = seed_value
		rng.seed = current_seed
	room_history.clear()
	active_debuffs.clear()
	active_buffs.clear()
	active_relics.clear()
	room_number = 0
	enemies_killed = 0
	challenge_failed = false
	run_start_time = Time.get_ticks_msec() / 1000.0
	damage_dealt = 0
	shop_purchases_this_run = 0
	boss_room_no_damage = false
	bosses_defeated = 0
	revive_used = false
	has_revive = SaveData.get_upgrade_level("revive") > 0
	skills_used_this_run = 0
	gold_earned_this_run = 0
	events_completed_this_run = 0
	elite_kills_this_run = 0
	statuses_applied_this_run = []
	poison_applied_this_run = 0
	was_at_5hp_or_less = false
	debuffs_received_this_run = 0
	boss_low_hp_kill = false
	room_damage_taken = 0
	aegis_active = false
	immortal_spirit_used = false
	second_wind_triggered = false
	endurance_bonus = 0

	player_max_hp = 100 + SaveData.get_upgrade_level("hp") * 20 \
		+ (25 if SaveData.get_upgrade_level("heal") > 0 else 0)
	attack_bonus  = SaveData.get_upgrade_level("attack") * 8
	speed_bonus   = SaveData.get_upgrade_level("speed") * 40
	player_gold   = SaveData.get_upgrade_level("gold") * 20
	poison_chance = SaveData.get_upgrade_level("poison_up") * 25
	slow_chance   = SaveData.get_upgrade_level("slow_start") * 20

	# Bonus de prestige (cumulatifs)
	var p: int = SaveData.prestige_level
	player_max_hp += p * SaveData.PRESTIGE_HP_PER_LEVEL
	attack_bonus  += p * SaveData.PRESTIGE_ATTACK_PER_LEVEL
	speed_bonus   += p * SaveData.PRESTIGE_SPEED_PER_LEVEL
	player_gold   += p * SaveData.PRESTIGE_GOLD_PER_LEVEL

	player_hp = player_max_hp

	# Ensure a default skill is set
	if selected_skill.is_empty():
		_set_default_skill()

	if SaveData.get_upgrade_level("relic_start") > 0:
		var r: Dictionary = get_random_relic()
		if not r.is_empty():
			add_relic(r["id"])

	# Pack de depart
	_apply_starter(selected_starter)

	# Reliques de prestige (paliers P3/P6/P10)
	for _i: int in SaveData.get_prestige_bonus_relics():
		var pr: Dictionary = get_random_relic()
		if not pr.is_empty():
			add_relic(pr["id"])

	_generate_run_map()
	current_room_type = GameData.RoomType.COMBAT

func _apply_starter(starter_id: String) -> void:
	match starter_id:
		"assassin":
			add_relic("glass_cannon")
		"fortress":
			add_relic("turtle_shell")
			player_max_hp += 150
			player_hp = player_max_hp
			speed_bonus = maxi(0, speed_bonus - 40)
		"alchemist":
			add_relic("ancient_tome")
			add_relic("poison_fangs")
			poison_chance += 30

func check_challenge_fail(reason: String) -> void:
	if not challenge_active or challenge_failed:
		return
	match challenge_type:
		"no_shop":
			if reason == "shop_entered":
				challenge_failed = true
		"no_relic":
			if reason == "relic_picked":
				challenge_failed = true

func is_challenge_success(won: bool) -> bool:
	if not challenge_active or challenge_failed or not won:
		return false
	match challenge_type:
		"full_hp":
			return float(player_hp) / float(maxi(1, player_max_hp)) >= 0.75
		"max_hp":
			return player_max_hp >= 250
		"boss_fast":
			return boss_room_no_damage  # repurposed: no damage in boss room
		_:
			return true

func get_challenge_reward() -> int:
	if not challenge_active:
		return 0
	for c: Dictionary in GameData.CHALLENGES:
		if c["id"] == challenge_type:
			return c["reward"]
	return 0

func get_run_duration() -> float:
	return (Time.get_ticks_msec() / 1000.0) - run_start_time

func _set_default_skill() -> void:
	for c: Dictionary in GameData.CHARACTERS:
		if c["id"] == selected_character:
			if not c["skills"].is_empty():
				selected_skill = c["skills"][0]["id"]
			return

# ---------- player damage ----------

func take_player_damage(amount: int) -> void:
	# Dodge (upgrade)
	if SaveData.get_upgrade_level("dodge") > 0 and rng.randi_range(0, 99) < 10:
		return
	# Aegis blocks first hit
	if aegis_active:
		aegis_active = false
		return
	# Guardian relic: 10% block
	if has_relic("guardian_relic") and rng.randi_range(0, 99) < 10:
		return
	# Phantom: 15% dodge
	if has_relic("phantom") and rng.randi_range(0, 99) < 15:
		return
	# Mirror: 20% reflect
	if has_relic("mirror") and rng.randi_range(0, 99) < 20:
		_reflect_damage(amount)
		return

	# Demon pact: +50% damage received
	if has_relic("demon_pact"):
		amount = int(amount * 1.5)

	# Curse crown: +60% damage received
	if has_relic("cursed_crown"):
		amount = int(amount * 1.6)

	# Reductions
	if has_relic("stoneskin"):
		amount = int(amount * 0.85)
	if has_relic("turtle_shell"):
		amount = int(amount * 0.6)
	if has_relic("blessed_armor") and (current_room_type == GameData.RoomType.ELITE or current_room_type == GameData.RoomType.BOSS):
		amount = int(amount * 0.6)
	if has_relic("gold_shield"):
		amount = maxi(1, amount - 3)
	amount = maxi(1, amount - SaveData.get_upgrade_level("armor") * 2)

	# Thorns: deal 8 to all nearby enemies
	if has_relic("thorns_relic"):
		_deal_thorns_damage(8)

	# Martyr: +5 HP when hit
	if has_relic("martyr"):
		player_hp = mini(player_hp + 5, player_max_hp)

	var prev_hp: int = player_hp
	player_hp -= amount
	player_hp = max(0, player_hp)

	# Immortal spirit: survive fatal hit at 1 HP (once per room)
	if player_hp <= 0 and not immortal_spirit_used and has_relic("immortal_spirit"):
		player_hp = 1
		immortal_spirit_used = true

	# Second wind: once per run, heal 30 HP when first dropping ≤ 15
	if player_hp <= 15 and prev_hp > 15 and not second_wind_triggered and has_relic("second_wind"):
		player_hp = mini(player_hp + 30, player_max_hp)
		second_wind_triggered = true

	room_damage_taken += amount
	player_damaged.emit(amount)

	if player_hp <= 5:
		was_at_5hp_or_less = true

	if current_room_type == GameData.RoomType.BOSS:
		boss_room_no_damage = false

func _reflect_damage(amount: int) -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies") if get_tree() else []
	for e in enemies:
		if e.has_method("take_damage"):
			e.take_damage(amount, Vector2.ZERO)

func _deal_thorns_damage(dmg: int) -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies") if get_tree() else []
	for e in enemies:
		if e.has_method("take_damage") and e.has_method("get"):
			var epos = e.get("global_position")
			if epos != null:
				var player_nodes: Array = get_tree().get_nodes_in_group("player") if get_tree() else []
				if not player_nodes.is_empty():
					var ppos = player_nodes[0].global_position
					if ppos.distance_to(epos) <= 80.0:
						e.take_damage(dmg, Vector2.ZERO)

# ---------- debuffs ----------

func add_debuff(type: String, value: int, rooms: int, label: String) -> void:
	active_debuffs.append({"type":type,"value":value,"rooms_left":rooms,"label":label})
	debuffs_received_this_run += 1
	if type == "maxhp":
		player_max_hp = max(1, player_max_hp + value)
		player_hp = min(player_hp, player_max_hp)

func get_attack_modifier() -> int:
	var total: int = 0
	for d: Dictionary in active_debuffs:
		if d["type"] == "attack": total += d["value"]
	return total

func get_speed_modifier() -> int:
	var total: int = 0
	for d: Dictionary in active_debuffs:
		if d["type"] == "speed": total += d["value"]
	return total

func _tick_debuffs() -> void:
	var to_remove: Array = []
	for d: Dictionary in active_debuffs:
		d["rooms_left"] -= 1
		if d["rooms_left"] <= 0: to_remove.append(d)
	for d: Dictionary in to_remove:
		if d["type"] == "maxhp":
			player_max_hp -= d["value"]
			player_max_hp = max(1, player_max_hp)
			player_hp = min(player_hp, player_max_hp)
		active_debuffs.erase(d)

# ---------- buffs ----------

func add_buff(type: String, value: int, rooms: int, label: String) -> void:
	if has_relic("temporal_crystal"):
		rooms += 1
	active_buffs.append({"type":type,"value":value,"rooms_left":rooms,"label":label})
	if type == "maxhp":
		player_max_hp += value
		player_hp = mini(player_hp + value, player_max_hp)

func get_buff_attack_modifier() -> int:
	var total: int = 0
	for b: Dictionary in active_buffs:
		if b["type"] == "attack": total += b["value"]
	return total

func get_buff_speed_modifier() -> int:
	var total: int = 0
	for b: Dictionary in active_buffs:
		if b["type"] == "speed": total += b["value"]
	return total

func _tick_buffs() -> void:
	var to_remove: Array = []
	for b: Dictionary in active_buffs:
		b["rooms_left"] -= 1
		if b["rooms_left"] <= 0: to_remove.append(b)
	for b: Dictionary in to_remove:
		if b["type"] == "maxhp":
			player_max_hp = max(1, player_max_hp - b["value"])
			player_hp = min(player_hp, player_max_hp)
		active_buffs.erase(b)

# ---------- reliques ----------

func has_relic(id: String) -> bool:
	return id in active_relics

func add_relic(id: String) -> void:
	if has_relic(id): return
	active_relics.append(id)
	check_challenge_fail("relic_picked")
	# Immediate on-add effects
	match id:
		"glass_cannon":
			attack_bonus += 35
			player_max_hp = max(1, player_max_hp - 25)
			player_hp = min(player_hp, player_max_hp)
		"swift_boots":
			speed_bonus += 60
		"turtle_shell":
			speed_bonus -= 40
		"blessing_relic":
			attack_bonus += int(attack_bonus * 0.1) + 3
			speed_bonus  += int(speed_bonus * 0.1) + 20
			player_max_hp += int(player_max_hp * 0.1)
			player_hp = min(player_hp + int(player_max_hp * 0.1), player_max_hp)
		"relic_collector":
			var bonus_hp: int = (active_relics.size() - 1) * 5
			player_max_hp += bonus_hp
			player_hp = mini(player_hp + bonus_hp, player_max_hp)
		"omega_heart":
			player_max_hp = int(player_max_hp * 2.0)
			player_hp = mini(player_hp, player_max_hp)
		"cursed_crown":
			attack_bonus += int(attack_bonus * 0.6) + 20
		"pathfinder":
			speed_bonus += 30
	# If relic_collector already owned, also give +5 for this new relic
	if has_relic("relic_collector") and id != "relic_collector":
		player_max_hp += 5
		player_hp = mini(player_hp + 5, player_max_hp)

func relic_on_kill() -> void:
	if has_relic("vampire"):
		player_hp = mini(player_hp + 3, player_max_hp)
	if has_relic("lucky_coin"):
		player_gold += 2
		gold_earned_this_run += 2
	if has_relic("fortune"):
		player_gold += 4
		gold_earned_this_run += 4
	if has_relic("endurance_relic") and endurance_bonus < 30:
		endurance_bonus += 1
		player_max_hp += 1
		player_hp = mini(player_hp, player_max_hp)
	if has_relic("soul_link"):
		# 5% max HP heal — placeholder flat 5 since we don't have enemy max HP here
		player_hp = mini(player_hp + 3, player_max_hp)
	if has_relic("gambler_spirit"):
		var roll: int = rng.randi_range(0, 99)
		if roll < 40:
			player_gold += 2; gold_earned_this_run += 2
		elif roll < 60:
			player_gold = maxi(0, player_gold - 1)
	if has_relic("chaos_gem"):
		_apply_chaos_effect()
	if has_relic("knife_fan"):
		_knife_fan_effect()
	if has_relic("omega_stone") and not active_relics.is_empty():
		_omega_stone_effect()
	if has_relic("multiplier_relic"):
		player_gold += 3
		gold_earned_this_run += 3

func _apply_chaos_effect() -> void:
	match rng.randi_range(0, 4):
		0: player_hp = mini(player_hp + 5, player_max_hp)
		1: attack_bonus += 2
		2: player_gold += 3; gold_earned_this_run += 3
		3: player_hp = maxi(1, player_hp - 3)
		4: add_buff("speed", 20, 1, "Chaos (+20 vitesse)")

func _knife_fan_effect() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies") if get_tree() else []
	for e in enemies:
		if e.has_method("take_damage"):
			e.take_damage(5, Vector2.ZERO)

func _omega_stone_effect() -> void:
	var copyable: Array = []
	for rid: String in active_relics:
		if rid in ["vampire", "lucky_coin", "fortune", "endurance_relic", "soul_link", "gambler_spirit", "chaos_gem"]:
			copyable.append(rid)
	if copyable.is_empty():
		return
	match copyable[rng.randi() % copyable.size()]:
		"vampire":
			player_hp = mini(player_hp + 3, player_max_hp)
		"lucky_coin":
			player_gold += 5; gold_earned_this_run += 5
		"fortune":
			player_gold += 10; gold_earned_this_run += 10
		"endurance_relic":
			if endurance_bonus < 30:
				endurance_bonus += 1
				player_max_hp += 1
		"soul_link":
			player_hp = mini(player_hp + 3, player_max_hp)
		"gambler_spirit":
			var roll: int = rng.randi_range(0, 99)
			if roll < 40: player_gold += 2; gold_earned_this_run += 2
			elif roll < 60: player_gold = maxi(0, player_gold - 1)
		"chaos_gem":
			_apply_chaos_effect()

func get_current_room_modifier() -> String:
	if map_player_row < map_data.size() and map_player_col < map_data[map_player_row].size():
		return map_data[map_player_row][map_player_col].get("modifier", "none")
	return "none"

func relic_on_room_start() -> void:
	room_damage_taken = 0
	immortal_spirit_used = false
	# Modificateur de salle
	match get_current_room_modifier():
		"blessed":
			player_hp = mini(player_hp + 15, player_max_hp)
		"cursed":
			player_hp = maxi(1, player_hp - 20)
		"echo":
			# Doublement relique : copie l'effet on_room_start d'une relique aleatoire
			if not active_relics.is_empty():
				var rid: String = active_relics[rng.randi() % active_relics.size()]
				match rid:
					"regen":
						if player_hp < int(player_max_hp * 0.8):
							player_hp = mini(player_hp + 8, player_max_hp)
					"iron_will":
						if player_hp <= 25:
							player_hp = mini(player_hp + 20, player_max_hp)
					"holy_barrier":
						player_hp = mini(player_hp + 15, player_max_hp)
	# Aegis
	if has_relic("aegis"):
		aegis_active = true
	# Regen effects
	if has_relic("regen") and player_hp < int(player_max_hp * 0.8):
		player_hp = mini(player_hp + 8, player_max_hp)
	if has_relic("iron_will") and player_hp <= 25:
		player_hp = mini(player_hp + 20, player_max_hp)
	if has_relic("regeneration_relic"):
		player_hp = mini(player_hp + 3, player_max_hp)
	if has_relic("holy_barrier"):
		player_hp = mini(player_hp + 15, player_max_hp)
	if has_relic("resilience_relic"):
		player_max_hp += 5
		player_hp = mini(player_hp + 5, player_max_hp)
	if has_relic("sacrifice_relic"):
		player_hp = maxi(1, player_hp - 20)
		player_gold += 18; gold_earned_this_run += 18
	if has_relic("ancient_tome"):
		_apply_ancient_tome_buff()
	if has_relic("hoarder_spirit"):
		var bonus: int = active_relics.size()
		player_gold += bonus; gold_earned_this_run += bonus
	# Regen buff ticks
	for b: Dictionary in active_buffs:
		if b["type"] == "regen":
			player_hp = mini(player_hp + b["value"], player_max_hp)
	# Regen passive upgrade
	var regen_up: int = SaveData.get_upgrade_level("regen_passive")
	if regen_up > 0:
		player_hp = mini(player_hp + regen_up * 5, player_max_hp)
	# Alchemist: convert excess gold (>60) to HP
	if has_relic("alchemist_relic") and player_gold > 40:
		var excess: int = player_gold - 40
		player_gold = 40
		player_hp = mini(player_hp + int(excess * 0.25), player_max_hp)

func _apply_ancient_tome_buff() -> void:
	match rng.randi_range(0, 3):
		0: add_buff("attack", 10, 2, "Tome ancien (+10 degats)")
		1: add_buff("speed",  30, 2, "Tome ancien (+30 vitesse)")
		2: player_hp = mini(player_hp + 15, player_max_hp)
		3: player_gold += 10; gold_earned_this_run += 10

func get_relic_attack_bonus() -> int:
	var bonus: int = 0
	if has_relic("fury"):
		bonus += mini(enemies_killed * 3, 30)
	if has_relic("relic_resonance"):
		bonus += active_relics.size() * 3
	if has_relic("rampage_relic"):
		bonus += bosses_defeated * 5
	if has_relic("last_stand") and player_hp < int(player_max_hp * 0.25):
		bonus += attack_bonus + 20
	if has_relic("sniper_relic") and player_hp == player_max_hp:
		bonus += int((attack_bonus + 20) * 0.4)
	if has_relic("berserker_relic"):
		var missing_pct: float = 1.0 - float(player_hp) / float(player_max_hp)
		bonus += int(missing_pct * 10) * 5  # +5 per 10% missing HP
	if has_relic("demon_pact"):
		bonus += attack_bonus + 30  # roughly ×2 (adds same again)
	if has_relic("blood_price"):
		bonus += attack_bonus + 25  # roughly ×2
	return bonus

func get_random_relic() -> Dictionary:
	var available: Array = []
	for r: Dictionary in GameData.RELICS:
		if not has_relic(r["id"]):
			available.append(r)
	if available.is_empty(): return {}
	return available[rng.randi() % available.size()]

func on_elite_killed() -> void:
	elite_kills_this_run += 1
	if has_relic("soul_reaper"):
		attack_bonus += 2
	if has_relic("headhunter"):
		pass  # handled in Player._calc_damage via is_elite flag

# ---------- run flow ----------

func complete_room() -> void:
	room_history.append(current_room_type)
	if current_room_type == GameData.RoomType.SHOP:
		check_challenge_fail("shop_entered")
	room_number += 1

	# Marquer le noeud courant comme visite
	_map_mark_visited(map_player_row, map_player_col)

	var next_boss_at: int = ROOMS_TO_WIN - 1
	if endless_mode:
		next_boss_at = (bosses_defeated + 1) * ROOMS_TO_WIN - 1

	if room_number == next_boss_at:
		boss_room_no_damage = true
		current_room_type = GameData.RoomType.BOSS
		_map_advance_to_boss()
		_tick_debuffs()
		_tick_buffs()
		room_completed.emit()
		return

	if not endless_mode and room_number >= ROOMS_TO_WIN:
		return

	# En mode sans fin, la fin d'un cycle boss est geree par Main.gd (_trigger_victory)
	if endless_mode and room_number % ROOMS_TO_WIN == 0:
		return

	# Reveler la prochaine rangee via la carte (avant tick pour que pathfinder_temp fonctionne)
	_map_reveal_next_row()
	map_updated.emit()
	_tick_debuffs()
	_tick_buffs()

func begin_endless_next_cycle() -> void:
	_generate_run_map()
	current_room_type = map_data[0][0]["type"]
	room_completed.emit()

func on_boss_defeated() -> void:
	bosses_defeated += 1
	boss_died.emit()

# Appele par MapUI quand le joueur clique sur un noeud
func select_map_node(row: int, col: int) -> void:
	if row < map_data.size() and col < map_data[row].size():
		# Effacer reachable sur toute la rangee (les non-choisis ne doivent plus etre cliquables)
		for node: Dictionary in map_data[row]:
			node["reachable"] = false
		map_player_row = row
		map_player_col = col
		map_data[row][col]["current"]   = true
		current_room_type = map_data[row][col]["type"]
	room_completed.emit()

# Retrocompatibilite (ChoiceUI ou fallback)
func select_room(room_type: GameData.RoomType) -> void:
	var next_row: int = map_player_row + 1
	if next_row < map_data.size():
		for col: int in map_data[next_row].size():
			var node: Dictionary = map_data[next_row][col]
			if node.get("reachable", false) and node["type"] == room_type:
				select_map_node(next_row, col)
				return
	current_room_type = room_type
	room_completed.emit()

# ── Helpers carte ─────────────────────────────────────────────────────────────

func _map_mark_visited(row: int, col: int) -> void:
	if row < map_data.size() and col < map_data[row].size():
		map_data[row][col]["visited"]   = true
		map_data[row][col]["current"]   = false
		map_data[row][col]["reachable"] = false

func _map_advance_to_boss() -> void:
	var boss_row: int = MAP_ROW_SIZES.size() - 1
	if boss_row < map_data.size():
		map_player_row = boss_row
		map_player_col = 0
		map_data[boss_row][0]["current"] = true

func _map_reveal_next_row() -> void:
	var next_row: int = map_player_row + 1
	if next_row >= map_data.size():
		return
	for node: Dictionary in map_data[next_row]:
		node["reachable"] = false
	var connections: Array = map_data[map_player_row][map_player_col].get("connections", [])
	for col: int in connections:
		if col < map_data[next_row].size():
			map_data[next_row][col]["reachable"] = true
	# Pathfinder : un choix de plus
	var extra: bool = has_relic("pathfinder")
	for b: Dictionary in active_buffs:
		if b["type"] == "pathfinder_temp":
			extra = true
			break
	if extra:
		for col: int in map_data[next_row].size():
			if not map_data[next_row][col]["reachable"]:
				map_data[next_row][col]["reachable"] = true
				break

# ---------- generation ----------

func _get_current_weights() -> Dictionary:
	if room_number < 3:   return GameData.ROOM_WEIGHTS_EARLY
	elif room_number < 7: return GameData.ROOM_WEIGHTS_MID
	else:                 return GameData.ROOM_WEIGHTS_LATE

func _rooms_since_last_shop() -> int:
	for i: int in range(room_history.size() - 1, -1, -1):
		if room_history[i] == GameData.RoomType.SHOP:
			return room_history.size() - 1 - i
	return room_history.size()


func _weighted_random() -> GameData.RoomType:
	var weights: Dictionary = _get_current_weights()
	var total: int = 0
	for w: int in weights.values(): total += w
	if total == 0: return GameData.RoomType.COMBAT
	var roll: int = rng.randi() % total
	var cumulative: int = 0
	for type: GameData.RoomType in weights:
		cumulative += weights[type]
		if roll < cumulative: return type
	return GameData.RoomType.COMBAT

# ── Generation de la carte du donjon ──────────────────────────────────────────

func _generate_run_map() -> void:
	map_data.clear()
	map_player_row = 0
	map_player_col = 0
	for r: int in MAP_ROW_SIZES.size():
		var row: Array = []
		for c: int in MAP_ROW_SIZES[r]:
			row.append({
				"type":       _pick_map_node_type(r),
				"row":        r,
				"col":        c,
				"connections": [],
				"visited":    false,
				"reachable":  false,
				"current":    false,
				"modifier":   _pick_modifier(r),
			})
		map_data.append(row)
	_generate_map_connections()
	_apply_map_shop_guarantee()
	map_data[0][0]["current"]   = true
	map_data[0][0]["reachable"] = true

func _pick_modifier(r: int) -> String:
	if r == 0 or r == MAP_ROW_SIZES.size() - 1:
		return "none"
	var roll: int = rng.randi_range(0, 99)
	if roll < 15:
		return ROOM_MODIFIERS[1 + rng.randi_range(0, ROOM_MODIFIERS.size() - 2)]["id"]
	return "none"

func _pick_map_node_type(r: int) -> GameData.RoomType:
	if r == 0:
		return GameData.RoomType.COMBAT
	if r == MAP_ROW_SIZES.size() - 1:
		return GameData.RoomType.BOSS
	var weights: Dictionary
	if r < 3:   weights = GameData.ROOM_WEIGHTS_EARLY
	elif r < 7: weights = GameData.ROOM_WEIGHTS_MID
	else:        weights = GameData.ROOM_WEIGHTS_LATE
	var total: int = 0
	for w: int in weights.values(): total += w
	if total == 0: return GameData.RoomType.COMBAT
	var roll: int = rng.randi() % total
	var cumulative: int = 0
	for type: GameData.RoomType in weights:
		cumulative += weights[type]
		if roll < cumulative: return type
	return GameData.RoomType.COMBAT

func _generate_map_connections() -> void:
	for r: int in MAP_ROW_SIZES.size() - 1:
		var curr_count: int = MAP_ROW_SIZES[r]
		var next_count: int = MAP_ROW_SIZES[r + 1]
		for c: int in curr_count:
			var norm: float = float(c) / float(maxi(1, curr_count - 1)) if curr_count > 1 else 0.5
			var target: int = clampi(int(round(norm * float(next_count - 1))), 0, next_count - 1)
			var connections: Array = [target]
			if rng.randf() < 0.35:
				var extra: int = clampi(target + (1 if rng.randf() < 0.5 else -1), 0, next_count - 1)
				if extra != target:
					connections.append(extra)
			connections.sort()
			map_data[r][c]["connections"] = connections
		# S'assurer que chaque noeud de la prochaine rangee est atteignable
		var covered: Array = []
		for c: int in curr_count:
			for nc: int in map_data[r][c]["connections"]:
				if not (nc in covered):
					covered.append(nc)
		for c: int in next_count:
			if not (c in covered):
				var closest_c: int = 0
				var best: int = 999
				for cc: int in curr_count:
					if abs(cc - c) < best:
						best = abs(cc - c)
						closest_c = cc
				if not (c in map_data[r][closest_c]["connections"]):
					map_data[r][closest_c]["connections"].append(c)
					map_data[r][closest_c]["connections"].sort()

func _apply_map_shop_guarantee() -> void:
	# Garantir au moins un SHOP parmi les rangees intermediaires
	var has_shop: bool = false
	for r: int in range(1, MAP_ROW_SIZES.size() - 1):
		for node: Dictionary in map_data[r]:
			if node["type"] == GameData.RoomType.SHOP:
				has_shop = true
				break
		if has_shop:
			break
	if not has_shop:
		# Forcer un SHOP sur un noeud aleatoire d'une rangee intermediaire non-boss
		var mid_row: int = rng.randi_range(2, MAP_ROW_SIZES.size() - 3)
		var mid_col: int = rng.randi_range(0, map_data[mid_row].size() - 1)
		map_data[mid_row][mid_col]["type"] = GameData.RoomType.SHOP
