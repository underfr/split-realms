extends CanvasLayer

signal node_selected(row: int, col: int)

# ── Sprite-line support (future) ──────────────────────────────────────────────
# Set LINE_USE_SPRITES = true and point LINE_CONNECTOR_SCENE to a custom scene
# whose root exposes set_endpoints(from: Vector2, to: Vector2, state: String).
const LINE_USE_SPRITES: bool = false
# const LINE_CONNECTOR_SCENE = preload("res://scenes/ui/MapConnector.tscn")

# Stored connection data — usable when LINE_USE_SPRITES is true
var _line_pairs: Array = []   # [{from, to, state}]  state = "done"|"open"|"locked"

# ── Dynamic sizes — computed each time open() is called ───────────────────────
# H_MARGIN_FRAC : fraction of total width reserved as padding on EACH side (10 % = 20 % total)
const H_MARGIN_FRAC: float = 0.10
# NODE_RATIO    : node diameter as a fraction of the step gap
const NODE_RATIO:    float = 0.68

var _ns:    int = 72    # node diameter  (px)
var _sg:    int = 105   # step gap       (horizontal, px)
var _cg:    int = 140   # choice gap     (vertical,   px)
var _pad_x: int = 56    # left/right canvas padding
var _pad_y: int = 48    # top canvas padding (below step labels)

const BEZIER_STEPS: int = 22
const LABEL_H:      int = 20

# ── Colours ──────────────────────────────────────────────────────────────────
const COLOR_VISITED:   Color = Color(0.85, 0.65, 0.10, 1.00)
const COLOR_CURRENT:   Color = Color(0.20, 0.85, 0.30, 1.00)
const COLOR_LOCKED:    Color = Color(0.15, 0.15, 0.18, 1.00)
const COLOR_LINE_DONE: Color = Color(0.85, 0.65, 0.10, 1.00)
const COLOR_LINE_OPEN: Color = Color(0.92, 0.92, 0.95, 0.90)
const COLOR_LINE_LOCK: Color = Color(0.38, 0.38, 0.44, 0.50)

const ROOM_COLORS: Dictionary = {
	GameData.RoomType.COMBAT:   Color(0.80, 0.22, 0.22, 1.0),
	GameData.RoomType.SHOP:     Color(0.82, 0.68, 0.12, 1.0),
	GameData.RoomType.EVENT:    Color(0.18, 0.52, 0.78, 1.0),
	GameData.RoomType.ELITE:    Color(0.58, 0.18, 0.78, 1.0),
	GameData.RoomType.BOSS:     Color(0.85, 0.08, 0.08, 1.0),
	GameData.RoomType.TREASURE: Color(0.15, 0.65, 0.55, 1.0),
}

const ROOM_ICONS: Dictionary = {
	GameData.RoomType.COMBAT:   "⚔",
	GameData.RoomType.SHOP:     "💰",
	GameData.RoomType.EVENT:    "❓",
	GameData.RoomType.ELITE:    "👑",
	GameData.RoomType.BOSS:     "💀",
	GameData.RoomType.TREASURE: "💎",
}

const ROOM_NAMES: Dictionary = {
	GameData.RoomType.COMBAT:   "Combat",
	GameData.RoomType.SHOP:     "Boutique",
	GameData.RoomType.EVENT:    "Evenement",
	GameData.RoomType.ELITE:    "Elite",
	GameData.RoomType.BOSS:     "Boss",
	GameData.RoomType.TREASURE: "Tresor",
}

const ROOM_PREVIEWS: Dictionary = {
	GameData.RoomType.COMBAT:   "3-5 ennemis · +30 or",
	GameData.RoomType.SHOP:     "3 articles a acheter",
	GameData.RoomType.EVENT:    "Choix narratif",
	GameData.RoomType.ELITE:    "Elite · +30 or + recompense",
	GameData.RoomType.BOSS:     "Boss final",
	GameData.RoomType.TREASURE: "Choix de relique gratuit",
}

@onready var _dim:        ColorRect       = $Dim
@onready var _panel:      PanelContainer  = $Panel
@onready var _scroll:     ScrollContainer = $Panel/VBox/Scroll
@onready var _map_root:   Control         = $Panel/VBox/Scroll/CenterH/MapRoot
@onready var _lines_root: Control         = $Panel/VBox/Scroll/CenterH/MapRoot/Lines
@onready var _nodes_root: Control         = $Panel/VBox/Scroll/CenterH/MapRoot/Nodes
@onready var _legend:     Control         = $Panel/VBox/Legend

var _node_panels:   Array = []
var _current_tweens: Array = []

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	hide()
	# Hide the scrollbar visually (scroll still works programmatically if needed)
	_scroll.get_h_scroll_bar().modulate.a = 0.0

func open(map_data: Array, player_row: int, _player_col: int) -> void:
	_clear_map()
	_panel.modulate.a = 0.0
	_dim.modulate.a   = 0.0
	show()
	await get_tree().process_frame
	await get_tree().process_frame
	_build_map(map_data)
	_build_legend()
	_animate_entrance()

func close() -> void:
	_kill_tweens()
	hide()

# ── Build ─────────────────────────────────────────────────────────────────────

func _clear_map() -> void:
	_kill_tweens()
	for child: Node in _lines_root.get_children():
		child.queue_free()
	for child: Node in _nodes_root.get_children():
		child.queue_free()
	_node_panels.clear()
	_line_pairs.clear()

func _kill_tweens() -> void:
	for t: Tween in _current_tweens:
		if t and t.is_valid():
			t.kill()
	_current_tweens.clear()

func _build_map(map_data: Array) -> void:
	var step_count: int  = map_data.size()
	var max_choices: int = 0
	for row: Array in map_data:
		max_choices = maxi(max_choices, row.size())

	# ── Dynamic sizing: fit all steps in available width ──────────────────
	var avail_w: float = _scroll.size.x
	var avail_h: float = _scroll.size.y

	# Solve: pad_x*2 + (step_count-1)*sg + ns = avail_w
	#        ns = sg * NODE_RATIO
	# → sg * (step_count - 1 + NODE_RATIO) = avail_w * (1 - H_MARGIN_FRAC*2)
	var usable_w: float = avail_w * (1.0 - H_MARGIN_FRAC * 2.0)
	var sg: float       = usable_w / float(step_count - 1 + NODE_RATIO)
	var ns: float       = sg * NODE_RATIO

	# Clamp node size so it doesn't exceed available vertical space either
	var v_margin: float = 28.0
	var usable_h: float = avail_h - float(LABEL_H) - v_margin * 2.0
	var ns_h: float     = (usable_h / float(max_choices)) * 0.78
	ns = minf(ns, ns_h)
	# Recompute sg after capping
	sg = (usable_w - ns) / float(step_count - 1)

	var cg: float = (usable_h - ns) / float(maxi(1, max_choices - 1))

	_ns    = int(ns)
	_sg    = int(sg)
	_cg    = int(cg)
	_pad_x = int(avail_w * H_MARGIN_FRAC)
	_pad_y = int(v_margin) + LABEL_H

	# Canvas exactly fits — no scroll needed
	var total_w: int = _pad_x + (step_count - 1) * _sg + _ns + _pad_x
	var total_h: int = int(avail_h)
	_map_root.custom_minimum_size = Vector2(total_w, total_h)

	# ── Node positions ─────────────────────────────────────────────────────
	var positions: Array = []
	for r: int in step_count:
		var row: Array = map_data[r]
		var n: int     = row.size()
		var step_pos: Array = []
		for c: int in n:
			var x: float        = float(_pad_x) + float(r) * float(_sg)
			var offset_y: float = float(max_choices - n) * 0.5 * float(_cg)
			var y: float        = float(_pad_y) + offset_y + float(c) * float(_cg)
			step_pos.append(Vector2(x, y))
		positions.append(step_pos)

	# ── Step-number labels ─────────────────────────────────────────────────
	var lbl_fs: int = maxi(9, int(float(_ns) * 0.18))
	for r: int in step_count:
		var lbl: Label = Label.new()
		lbl.text = "BOSS" if r == step_count - 1 else str(r + 1)
		lbl.add_theme_font_size_override("font_size", lbl_fs)
		lbl.add_theme_color_override("font_color",
			Color(0.85, 0.15, 0.15, 0.95) if r == step_count - 1 \
			else Color(0.55, 0.55, 0.60, 0.80)
		)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size  = Vector2(float(_ns), float(LABEL_H))
		lbl.position = Vector2(float(_pad_x) + float(r) * float(_sg), float(v_margin))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_nodes_root.add_child(lbl)

	# ── Connection lines ───────────────────────────────────────────────────
	var half: Vector2 = Vector2(float(_ns), float(_ns)) * 0.5
	for r: int in step_count - 1:
		var row: Array = map_data[r]
		for c: int in row.size():
			var nd: Dictionary = row[c]
			var from_pos: Vector2 = positions[r][c] + half
			for nc: int in nd.get("connections", []):
				if nc < positions[r + 1].size():
					var to_pos: Vector2 = positions[r + 1][nc] + half
					var state: String   = _line_state(nd, map_data[r + 1][nc])
					_line_pairs.append({"from": from_pos, "to": to_pos, "state": state})
					if not LINE_USE_SPRITES:
						_draw_bezier_line(from_pos, to_pos, state)
					# else: instantiate LINE_CONNECTOR_SCENE, call set_endpoints()

	# ── Node panels ────────────────────────────────────────────────────────
	_node_panels.clear()
	for r: int in step_count:
		var row_panels: Array = []
		for c: int in map_data[r].size():
			var panel: Panel = _build_node_panel(map_data[r][c], positions[r][c])
			_nodes_root.add_child(panel)
			row_panels.append(panel)
		_node_panels.append(row_panels)

	# ── Animations ─────────────────────────────────────────────────────────
	for r: int in step_count:
		for c: int in map_data[r].size():
			var nd: Dictionary = map_data[r][c]
			if nd.get("current", false):
				_animate_current(_node_panels[r][c])
			elif nd.get("reachable", false):
				_animate_reachable(_node_panels[r][c])

# ── Line drawing ──────────────────────────────────────────────────────────────

func _line_state(from_node: Dictionary, to_node: Dictionary) -> String:
	if from_node.get("visited", false) and to_node.get("visited", false):
		return "done"
	if (from_node.get("visited", false) or from_node.get("current", false)) \
			and to_node.get("reachable", false):
		return "open"
	return "locked"

func _line_color_for(state: String) -> Color:
	match state:
		"done":   return COLOR_LINE_DONE
		"open":   return COLOR_LINE_OPEN
		_:        return COLOR_LINE_LOCK

func _line_width_for(state: String) -> float:
	var base: float = maxf(2.0, float(_ns) * 0.055)
	match state:
		"done":  return base * 1.30
		"open":  return base * 1.00
		_:       return base * 0.50

func _cubic_bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var mt: float = 1.0 - t
	return mt*mt*mt*p0 + 3.0*mt*mt*t*p1 + 3.0*mt*t*t*p2 + t*t*t*p3

func _draw_bezier_line(from: Vector2, to: Vector2, state: String) -> void:
	var col:   Color = _line_color_for(state)
	var width: float = _line_width_for(state)

	# S-curve: control points pulled horizontally toward each endpoint
	var cp: float      = float(_sg) * 0.42
	var ctrl1: Vector2 = Vector2(from.x + cp, from.y)
	var ctrl2: Vector2 = Vector2(to.x   - cp, to.y)

	# Glow pass
	var glow: Line2D = Line2D.new()
	glow.width          = width + 6.0
	glow.default_color  = Color(col.r, col.g, col.b, col.a * 0.22)
	glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	glow.end_cap_mode   = Line2D.LINE_CAP_ROUND
	glow.z_index        = -2

	# Main line
	var line: Line2D = Line2D.new()
	line.width          = width
	line.default_color  = col
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode   = Line2D.LINE_CAP_ROUND
	line.z_index        = -1

	for i: int in BEZIER_STEPS + 1:
		var t: float   = float(i) / float(BEZIER_STEPS)
		var p: Vector2 = _cubic_bezier(from, ctrl1, ctrl2, to, t)
		line.add_point(p)
		glow.add_point(p)

	_lines_root.add_child(glow)
	_lines_root.add_child(line)

# ── Node panel ────────────────────────────────────────────────────────────────

func _build_node_panel(node: Dictionary, pos: Vector2) -> Panel:
	var panel: Panel   = Panel.new()
	panel.size         = Vector2(float(_ns), float(_ns))
	panel.position     = pos
	panel.pivot_offset = Vector2(float(_ns), float(_ns)) * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var preview: String = ROOM_PREVIEWS.get(node["type"], "")
	var mod_id: String  = node.get("modifier", "none")
	if mod_id != "none":
		for m: Dictionary in RunManager.ROOM_MODIFIERS:
			if m["id"] == mod_id:
				preview += "\n" + m["icon"] + " " + m.get("desc", "")
				break
	panel.tooltip_text = preview

	var style: StyleBoxFlat = StyleBoxFlat.new()
	var cr: int = _ns / 2
	style.corner_radius_top_left     = cr
	style.corner_radius_top_right    = cr
	style.corner_radius_bottom_left  = cr
	style.corner_radius_bottom_right = cr
	var bw: int = maxi(2, int(float(_ns) * 0.045))
	style.border_width_left   = bw
	style.border_width_right  = bw
	style.border_width_top    = bw
	style.border_width_bottom = bw
	style.bg_color     = _node_bg(node)
	style.border_color = _node_border(node)
	panel.add_theme_stylebox_override("panel", style)

	# Icon (scale to node)
	var icon_fs: int = maxi(12, int(float(_ns) * 0.40))
	var icon: Label  = Label.new()
	icon.text = ROOM_ICONS.get(node["type"], "?")
	icon.add_theme_font_size_override("font_size", icon_fs)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)

	# Room name (small, bottom of node)
	var name_fs: int = maxi(8, int(float(_ns) * 0.14))
	var name_lbl: Label = Label.new()
	name_lbl.text = ROOM_NAMES.get(node["type"], "")
	name_lbl.add_theme_font_size_override("font_size", name_fs)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.72))
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_BOTTOM
	name_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_lbl.offset_bottom = -3
	name_lbl.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	panel.add_child(name_lbl)

	# Modifier badge (top-right)
	if mod_id != "none":
		for m: Dictionary in RunManager.ROOM_MODIFIERS:
			if m["id"] == mod_id:
				var mod_lbl: Label = Label.new()
				mod_lbl.text = m["icon"]
				mod_lbl.add_theme_font_size_override("font_size", maxi(9, int(float(_ns) * 0.18)))
				mod_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				mod_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_TOP
				mod_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				mod_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				panel.add_child(mod_lbl)
				break

	# Click overlay for reachable nodes
	if node.get("reachable", false) and not node.get("current", false):
		var btn: Button = Button.new()
		btn.flat = true
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var row_idx: int = node["row"]
		var col_idx: int = node["col"]
		btn.pressed.connect(func(): _on_node_pressed(row_idx, col_idx))
		btn.mouse_entered.connect(func(): panel.modulate = Color(1.35, 1.35, 1.35))
		btn.mouse_exited.connect(func():  panel.modulate = Color.WHITE)
		panel.add_child(btn)

	return panel

func _node_bg(node: Dictionary) -> Color:
	if node.get("current", false):  return COLOR_CURRENT
	if node.get("visited", false):  return COLOR_VISITED.darkened(0.25)
	if node.get("reachable", false): return ROOM_COLORS.get(node["type"], Color.GRAY)
	return COLOR_LOCKED

func _node_border(node: Dictionary) -> Color:
	if node.get("current", false):   return Color(1.0, 1.0, 1.0, 1.0)
	if node.get("reachable", false): return Color(1.0, 1.0, 1.0, 0.68)
	if node.get("visited", false):   return COLOR_VISITED
	return Color(0.35, 0.35, 0.40, 1.0)

# ── Animations ────────────────────────────────────────────────────────────────

func _animate_current(panel: Panel) -> void:
	var tween: Tween = panel.create_tween().set_loops()
	tween.tween_property(panel, "scale", Vector2(1.12, 1.12), 0.65) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(panel, "scale", Vector2(1.0,  1.0),  0.65) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_current_tweens.append(tween)

func _animate_reachable(panel: Panel) -> void:
	var tween: Tween = panel.create_tween().set_loops()
	tween.tween_property(panel, "modulate", Color(1.28, 1.28, 1.28), 0.70) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(panel, "modulate", Color.WHITE, 0.70) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_current_tweens.append(tween)

func _animate_entrance() -> void:
	_panel.scale = Vector2(0.93, 0.93)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_dim,   "modulate:a", 1.0,               0.18)
	tween.tween_property(_panel, "modulate:a", 1.0,               0.18)
	tween.tween_property(_panel, "scale",      Vector2(1.0, 1.0), 0.20) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ── Legend ────────────────────────────────────────────────────────────────────

func _build_legend() -> void:
	for child: Node in _legend.get_children():
		child.queue_free()
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	_legend.add_child(hbox)
	for t: GameData.RoomType in [
		GameData.RoomType.COMBAT, GameData.RoomType.SHOP,
		GameData.RoomType.EVENT,  GameData.RoomType.ELITE,
		GameData.RoomType.BOSS,   GameData.RoomType.TREASURE,
	]:
		var dot: ColorRect = ColorRect.new()
		dot.color = ROOM_COLORS.get(t, Color.GRAY)
		dot.custom_minimum_size = Vector2(11, 11)

		var lbl: Label = Label.new()
		lbl.text = ROOM_ICONS.get(t, "?") + "  " + ROOM_NAMES.get(t, "")
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", Color(0.80, 0.80, 0.80))

		var entry: HBoxContainer = HBoxContainer.new()
		entry.add_theme_constant_override("separation", 5)
		entry.add_child(dot)
		entry.add_child(lbl)
		hbox.add_child(entry)

# ── Input ─────────────────────────────────────────────────────────────────────

func _on_node_pressed(row: int, col: int) -> void:
	close()
	node_selected.emit(row, col)

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
