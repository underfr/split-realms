extends "res://scripts/BaseEnemy.gd"

var _phase2_triggered: bool = false
var _enrage_tween: Tween = null

func _setup_stats() -> void:
	base_speed      = 70.0
	attack_range    = 55.0
	attack_damage   = 55
	attack_cooldown = 0.9
	max_hp          = 500
	die_color       = Color(0.8, 0.0, 0.0, 0.0)

# Boss scale moins vite que les ennemis normaux
func apply_difficulty(room_num: int, mult: float = 1.0) -> void:
	var diff_scale: float = (1.0 + room_num * 0.12) * mult
	max_hp        = int(max_hp * diff_scale)
	attack_damage = int(attack_damage * diff_scale)
	hp            = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value     = max_hp

func _setup_animations() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	var base: String = "res://assets/sprites/Units/Black Units/Lancer/"

	var idle_path: String = base + "Lancer_Idle.png"
	var idle_tex: Texture2D = load(idle_path) if ResourceLoader.exists(idle_path) else null
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 8.0)
	frames.set_animation_loop("idle", true)
	if idle_tex != null:
		for i: int in 12:
			var a: AtlasTexture = AtlasTexture.new()
			a.atlas = idle_tex; a.region = Rect2(i * 320, 0, 320, 320)
			frames.add_frame("idle", a)

	var run_path: String = base + "Lancer_Run.png"
	var run_tex: Texture2D = load(run_path) if ResourceLoader.exists(run_path) else idle_tex
	frames.add_animation("run")
	frames.set_animation_speed("run", 10.0)
	frames.set_animation_loop("run", true)
	if run_tex != null:
		for i: int in 6:
			var a: AtlasTexture = AtlasTexture.new()
			a.atlas = run_tex; a.region = Rect2(i * 320, 0, 320, 320)
			frames.add_frame("run", a)

	var atk_path: String = base + "Lancer_Right_Attack.png"
	var atk_tex: Texture2D = load(atk_path) if ResourceLoader.exists(atk_path) else idle_tex
	var atk_frames: int = int(atk_tex.get_width() / 320.0) if atk_tex != null else 0
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 10.0)
	frames.set_animation_loop("attack", false)
	if atk_tex != null:
		for i: int in atk_frames:
			var a: AtlasTexture = AtlasTexture.new()
			a.atlas = atk_tex; a.region = Rect2(i * 320, 0, 320, 320)
			frames.add_frame("attack", a)

	sprite.sprite_frames = frames
	sprite.scale = Vector2(1, 1)
	sprite.animation_finished.connect(_on_attack_animation_finished)
	modulate = Color(0.9, 0.15, 0.15)
	# Aura de boss
	var aura: ColorRect = ColorRect.new()
	aura.color = Color(0.8, 0.0, 0.0, 0.18)
	aura.size = Vector2(96, 96)
	aura.position = Vector2(-48, -48)
	aura.z_index = -1
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aura)
	var aura_tween: Tween = aura.create_tween().set_loops()
	aura_tween.tween_property(aura, "modulate:a", 0.4, 0.8).set_trans(Tween.TRANS_SINE)
	aura_tween.tween_property(aura, "modulate:a", 0.1, 0.8).set_trans(Tween.TRANS_SINE)

func _physics_process(delta: float) -> void:
	super(delta)
	_check_phase2()

func _check_phase2() -> void:
	if _phase2_triggered or is_dying:
		return
	if hp <= int(max_hp * 0.5):
		_phase2_triggered = true
		_enter_phase2()

func _enter_phase2() -> void:
	base_speed      *= 1.5
	attack_damage   = int(attack_damage * 1.3)
	attack_cooldown *= 0.7
	# Flash d'enrage
	modulate = Color(1.0, 0.0, 0.0)
	_enrage_tween = create_tween().set_loops(4)
	_enrage_tween.tween_property(self, "modulate", Color(2.0, 0.3, 0.3), 0.12)
	_enrage_tween.tween_property(self, "modulate", Color(0.8, 0.0, 0.0), 0.12)
	sprite.scale = Vector2(0.82, 0.82)
	AudioManager.play_sfx("sfx_boss_phase2")
	# Afficher un label "PHASE 2"
	var lbl: Label = Label.new()
	lbl.text = "PHASE 2 !"
	lbl.add_theme_font_size_override("font_size", 36)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.2, 0.0))
	lbl.z_index = 30
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(lbl)
	lbl.global_position = global_position + Vector2(-48.0, -90.0)
	var t2: Tween = lbl.create_tween().set_parallel(true)
	t2.tween_property(lbl, "global_position:y", lbl.global_position.y - 60.0, 1.2)
	t2.tween_property(lbl, "modulate:a", 0.0, 1.2)
	t2.chain().tween_callback(lbl.queue_free)

func _die() -> void:
	if _enrage_tween and _enrage_tween.is_valid():
		_enrage_tween.kill()
	AudioManager.play_sfx("sfx_boss_die")
	super()
