@tool
class_name Laser
extends Area3D

## beam length
@export var length: float = 5.5:
	set(value):
		length = value
		_update_size()

## invisible lazers - cant be triggered
@export var enabled: bool = true:
	set(value):
		enabled = value
		_update_beam()

@export_group("Blinking")
## seconds on cycle - 0 bc no blinking
@export var blink_on_time: float = 0.0
## off clycle
@export var blink_off_time: float = 0.0

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _mesh: MeshInstance3D = $BeamMesh

var _is_blink_on: bool = true

func _ready() -> void:
	_shape.shape = _shape.shape.duplicate()
	_mesh.mesh = _mesh.mesh.duplicate()
	_update_size()
	_update_beam()

	if Engine.is_editor_hint():
		return

	body_entered.connect(_on_body_entered)
	if blink_on_time > 0.0 and blink_off_time > 0.0:
		_start_blinking()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		GlobalEvents.trigger_alarm()

func _start_blinking() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_interval(blink_on_time)
	tween.tween_callback(_set_blink.bind(false))
	tween.tween_interval(blink_off_time)
	tween.tween_callback(_set_blink.bind(true))

func _set_blink(is_on: bool) -> void:
	_is_blink_on = is_on
	_update_beam()

func _update_size() -> void:
	if not is_node_ready():
		return

	var size: Vector3 = Vector3(length, 0.05, 0.05)
	(_shape.shape as BoxShape3D).size = size
	(_mesh.mesh as BoxMesh).size = size

func _update_beam() -> void:
	if not is_node_ready():
		return

	var is_on: bool = enabled and _is_blink_on
	visible = is_on
	set_deferred("monitoring", is_on)
