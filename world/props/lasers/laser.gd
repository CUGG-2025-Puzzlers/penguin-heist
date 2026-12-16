@tool
class_name Laser
extends Area3D

## beam length
@export var length: float = 5.5:
	set(value):
		length = value
		_update_size()

## keycard scanner turns this off for a bit
@export var opened_by_scanner: bool = false

@export_group("Blinking")
## seconds on cycle - 0 bc no blinking
@export var blink_on_time: float = 0.0
## off clycle
@export var blink_off_time: float = 0.0

## so touching 2 beams at once counts as 1 hit
const TRIP_COOLDOWN: float = 0.3

## shared by every laser
static var _last_trip_time: float = -TRIP_COOLDOWN

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _mesh: MeshInstance3D = $BeamMesh

func _ready() -> void:
	# each laser has its own length
	_shape.shape = _shape.shape.duplicate()
	_mesh.mesh = _mesh.mesh.duplicate()
	_update_size()

	if Engine.is_editor_hint():
		return

	body_entered.connect(_on_body_entered)
	if opened_by_scanner:
		GlobalEvents.gate_opened.connect(_on_gate_opened)
	if blink_on_time > 0.0 and blink_off_time > 0.0:
		_start_blinking()

## local player only, so each player counts once
func _on_body_entered(body: Node3D) -> void:
	if not body is PlayerController or not _is_local_player(body):
		return

	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_trip_time < TRIP_COOLDOWN:
		return
	_last_trip_time = now
	GlobalEvents.trigger_alarm(body.global_position, self)

func _is_local_player(player: PlayerController) -> bool:
	return not Fusion.is_connected_to_photon() or player._replicator.has_authority()

func _on_gate_opened(duration: float) -> void:
	_set_beam(false)
	get_tree().create_timer(duration).timeout.connect(_set_beam.bind(true))

func _start_blinking() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_interval(blink_on_time)
	tween.tween_callback(_set_beam.bind(false))
	tween.tween_interval(blink_off_time)
	tween.tween_callback(_set_beam.bind(true))

func _set_beam(is_on: bool) -> void:
	visible = is_on
	set_deferred("monitoring", is_on)

func _update_size() -> void:
	if not is_node_ready():
		return

	var size: Vector3 = Vector3(length, 0.05, 0.05)
	(_shape.shape as BoxShape3D).size = size
	(_mesh.mesh as BoxMesh).size = size
