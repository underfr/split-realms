extends Node2D

signal room_finished
signal shop_requested
signal event_requested
signal elite_reward_requested
signal treasure_reward_requested

const ENEMY_SCENE        = preload("res://scenes/enemies/Enemy.tscn")
const ROGUE_SCENE        = preload("res://scenes/enemies/Rogue.tscn")
const ARCHER_SCENE       = preload("res://scenes/enemies/Archer.tscn")
const MONK_SCENE         = preload("res://scenes/enemies/Monk.tscn")
const LANCER_SCENE       = preload("res://scenes/enemies/Lancer.tscn")
const TANK_SCENE         = preload("res://scenes/enemies/Tank.tscn")
const DARK_ARCHER_SCENE  = preload("res://scenes/enemies/DarkArcher.tscn")
const GOLD_WARRIOR_SCENE = preload("res://scenes/enemies/GoldWarrior.tscn")
const GOLD_LANCER_SCENE  = preload("res://scenes/enemies/GoldLancer.tscn")
const ELITE_SCENE        = preload("res://scenes/enemies/EliteEnemy.tscn")
const BOSS_SCENE         = preload("res://scenes/enemies/BossEnemy.tscn")

const TILE_SIZE: int = GameData.TILE_SIZE

const DECO_BASE: String = "res://assets/sprites/2D Pixel Dungeon Asset Pack/items and trap_animation/"

const FLOOR_VARS = [
	Vector2i(6, 0),Vector2i(7, 0),Vector2i(8, 0),Vector2i(9, 0),
	Vector2i(6, 1),Vector2i(7, 1),Vector2i(8, 1),Vector2i(9, 1),
	Vector2i(6, 2),Vector2i(7, 2),Vector2i(8, 2),Vector2i(9, 2),
]

# Sprites de murs — remplis les coordonnees atlas de ton tileset.
# Laisser vide ([]) = pas de sprite pour cette direction.
# Chaque tuile est placee sur la case MUR adjacente (pas sur le sol).
const WALL_N_VARS: Array = [
	Vector2i(1, 0),Vector2i(2, 0),Vector2i(3, 0),Vector2i(4, 0)
]  # face nord  (case au-dessus du sol)
const WALL_S_VARS: Array = [
	Vector2i(1, 4),Vector2i(2, 4),Vector2i(3, 4),Vector2i(4, 4)
]               # face sud   (case en-dessous du sol)
const WALL_W_VARS: Array = [
	Vector2i(0, 2),Vector2i(0, 3)
]               # face ouest (case a gauche du sol)
const WALL_E_VARS: Array = [
	Vector2i(5, 2),Vector2i(5, 3)
]               # face est   (case a droite du sol)
# Coins exterieurs — places en diagonale sur la case mur du coin
const WALL_NW_VARS: Array = [
	Vector2i(0, 0)
]
const WALL_NE_VARS: Array = [
	Vector2i(5, 0)
]
const WALL_SW_VARS: Array = [
	Vector2i(0, 4)
]
const WALL_SE_VARS: Array = [
	Vector2i(5, 4)
]
# Coins interieurs (concaves) — sol sur deux faces perpendiculaires.
# NW et NE sont obtenus en retournant SW et SE verticalement (alternative_tile = 2).
const WALL_INNER_SW_VARS: Array = [
	Vector2i(5, 5)
]  # sol au N et a l'E  (coin rentrant bas-gauche)
const WALL_INNER_SE_VARS: Array = [
	Vector2i(4, 5)
]  # sol au N et a l'O  (coin rentrant bas-droite)

# Tuile de sortie — remplis les coordonnees atlas (laisser vide = ancien rectangle colore).
const EXIT_TILE_LOCKED: Array = [
	Vector2i(8, 3)
]  # tuile sortie verrouillee
const EXIT_TILE_OPEN:   Array = [
	Vector2i(9, 3)
]  # tuile sortie ouverte

const WALL_COLOR = Color(0.07, 0.06, 0.1, 1.0)

var room_type: GameData.RoomType = GameData.RoomType.COMBAT
var enemies_alive: int = 0
var is_locked: bool = false
var floor_cells: Array = []
var astar: AStarGrid2D = null
var _elite_spawn_pos: Vector2 = Vector2.ZERO
var _pending_enemies: Array = []

var grid_w: int = 40
var grid_h: int = 24

@onready var exit_zone:   Area2D       = $ExitZone
@onready var exit_visual: ColorRect    = $ExitZone/Visual
@onready var spawn_point: Marker2D     = $SpawnPoint
@onready var tilemap:     TileMapLayer = $TileMapLayer
var tilemap_deco: TileMapLayer = null
var tilemap_exit: TileMapLayer = null
var _exit_tile_pos: Vector2i   = Vector2i.ZERO
var _layout_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _deco_rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	tilemap_deco = TileMapLayer.new()
	tilemap_deco.tile_set = tilemap.tile_set
	tilemap_deco.z_index = 1
	add_child(tilemap_deco)

	tilemap_exit = TileMapLayer.new()
	tilemap_exit.tile_set = tilemap.tile_set
	tilemap_exit.z_index = 2
	add_child(tilemap_exit)

	if not EXIT_TILE_LOCKED.is_empty():
		exit_visual.visible = false

	exit_zone.collision_mask = 2
	exit_zone.monitoring = true
	exit_zone.body_entered.connect(_on_exit_body_entered)

func get_spawn_position() -> Vector2:
	return spawn_point.global_position

func get_bounds() -> Rect2:
	return Rect2(0, 0, grid_w * TILE_SIZE, grid_h * TILE_SIZE)

# ---------- lifecycle ----------

func setup(type: GameData.RoomType) -> void:
	room_type = type
	_generate_tilemap()
	match room_type:
		GameData.RoomType.COMBAT:
			_spawn_enemies()
		GameData.RoomType.SHOP:
			unlock_exit()
			shop_requested.emit()
		GameData.RoomType.EVENT:
			unlock_exit()
			event_requested.emit()
		GameData.RoomType.ELITE:
			_spawn_elite()
		GameData.RoomType.BOSS:
			_spawn_boss()
		GameData.RoomType.TREASURE:
			_spawn_treasure()
		_:
			unlock_exit()

# ---------- generation entry point ----------

func _generate_tilemap() -> void:
	match room_type:
		GameData.RoomType.SHOP, GameData.RoomType.EVENT, GameData.RoomType.TREASURE:
			grid_w = 18; grid_h = 12
			_generate_simple_room()
		GameData.RoomType.ELITE:
			grid_w = 28; grid_h = 18
			_generate_dungeon(4)
		GameData.RoomType.BOSS:
			grid_w = 48; grid_h = 28
			_generate_dungeon(6)
		_:
			grid_w = 40; grid_h = 24
			_generate_dungeon(7)

func _pick_source_id() -> int:
	return 9

# ---------- simple open room ----------

func _generate_simple_room() -> void:
	_layout_rng.seed = RunManager.rng.randi()
	_deco_rng.seed = RunManager.rng.randi()
	var grid: Array = []
	for y in grid_h:
		var row: Array = []
		for x in grid_w:
			row.append(x > 0 and x < grid_w - 1 and y > 0 and y < grid_h - 1)
		grid.append(row)

	spawn_point.position = _tile_to_world(Vector2i(2, int(grid_h * 0.5)))
	exit_zone.position   = _tile_to_world(Vector2i(int(grid_w * 0.5), int(grid_h * 0.5)))

	var source_id: int = _pick_source_id()
	_paint_tiles(grid, source_id)
	_build_wall_collision(grid)
	_place_exit_tile()
	_spawn_decorations_simple(grid)

# ---------- procedural dungeon ----------

func _generate_dungeon(room_count: int) -> void:
	_layout_rng.seed = RunManager.rng.randi()
	_deco_rng.seed = RunManager.rng.randi()
	var min_rw: int = 5; var max_rw: int = 9 if room_count > 4 else 7
	var min_rh: int = 4; var max_rh: int = 7 if room_count > 4 else 6

	var grid: Array = []
	for _y in grid_h:
		var row: Array = []
		for _x in grid_w:
			row.append(false)
		grid.append(row)

	var rooms: Array = []
	var attempts: int = 0
	while rooms.size() < room_count and attempts < 300:
		attempts += 1
		var rw: int = _layout_rng.randi_range(min_rw, max_rw)
		var rh: int = _layout_rng.randi_range(min_rh, max_rh)
		var rx: int = _layout_rng.randi_range(1, grid_w - rw - 1)
		var ry: int = _layout_rng.randi_range(1, grid_h - rh - 1)
		var candidate: Dictionary = {"x": rx, "y": ry, "w": rw, "h": rh}
		var ok: bool = true
		for existing: Dictionary in rooms:
			if _rooms_overlap(candidate, existing, 3):
				ok = false; break
		if ok:
			rooms.append(candidate)
			_carve_rect(grid, rx, ry, rw, rh)

	if rooms.is_empty():
		rooms.append({"x": 2, "y": 2, "w": 5, "h": 4})
		_carve_rect(grid, 2, 2, 5, 4)
	rooms.sort_custom(func(a: Dictionary, b: Dictionary): return a.x < b.x)
	for i: int in rooms.size() - 1:
		_carve_corridor(grid, _room_center(rooms[i]), _room_center(rooms[i + 1]))

	spawn_point.position = _tile_to_world(_room_center(rooms[0]))
	exit_zone.position   = _tile_to_world(_room_center(rooms[-1]))
	_elite_spawn_pos     = _tile_to_world(_room_center(rooms[int(rooms.size() * 0.5)]))

	_remove_thin_walls(grid)

	floor_cells.clear()
	for y: int in range(1, grid_h - 1):
		for x: int in range(1, grid_w - 1):
			if _is_safe_floor(grid, x, y) \
					and not _in_room(x, y, rooms[0]) \
					and not _in_room(x, y, rooms[-1]):
				floor_cells.append(_tile_to_world(Vector2i(x, y)))

	var source_id: int = _pick_source_id()
	_paint_tiles(grid, source_id)
	_build_wall_collision(grid)
	_build_astar(grid)
	_place_exit_tile()
	_spawn_decorations(grid, rooms)

# ---------- tile painting ----------

func _paint_tiles(grid: Array, source_id: int) -> void:
	tilemap.clear()
	tilemap_deco.clear()

	var bg: ColorRect = ColorRect.new()
	bg.color   = WALL_COLOR
	bg.size    = Vector2(grid_w * TILE_SIZE, grid_h * TILE_SIZE)
	bg.z_index = -1
	add_child(bg)

	# Teinte de fond par type de salle
	var tint: ColorRect = ColorRect.new()
	tint.size    = Vector2(grid_w * TILE_SIZE, grid_h * TILE_SIZE)
	tint.z_index = -1
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match room_type:
		GameData.RoomType.BOSS:     tint.color = Color(0.35, 0.0,  0.0,  0.12)
		GameData.RoomType.ELITE:    tint.color = Color(0.3,  0.0,  0.45, 0.10)
		GameData.RoomType.SHOP:     tint.color = Color(0.4,  0.35, 0.0,  0.08)
		GameData.RoomType.EVENT:    tint.color = Color(0.0,  0.2,  0.4,  0.08)
		GameData.RoomType.TREASURE: tint.color = Color(0.0,  0.4,  0.35, 0.10)
		_:                           tint.color = Color(0.0,  0.0,  0.0,  0.0)
	add_child(tint)

	# Sol
	for y: int in grid_h:
		for x: int in grid_w:
			if grid[y][x]:
				tilemap.set_cell(Vector2i(x, y), source_id, _pick_floor_tile())

	# Decoration des murs — un seul passage par case MUR pour eviter les conflits d'ecriture
	# quand deux cases de sol adjacentes veulent placer des tuiles differentes sur la meme case.
	for y: int in grid_h:
		for x: int in grid_w:
			if grid[y][x]:
				continue
			var fn: bool = y > 0           and grid[y - 1][x]  # sol au nord
			var fs: bool = y < grid_h - 1  and grid[y + 1][x]  # sol au sud
			var fw: bool = x > 0           and grid[y][x - 1]  # sol a l'ouest
			var fe: bool = x < grid_w - 1  and grid[y][x + 1]  # sol a l'est
			var ortho: int = int(fn) + int(fs) + int(fw) + int(fe)

			if ortho == 1:
				# Face cardinale simple
				if fs and not WALL_N_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_N_VARS))
				elif fn and not WALL_S_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_S_VARS))
				elif fe and not WALL_W_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_W_VARS))
				elif fw and not WALL_E_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_E_VARS))
			elif ortho == 0:
				# Coin exterieur — verifier les diagonales
				var fse: bool = y < grid_h - 1 and x < grid_w - 1 and grid[y + 1][x + 1]
				var fsw: bool = y < grid_h - 1 and x > 0           and grid[y + 1][x - 1]
				var fne: bool = y > 0           and x < grid_w - 1 and grid[y - 1][x + 1]
				var fnw: bool = y > 0           and x > 0           and grid[y - 1][x - 1]
				if fse and not WALL_NW_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_NW_VARS))
				elif fsw and not WALL_NE_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_NE_VARS))
				elif fne and not WALL_SW_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_SW_VARS))
				elif fnw and not WALL_SE_VARS.is_empty():
					tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_SE_VARS))
			else:
				# Coin interieur : sol sur deux faces perpendiculaires ou plus.
				# SW et SE ont des tuiles dediees. NW et NE tombent dans le fallback.
				var placed: bool = false
				if ortho == 2:
					if fn and fe and not WALL_INNER_SW_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_INNER_SW_VARS))
						placed = true
					elif fn and fw and not WALL_INNER_SE_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_INNER_SE_VARS))
						placed = true
				if not placed:
					# Fallback (3+ faces, ou coins interieurs sans tuile definie) : priorite N/S sur E/O
					if fs and not WALL_N_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_N_VARS))
					elif fn and not WALL_S_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_S_VARS))
					elif fe and not WALL_W_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_W_VARS))
					elif fw and not WALL_E_VARS.is_empty():
						tilemap_deco.set_cell(Vector2i(x, y), source_id, _pick_wall(WALL_E_VARS))


func _place_exit_tile() -> void:
	if EXIT_TILE_LOCKED.is_empty():
		return
	_exit_tile_pos = _world_to_tile(exit_zone.position)
	tilemap_exit.clear()
	tilemap_exit.set_cell(_exit_tile_pos, _pick_source_id(), EXIT_TILE_LOCKED[0])

func _pick_floor_tile() -> Vector2i:
	return FLOOR_VARS[_layout_rng.randi_range(0, FLOOR_VARS.size() - 1)]

func _pick_wall(variants: Array) -> Vector2i:
	return variants[_layout_rng.randi_range(0, variants.size() - 1)]

# ---------- generation helpers ----------

func _remove_thin_walls(grid: Array) -> void:
	# Supprime les murs-ponts de 1 tuile de large : une cellule mur qui a du sol
	# des deux cotes opposes (N+S ou E+O) est convertie en sol.
	# La boucle tourne jusqu'a stabilisation car chaque suppression peut en exposer d'autres.
	var changed: bool = true
	while changed:
		changed = false
		for y: int in range(1, grid_h - 1):
			for x: int in range(1, grid_w - 1):
				if grid[y][x]: continue
				var fn: bool = grid[y - 1][x]
				var fs: bool = grid[y + 1][x]
				var fw: bool = grid[y][x - 1]
				var fe: bool = grid[y][x + 1]
				if (fn and fs) or (fw and fe) or (int(fn) + int(fs) + int(fw) + int(fe) >= 3):
					grid[y][x] = true
					changed = true

func _carve_rect(grid: Array, rx: int, ry: int, rw: int, rh: int) -> void:
	for dy: int in rh:
		for dx: int in rw:
			grid[ry + dy][rx + dx] = true

func _carve_corridor(grid: Array, a: Vector2i, b: Vector2i) -> void:
	var x: int = a.x; var y: int = a.y
	while x != b.x:
		_carve_corridor_cell(grid, x, y)
		x += 1 if b.x > x else -1
	while y != b.y:
		_carve_corridor_cell(grid, x, y)
		y += 1 if b.y > y else -1
	_carve_corridor_cell(grid, x, y)

func _carve_corridor_cell(grid: Array, x: int, y: int) -> void:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cx: int = x + dx; var cy: int = y + dy
			if cx > 0 and cx < grid_w - 1 and cy > 0 and cy < grid_h - 1:
				grid[cy][cx] = true

func _is_safe_floor(grid: Array, x: int, y: int) -> bool:
	if not grid[y][x]: return false
	for off: Vector2i in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,-1)]:
		var nx: int = x + off.x; var ny: int = y + off.y
		if nx < 0 or nx >= grid_w or ny < 0 or ny >= grid_h or not grid[ny][nx]:
			return false
	return true

func _room_center(room: Dictionary) -> Vector2i:
	return Vector2i(room.x + int(room.w / 2), room.y + int(room.h / 2))

func _rooms_overlap(a: Dictionary, b: Dictionary, pad: int) -> bool:
	return (a.x - pad < b.x + b.w and a.x + a.w + pad > b.x and
			a.y - pad < b.y + b.h and a.y + a.h + pad > b.y)

func _in_room(x: int, y: int, room: Dictionary) -> bool:
	return x >= room.x and x < room.x + room.w and y >= room.y and y < room.y + room.h

func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE_SIZE + TILE_SIZE / 2.0,
				   tile.y * TILE_SIZE + TILE_SIZE / 2.0)

func _world_to_tile(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / TILE_SIZE), int(pos.y / TILE_SIZE))

# ---------- collision & navigation ----------

func _build_wall_collision(grid: Array) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask  = 0
	add_child(body)
	var half: float = TILE_SIZE / 2.0
	for y: int in grid_h:
		for x: int in grid_w:
			if not grid[y][x]:
				var shape: CollisionShape2D = CollisionShape2D.new()
				var rect: RectangleShape2D  = RectangleShape2D.new()
				rect.size      = Vector2(TILE_SIZE, TILE_SIZE)
				shape.shape    = rect
				shape.position = Vector2(x * TILE_SIZE + half, y * TILE_SIZE + half)
				body.add_child(shape)

func _build_astar(grid: Array) -> void:
	astar = AStarGrid2D.new()
	astar.region    = Rect2i(0, 0, grid_w, grid_h)
	astar.cell_size = Vector2(TILE_SIZE, TILE_SIZE)
	astar.offset    = Vector2(TILE_SIZE / 2.0, TILE_SIZE / 2.0)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y: int in grid_h:
		for x: int in grid_w:
			if not grid[y][x]:
				astar.set_point_solid(Vector2i(x, y), true)

# ---------- spawning ----------

func _spawn_enemies() -> void:
	is_locked = true
	exit_visual.color = Color(0.9, 0.2, 0.2, 0.6)
	var player: Node = get_tree().get_first_node_in_group("player")
	var count: int = clampi(4 + RunManager.room_number, 4, 18)
	for i: int in range(floor_cells.size() - 1, 0, -1):
		var j: int = RunManager.rng.randi_range(0, i)
		var tmp = floor_cells[i]; floor_cells[i] = floor_cells[j]; floor_cells[j] = tmp
	for i: int in mini(count, floor_cells.size()):
		var scene: PackedScene = _pick_enemy_scene()
		var enemy: CharacterBody2D = scene.instantiate()
		enemy.player = player
		enemy.astar  = astar
		add_child(enemy)
		enemy.global_position = floor_cells[i]
		enemy.add_to_group("enemies")
		enemy.died.connect(_on_enemy_died)
		var diff_extra: float = 1.2 if RunManager.get_current_room_modifier() == "enraged" else 1.0
		enemy.apply_difficulty(RunManager.room_number, RunManager.difficulty_mult * diff_extra)
		enemy.modulate.a = 0.0
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		_pending_enemies.append(enemy)
		enemies_alive += 1

func _pick_enemy_scene() -> PackedScene:
	var n: int = RunManager.room_number
	var pool: Array = [
		[ENEMY_SCENE,        0, 40],
		[ROGUE_SCENE,        1, 30],
		[ARCHER_SCENE,       2, 28],
		[MONK_SCENE,         2, 18],
		[LANCER_SCENE,       3, 25],
		[TANK_SCENE,         4, 20],
		[DARK_ARCHER_SCENE,  5, 20],
		[GOLD_WARRIOR_SCENE, 6, 15],
		[GOLD_LANCER_SCENE,  8, 12],
	]
	var total_weight: int = 0
	for entry: Array in pool:
		if n >= entry[1]:
			total_weight += entry[2]
	var roll: int = RunManager.rng.randi_range(0, total_weight - 1)
	var cumulative: int = 0
	for entry: Array in pool:
		if n < entry[1]:
			continue
		cumulative += entry[2]
		if roll < cumulative:
			return entry[0]
	return ENEMY_SCENE

func _spawn_elite() -> void:
	is_locked = true
	exit_visual.color = Color(0.6, 0.1, 0.8, 0.7)
	var player: Node = get_tree().get_first_node_in_group("player")
	var elite: CharacterBody2D = ELITE_SCENE.instantiate()
	elite.player = player
	elite.astar  = astar
	add_child(elite)
	elite.global_position = _elite_spawn_pos
	elite.add_to_group("enemies")
	elite.died.connect(_on_elite_died)
	elite.apply_difficulty(RunManager.room_number, RunManager.difficulty_mult)
	elite.modulate.a = 0.0
	elite.process_mode = Node.PROCESS_MODE_DISABLED
	_pending_enemies.append(elite)
	enemies_alive = 1

func _spawn_treasure() -> void:
	AudioManager.play_sfx("sfx_levelup")
	treasure_reward_requested.emit()

func _spawn_boss() -> void:
	is_locked = true
	exit_visual.color = Color(1.0, 0.1, 0.1, 0.8)
	var player: Node = get_tree().get_first_node_in_group("player")
	var boss: CharacterBody2D = BOSS_SCENE.instantiate()
	boss.player = player
	boss.astar  = astar
	add_child(boss)
	boss.global_position = _elite_spawn_pos
	boss.add_to_group("enemies")
	boss.died.connect(_on_boss_died)
	boss.apply_difficulty(RunManager.room_number, RunManager.difficulty_mult)
	boss.modulate.a = 0.0
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	_pending_enemies.append(boss)
	enemies_alive = 1

# ---------- signals ----------

func _gold_gain(base: int) -> int:
	var amount: int = base
	if RunManager.has_relic("treasure_map"):
		amount = int(amount * 1.25)
	RunManager.player_gold += amount
	RunManager.gold_earned_this_run += amount
	return amount

func _on_boss_died() -> void:
	RunManager.enemies_killed += 1
	_gold_gain(30)
	RunManager.relic_on_kill()
	RunManager.on_boss_defeated()
	enemies_alive = 0
	AudioManager.play_sfx("sfx_room_complete")
	unlock_exit()

func _on_elite_died() -> void:
	RunManager.enemies_killed += 1
	_gold_gain(20)
	RunManager.relic_on_kill()
	RunManager.on_elite_killed()
	elite_reward_requested.emit()

func _on_enemy_died() -> void:
	enemies_alive -= 1
	RunManager.enemies_killed += 1
	_gold_gain(5)
	RunManager.relic_on_kill()
	if enemies_alive <= 0:
		_gold_gain(0)
		AchievementManager.check_room_no_damage()
		AudioManager.play_sfx("sfx_room_complete")
		unlock_exit()

func start_combat() -> void:
	for i: int in _pending_enemies.size():
		var e: Node = _pending_enemies[i]
		if not is_instance_valid(e):
			continue
		var t: Tween = create_tween()
		t.tween_interval(float(i) * 0.12)
		t.tween_property(e, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
		t.tween_callback(func() -> void:
			if is_instance_valid(e):
				e.process_mode = Node.PROCESS_MODE_INHERIT)
	_pending_enemies.clear()

func unlock_exit() -> void:
	is_locked = false
	if not EXIT_TILE_OPEN.is_empty():
		tilemap_exit.set_cell(_exit_tile_pos, _pick_source_id(), EXIT_TILE_OPEN[0])
	elif not EXIT_TILE_LOCKED.is_empty():
		pass  # garde la tuile verrouillee visible
	else:
		exit_visual.color = Color(0.2, 0.9, 0.3, 0.6)

func _on_exit_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_locked:
		room_finished.emit()

# ========== DECORATIONS PROCEDURALES ==========

func _make_anim_sprite(frame_paths: Array, fps: float, loop: bool = true) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("play")
	sf.set_animation_loop("play", loop)
	sf.set_animation_speed("play", fps)
	for path: String in frame_paths:
		if ResourceLoader.exists(path):
			sf.add_frame("play", load(path))
	sprite.sprite_frames = sf
	sprite.play("play")
	sprite.scale = Vector2(2.0, 2.0)
	return sprite

func _make_pickup_area(pos: Vector2, radius: float) -> Array:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask  = 2
	area.position = pos
	var coll := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	coll.shape = shape
	area.add_child(coll)
	add_child(area)
	return [area, coll]

func _spawn_decorations(grid: Array, rooms: Array) -> void:
	# Cellules utilisables : sol hors salle spawn et salle sortie
	var deco_cells: Array[Vector2i] = []
	for y: int in range(1, grid_h - 1):
		for x: int in range(1, grid_w - 1):
			if grid[y][x] \
					and not _in_room(x, y, rooms[0]) \
					and not _in_room(x, y, rooms[-1]):
				deco_cells.append(Vector2i(x, y))
	for i: int in range(deco_cells.size() - 1, 0, -1):
		var j: int = _deco_rng.randi_range(0, i)
		var tmp: Vector2i = deco_cells[i]; deco_cells[i] = deco_cells[j]; deco_cells[j] = tmp

	# Torches sur les murs nord (mur avec sol au sud)
	var last_torch_x: int = -5
	for y: int in range(1, grid_h - 2):
		for x: int in range(1, grid_w - 1):
			if not grid[y][x] and grid[y + 1][x]:
				if abs(x - last_torch_x) >= 4 and _deco_rng.randi_range(0, 4) == 0:
					_place_torch(Vector2i(x, y))
					last_torch_x = x

	var ci: int = 0  # index dans deco_cells

	# Squelettes / cranes (purement decoratifs)
	var skel_count: int = _deco_rng.randi_range(1, 3)
	for _i: int in skel_count:
		if ci >= deco_cells.size(): break
		_place_skeleton(deco_cells[ci]); ci += 1

	# Pieces collectibles
	var coin_count: int = _deco_rng.randi_range(1, 3)
	for _i: int in coin_count:
		if ci >= deco_cells.size(): break
		_place_coin(deco_cells[ci]); ci += 1

	# Potion (33% de chance)
	if _deco_rng.randi_range(0, 2) == 0:
		if ci < deco_cells.size():
			_place_flask(deco_cells[ci]); ci += 1

	# Coffre collectible (salles combat/elite/boss)
	match room_type:
		GameData.RoomType.COMBAT, GameData.RoomType.ELITE, GameData.RoomType.BOSS:
			var chest_count: int = 1 if room_type == GameData.RoomType.COMBAT else 2
			for _i: int in chest_count:
				if ci >= deco_cells.size(): break
				_place_chest(deco_cells[ci]); ci += 1

	# Pieges a pics (elite / boss uniquement)
	match room_type:
		GameData.RoomType.ELITE, GameData.RoomType.BOSS:
			var trap_count: int = _deco_rng.randi_range(3, 6)
			for _i: int in trap_count:
				if ci >= deco_cells.size(): break
				_place_trap(deco_cells[ci]); ci += 1

func _spawn_decorations_simple(grid: Array) -> void:
	# Salle simple (shop/event/tresor) : torches + squelette deco
	var last_torch_x: int = -5
	for y: int in range(1, grid_h - 2):
		for x: int in range(1, grid_w - 1):
			if not grid[y][x] and grid[y + 1][x]:
				if abs(x - last_torch_x) >= 4 and _deco_rng.randi_range(0, 3) == 0:
					_place_torch(Vector2i(x, y))
					last_torch_x = x
	# Squelette aleatoire
	var floor_simple: Array[Vector2i] = []
	for y: int in range(1, grid_h - 1):
		for x: int in range(1, grid_w - 1):
			if grid[y][x]:
				floor_simple.append(Vector2i(x, y))
	if floor_simple.size() > 4:
		var idx: int = _deco_rng.randi_range(0, floor_simple.size() - 1)
		_place_skeleton(floor_simple[idx])

func _place_torch(wall_tile: Vector2i) -> void:
	var pos := Vector2(
		wall_tile.x * TILE_SIZE + TILE_SIZE * 0.5,
		(wall_tile.y + 1) * TILE_SIZE + TILE_SIZE * 0.05
	)
	var variants: Array[Array] = [
		[DECO_BASE+"torch/torch_1.png", DECO_BASE+"torch/torch_2.png",
		 DECO_BASE+"torch/torch_3.png", DECO_BASE+"torch/torch_4.png"],
		[DECO_BASE+"torch/side_torch_1.png", DECO_BASE+"torch/side_torch_2.png",
		 DECO_BASE+"torch/side_torch_3.png", DECO_BASE+"torch/side_torch_4.png"],
		[DECO_BASE+"torch/candlestick_1_1.png", DECO_BASE+"torch/candlestick_1_2.png",
		 DECO_BASE+"torch/candlestick_1_3.png", DECO_BASE+"torch/candlestick_1_4.png"],
		[DECO_BASE+"torch/candlestick_2_1.png", DECO_BASE+"torch/candlestick_2_2.png",
		 DECO_BASE+"torch/candlestick_2_3.png", DECO_BASE+"torch/candlestick_2_4.png"],
	]
	var v: int = _deco_rng.randi_range(0, variants.size() - 1)
	var sprite := _make_anim_sprite(variants[v], 10.0)
	sprite.position = pos
	sprite.z_index = 3
	sprite.frame = _deco_rng.randi_range(0, 3)
	add_child(sprite)

func _place_skeleton(tile: Vector2i) -> void:
	# Sprite2D + AtlasTexture sur le PNG du tileset directement
	# (evite la dependance au TileSet Godot, qui ne contient que les tuiles enregistrees)
	# Coordonnees pixel dans Dungeon_Tileset.png (tuiles 16px) : col*16, row*16
	const TILESET_PNG: String = "res://assets/sprites/2D Pixel Dungeon Asset Pack/Dungeon_Tileset.png"
	const BONE_REGIONS: Array = [
		Rect2(128, 192, 16, 16),  # (col 8, row 12) os croises en X
		Rect2(144, 192, 16, 16),  # (col 9, row 12) tas d'os
		Rect2(160, 192, 16, 16),  # (col10, row 12) os eparpilles
		Rect2(176, 192, 16, 16),  # (col11, row 12) arrangement d'os
		Rect2(128, 208, 16, 16),  # (col 8, row 13) variante
		Rect2(144, 208, 16, 16),  # (col 9, row 13) variante 2
		Rect2(160, 208, 16, 16),  # (col10, row 13) variante 3
		Rect2(256, 192, 16, 16),  # (col16, row 12) os isole
		Rect2(272, 208, 16, 16),  # (col17, row 13) os diagonal
	]
	if not ResourceLoader.exists(TILESET_PNG):
		return
	var v: int = _deco_rng.randi_range(0, BONE_REGIONS.size() - 1)
	var atlas := AtlasTexture.new()
	atlas.atlas = load(TILESET_PNG)
	atlas.region = BONE_REGIONS[v]
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.position = _tile_to_world(tile)
	sprite.scale = Vector2(2.0, 2.0)
	sprite.z_index = 1
	add_child(sprite)

func _place_coin(tile: Vector2i) -> void:
	var pos: Vector2 = _tile_to_world(tile)
	var amount: int = _deco_rng.randi_range(2, 5)
	var frames: Array[String] = [
		DECO_BASE+"coin/coin_1.png", DECO_BASE+"coin/coin_2.png",
		DECO_BASE+"coin/coin_3.png", DECO_BASE+"coin/coin_4.png",
	]
	var sprite := _make_anim_sprite(frames, 10.0)
	sprite.position = pos
	sprite.z_index = 1
	sprite.frame = _deco_rng.randi_range(0, 3)
	add_child(sprite)
	var res: Array = _make_pickup_area(pos, TILE_SIZE * 0.5)
	var area: Area2D = res[0]
	area.body_entered.connect(func(body: Node2D) -> void:
		if not body.is_in_group("player") or not is_instance_valid(sprite): return
		sprite.queue_free()
		area.queue_free()
		_gold_gain(amount)
		AudioManager.play_sfx("sfx_buy")
	)

func _place_flask(tile: Vector2i) -> void:
	var pos: Vector2 = _tile_to_world(tile)
	var heal: int = _deco_rng.randi_range(8, 18)
	var flask_idx: int = _deco_rng.randi_range(1, 4)
	var frames: Array[String] = [
		DECO_BASE+"flasks/flasks_%d_1.png" % flask_idx,
		DECO_BASE+"flasks/flasks_%d_2.png" % flask_idx,
		DECO_BASE+"flasks/flasks_%d_3.png" % flask_idx,
		DECO_BASE+"flasks/flasks_%d_4.png" % flask_idx,
	]
	var sprite := _make_anim_sprite(frames, 6.0)
	sprite.position = pos
	sprite.z_index = 1
	add_child(sprite)
	var res: Array = _make_pickup_area(pos, TILE_SIZE * 0.5)
	var area: Area2D = res[0]
	area.body_entered.connect(func(body: Node2D) -> void:
		if not body.is_in_group("player") or not is_instance_valid(sprite): return
		sprite.queue_free()
		area.queue_free()
		RunManager.player_hp = mini(RunManager.player_hp + heal, RunManager.player_max_hp)
		AudioManager.play_sfx("sfx_heal")
	)

func _place_chest(tile: Vector2i) -> void:
	var pos: Vector2 = _tile_to_world(tile)
	var gold_amount: int = _deco_rng.randi_range(5, 12)

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("closed"); sf.set_animation_loop("closed", true); sf.set_animation_speed("closed", 8.0)
	for f: int in range(1, 5):
		var p: String = DECO_BASE + "chest/chest_%d.png" % f
		if ResourceLoader.exists(p): sf.add_frame("closed", load(p))
	sf.add_animation("open"); sf.set_animation_loop("open", false); sf.set_animation_speed("open", 10.0)
	for f: int in range(1, 5):
		var p: String = DECO_BASE + "chest/chest_open_%d.png" % f
		if ResourceLoader.exists(p): sf.add_frame("open", load(p))

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = sf
	sprite.play("closed")
	sprite.position = pos
	sprite.z_index = 1
	sprite.scale = Vector2(2.0, 2.0)
	add_child(sprite)

	var res: Array = _make_pickup_area(pos, TILE_SIZE * 0.65)
	var area: Area2D = res[0]
	var opened := false
	area.body_entered.connect(func(body: Node2D) -> void:
		if opened or not body.is_in_group("player") or not is_instance_valid(sprite): return
		opened = true
		area.queue_free()
		sprite.play("open")
		sprite.animation_finished.connect(func() -> void:
			if is_instance_valid(sprite): sprite.queue_free()
		)
		_gold_gain(gold_amount)
		AudioManager.play_sfx("sfx_levelup")
	)

func _place_trap(tile: Vector2i) -> void:
	var pos: Vector2 = _tile_to_world(tile)

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("idle"); sf.set_animation_loop("idle", true); sf.set_animation_speed("idle", 1.0)
	for f: int in range(1, 5):
		var p: String = DECO_BASE + "peaks/peaks_%d.png" % f
		if ResourceLoader.exists(p): sf.add_frame("idle", load(p))
	sf.add_animation("spike"); sf.set_animation_loop("spike", false); sf.set_animation_speed("spike", 12.0)
	for f: int in range(1, 5):
		var p: String = DECO_BASE + "peaks/peaks_%d.png" % f
		if ResourceLoader.exists(p): sf.add_frame("spike", load(p))

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = sf
	sprite.play("idle")
	sprite.position = pos
	sprite.z_index = 1
	sprite.scale = Vector2(2.0, 2.0)
	add_child(sprite)

	var res: Array = _make_pickup_area(pos, TILE_SIZE * 0.4)
	var area: Area2D = res[0]
	var coll: CollisionShape2D = res[1]
	coll.disabled = true

	# Cycle : spike toutes les 2-4 secondes
	var timer := Timer.new()
	timer.wait_time = _deco_rng.randf_range(1.5, 3.5)
	timer.one_shot = false
	add_child(timer)
	timer.timeout.connect(func() -> void:
		coll.disabled = false
		sprite.play("spike")
		# Blesser immediatement tout joueur deja sur le piege
		for body: Node2D in area.get_overlapping_bodies():
			if body.is_in_group("player"):
				RunManager.take_player_damage(5)
				AudioManager.play_sfx("sfx_hit")
		# Blesser aussi si le joueur entre pendant que les pics sont sortis
		var hit_conn: Callable = func(body: Node2D) -> void:
			if body.is_in_group("player"):
				RunManager.take_player_damage(5)
				AudioManager.play_sfx("sfx_hit")
		area.body_entered.connect(hit_conn)
		sprite.animation_finished.connect(func() -> void:
			coll.disabled = true
			area.body_entered.disconnect(hit_conn)
			sprite.play("idle")
			timer.wait_time = _deco_rng.randf_range(2.0, 4.0)
		, CONNECT_ONE_SHOT)
	)
	timer.start()
