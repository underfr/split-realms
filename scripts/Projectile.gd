extends Area2D

const SPEED    = 250.0
const LIFETIME = 2.5

var direction: Vector2 = Vector2.RIGHT
var damage: int = 12
var _timer: float = LIFETIME

func _ready() -> void:
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask  = 3

func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	_timer -= delta
	if _timer <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		RunManager.take_player_damage(damage)
		if body is CharacterBody2D:
			body.velocity += direction * 280.0
		queue_free()
	elif body is StaticBody2D:
		queue_free()
