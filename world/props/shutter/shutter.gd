class_name Shutter
extends Node3D

## doorway width and height
@export var size: Vector2 = Vector2(2.7, 2.6)
## seconds to open back up
@export var roll_time: float = 3.0

## 0 = fully open (rolled up). 1 = fully closed
var closed_amount: float = 0.0:
	set(value):
		closed_amount = value
		_update_door()

@onready var _door_shape: CollisionShape3D = $Door/CollisionShape3D
@onready var _door_mesh: MeshInstance3D = $Door/Mesh
@onready var _bottom_bar: MeshInstance3D = $Door/BottomBar

var _roll_tween: Tween
var _is_closing: bool = false

func _ready() -> void:
	GlobalEvents.threat_updated.connect(_on_threat_updated)

func _on_threat_updated(_threat: float, lockdown: Lockdown.State, seconds_to_lockdown: float) -> void:
	var should_close: bool = lockdown == Lockdown.State.COUNTDOWN or lockdown == Lockdown.State.LOCKED
	if should_close == _is_closing:
		return

	_is_closing = should_close
	if _roll_tween:
		_roll_tween.kill()

	_roll_tween = create_tween()
	if should_close:
		_roll_tween.tween_property(self, "closed_amount", 1.0, seconds_to_lockdown)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	else:
		_roll_tween.tween_property(self, "closed_amount", 0.0, roll_time)

func _update_door() -> void:
	var height: float = maxf(size.y * closed_amount, 0.01)
	(_door_shape.shape as BoxShape3D).size = Vector3(size.x, height, 0.1)
	(_door_mesh.mesh as BoxMesh).size = Vector3(size.x, height, 0.08)
	_door_shape.position.y = -height / 2.0
	_door_mesh.position.y = -height / 2.0
	_bottom_bar.position.y = -height

	_door_shape.disabled = closed_amount < 0.02
	_door_mesh.visible = closed_amount > 0.0
	_bottom_bar.visible = closed_amount > 0.0
