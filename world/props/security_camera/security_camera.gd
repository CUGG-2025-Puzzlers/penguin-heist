@tool
class_name SecurityCamera
extends Node3D

@export_group("Vision")
## fov in mertes
@export var view_range: float = 10.0:
	set(value):
		view_range = value
		_update_vision()
## angle
@export_range(5.0, 60.0) var view_angle: float = 20.0:
	set(value):
		view_angle = value
		_update_vision()
@export_range(0.0, 80.0) var tilt: float = 25.0:
	set(value):
		tilt = value
		_update_vision()

@export_group("Sweep")
## angle for camera turns 
@export_range(0.0, 180.0) var sweep_angle: float = 60.0
## one side to another
@export var sweep_time: float = 4.0
## how long at each end
@export var sweep_pause: float = 1.0

@onready var _pivot: Node3D = $Pivot
@onready var _head: Node3D = $Pivot/Head
@onready var _eye: Marker3D = $Pivot/Head/Eye
@onready var _light: SpotLight3D = $Pivot/Head/VisionLight
@onready var _led: MeshInstance3D = $Pivot/Head/LED
@onready var _area: Area3D = $VisionArea
@onready var _area_shape: CollisionShape3D = $VisionArea/CollisionShape3D

## heights on the player to check, from the feet
const CHECK_HEIGHTS: Array[float] = [0.6, 1.5]
const SPOT_COOLDOWN: float = 5.0


var _nearby_players: Array[Node3D] = []
var _next_spot_time: float = 0.0
var _is_powered: bool = true
var _sweep_tween: Tween
var _tilt_tween: Tween

## degrees
const POWERED_OFF_TILT: float = 60.0

func _ready() -> void:
	# each camera has its own range
	_area_shape.shape = _area_shape.shape.duplicate()
	_update_vision()

	if Engine.is_editor_hint():
		return

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	GlobalEvents.security_disabled.connect(_on_security_disabled)
	GlobalEvents.security_restored.connect(_on_security_restored)
	_start_sweep()

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _is_powered:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _next_spot_time:
		return

	for player in _nearby_players:
		if _can_see(player):
			# so it doesn't fire every frame
			_next_spot_time = now + SPOT_COOLDOWN
			GlobalEvents.trigger_alarm(player.global_position, self)
			return

## local player only, so each player counts once
func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController and _is_local_player(body):
		_nearby_players.append(body)

func _is_local_player(player: PlayerController) -> bool:
	return not Fusion.is_connected_to_photon() or player._replicator.has_authority()

func _on_security_disabled(_duration: float) -> void:
	_is_powered = false
	_update_power()

	# freeze and droop
	_sweep_tween.pause()
	_tween_tilt(POWERED_OFF_TILT, 0.8, Tween.TRANS_BOUNCE)

func _on_security_restored() -> void:
	_is_powered = true
	_update_power()

	# lift back up then keep sweeping
	var tween: Tween = _tween_tilt(tilt, 0.6, Tween.TRANS_SINE)
	tween.tween_callback(_sweep_tween.play)

func _tween_tilt(degrees: float, time: float, transition: Tween.TransitionType) -> Tween:
	if _tilt_tween:
		_tilt_tween.kill()

	_tilt_tween = create_tween()
	_tilt_tween.tween_property(_head, "rotation:x", -deg_to_rad(degrees), time)\
		.set_trans(transition).set_ease(Tween.EASE_OUT)
	return _tilt_tween

func _on_body_exited(body: Node3D) -> void:
	_nearby_players.erase(body)

## in range, in view, nothing in the way
func _can_see(player: Node3D) -> bool:
	var eye_pos: Vector3 = _eye.global_position
	var forward: Vector3 = -_eye.global_basis.z

	for height in CHECK_HEIGHTS:
		var target: Vector3 = player.global_position + Vector3.UP * height
		var to_target: Vector3 = target - eye_pos
		if to_target.length() > view_range:
			continue
		if rad_to_deg(forward.angle_to(to_target)) > view_angle:
			continue

		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_pos, target)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.get("collider") == player:
			return true

	return false

func _start_sweep() -> void:
	var half: float = deg_to_rad(sweep_angle / 2.0)
	_pivot.rotation.y = -half

	_sweep_tween = create_tween().set_loops()
	_sweep_tween.tween_property(_pivot, "rotation:y", half, sweep_time)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sweep_tween.tween_interval(sweep_pause)
	_sweep_tween.tween_property(_pivot, "rotation:y", -half, sweep_time)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sweep_tween.tween_interval(sweep_pause)

func _update_vision() -> void:
	if not is_node_ready():
		return

	# negative x tilts down
	_head.rotation.x = -deg_to_rad(tilt)
	_light.spot_range = view_range
	_light.spot_angle = view_angle
	(_area_shape.shape as SphereShape3D).radius = view_range

func _update_power() -> void:
	_light.visible = _is_powered
	_led.visible = _is_powered
