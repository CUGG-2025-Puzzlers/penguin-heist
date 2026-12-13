class_name NPC
extends CharacterBody3D

@export var movement_speed: float = 3.0
@export var can_move      : bool = true
@export var has_gravity   : bool = true

@export var vision_range: float = 10
@export var fov: float = 100

@export var chase_memory: float = 3.0

@export var capture_distance: float = 1.3

@onready var _head: Node3D = %CharacterHead

@onready var _replicator: FusionSharedReplicator = %NPCReplicator
@onready var _navigation_agent: NavigationAgent3D = %NavigationAgent3D

@onready var _pause_timer : Timer = %PauseTimer
@onready var _chase_timer : Timer = %ChaseTimer

@onready var _delivery_point: Marker3D = get_tree().get_first_node_in_group("delivery_point") as Marker3D
@onready var _prisoner_spawn: Marker3D = get_tree().get_first_node_in_group("prisoner_spawn") as Marker3D

@onready var _ragdoll_spawner: FusionSpawner = %RagdollSpawner
@onready var _knocked_timer: Timer = %KnockedTimer
@onready var _collider: CollisionShape3D = %CharacterCollider
@onready var _body: Node3D = %Body

var _ragdoll: RigidBody3D

var _lost_target: bool = false

var _patrol_route : Array[Marker3D]
var _patrol_index: int = 0

var _visible_players : Array[PlayerController]

var _target_player: PlayerController

var _eye_materials: Dictionary[MeshInstance3D, Material] = {}

var state: State = State.IDLE:
	set(value):
		if state == value:
			return

		var was_stunned := state == State.STUNNED
		state = value

		if not is_node_ready():
			return

		_update_eyes()

		if was_stunned or state == State.STUNNED:
			_switch_visible_body()

enum State {
	IDLE,
	PATROL,
	INVESTIGATING,
	CHASING,
	STUNNED,
	DRAGGING
}

func _ready() -> void:
	_pause_timer.timeout.connect(_on_pause_timer_timeout)
	_chase_timer.timeout.connect(_on_chase_timer_timeout)
	_knocked_timer.timeout.connect(_recover)

	_ragdoll_spawner.spawned.connect(_on_ragdoll_spawned)

	if Fusion.is_connected_to_photon() and _replicator.has_authority():
		_ragdoll = _ragdoll_spawner.spawn()

	for eye in [%LeftEye, %LeftEye2, %RightEye, %RightEye2]:
		_eye_materials[eye] = eye.material_override

	_update_eyes()
	_switch_visible_body()

func _physics_process(delta: float) -> void:
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	
	if state == State.STUNNED:
		return

	_update_visible_players()
	_check_crime()
	
	match state:
		State.IDLE:
			_handle_idle()
		State.PATROL:
			_handle_patrol()
		State.INVESTIGATING:
			_handle_investigating()
		State.CHASING:
			_handle_chasing()
		State.DRAGGING:
			_handle_dragging()
		
	# Apply gravity to velocity
	if has_gravity:
		_handle_gravity(delta)
	
	move_and_slide()	
	
## Handles gravity by modifying y velocity
## while the character is in the air
func _handle_gravity(delta: float) -> void:
	if is_on_floor():
		return
	
	velocity += get_gravity() * delta

func _handle_movement() -> void:
	var next_position := _navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0
	direction = direction.normalized()
	
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed
	
	if direction != Vector3.ZERO:
		look_at(global_position + direction, Vector3.UP)

func start_patrol(route: Array[Marker3D]) -> void:
	if route.is_empty():
		return

	_patrol_route = route
	_patrol_index = 0
	resume_patrol()

func resume_patrol() -> void:
	if _patrol_route.is_empty():
		return

	state = State.PATROL
	set_destination(_patrol_route[_patrol_index].global_position)

func _on_pause_timer_timeout() -> void:
	if state != State.IDLE:
		return
	
	_patrol_index = (_patrol_index + 1) % _patrol_route.size()
	set_destination(_patrol_route[_patrol_index].global_position)
	state = State.PATROL

func set_destination(destination: Vector3) -> void:
	_navigation_agent.target_position = destination

func _handle_patrol() -> void:
	if not can_move:
		_handle_idle()
		return
	
	if _navigation_agent.is_navigation_finished() and _patrol_index < _patrol_route.size():
		state = State.IDLE
		_handle_idle()
		
		if not _navigation_agent.is_target_reached():
			print("Patrol point unreachable")
		
		_pause_timer.start()
		return
	
	_handle_movement()

## run to where an alarm went off
func investigate(pos: Vector3) -> void:
	movement_speed = 5
	_pause_timer.stop()
	state = State.INVESTIGATING
	set_destination(pos)

# got there and saw nothing, back to patrol
func _handle_investigating() -> void:
	if not _navigation_agent.is_navigation_finished():
		_handle_movement()
		return

	movement_speed = 3
	resume_patrol()

func _handle_idle() -> void:
	velocity.x = 0
	velocity.z = 0

func _update_visible_players() -> void:
	_visible_players.clear()
	
	for player in get_tree().get_nodes_in_group("players"):
		if player is PlayerController and _can_see_player(player):
			_visible_players.append(player)

func _can_see_player(player: PlayerController) -> bool:
	if global_position.distance_to(player.global_position) > vision_range:
		return false
	
	if not _is_in_fov(player):
		return false
		
	return _has_los(player)

#NOTE: Copied straight from ChatGPT, don't understand exactly what it's doing, lazy to read
func _is_in_fov(player: PlayerController) -> bool:
	var forward := -global_basis.z.normalized()
	var direction := player.global_position - global_position

	direction.y = 0
	direction = direction.normalized()

	var threshold := cos(deg_to_rad(fov / 2.0))

	return forward.dot(direction) >= threshold

#NOTE: also copied this from ChatGPT, also haven't read into what this is doing
func _has_los(player: PlayerController) -> bool:
	var space_state := get_world_3d().direct_space_state
	
	var query := PhysicsRayQueryParameters3D.create(_head.global_position, player.global_position + Vector3.UP)
	
	query.exclude = [get_rid()]
	
	var result := space_state.intersect_ray(query)
	
	return not result.is_empty() and result.collider == player

func _check_crime() -> void:
	if state == State.CHASING or state == State.DRAGGING:
		return
	
	for player in _visible_players:
		if player.state != PlayerController.State.STANDING:
			continue
		
		if player.in_restricted_area or player.holding_valuable:
			_start_chase(player)
			AudioManager.play_3d(AudioManager.SFX.SEEN_ALERT, global_position)
			return

func _start_chase(player: PlayerController) -> void:
	if state == State.CHASING:
		return
	
	movement_speed = 5
	_pause_timer.stop()
	_target_player = player
	state = State.CHASING
	set_destination(player.global_position)

func _handle_chasing() -> void:
	if not can_move:
		_handle_idle()
		return
	
	if not is_instance_valid(_target_player):
		_end_chase()
		return
	
	if _target_player.state == PlayerController.State.CAPTURED:
		_end_chase()
		return
	
	if global_position.distance_to(_target_player.global_position) <= capture_distance and _has_los(_target_player):
		_capture_player(_target_player)
		return
	
	if _visible_players.has(_target_player):
		_chase_timer.stop()
		_lost_target = false
	elif _chase_timer.is_stopped() and not _lost_target:
		_chase_timer.start()
	
	if not _lost_target:
		if _navigation_agent.target_position.distance_to(_target_player.global_position) > 0.5:
			set_destination(_target_player.global_position)
	
	if _navigation_agent.is_navigation_finished():
		_handle_idle()
		
		if _lost_target:
			_end_chase()
		
		return
	
	_handle_movement()

func _end_chase() -> void:
	movement_speed = 3
	_chase_timer.stop()
	_lost_target = false
	state = State.IDLE
	resume_patrol()

func _on_chase_timer_timeout() -> void:
	_lost_target = true

func _update_eyes() -> void:
	for eye in _eye_materials:
		if state == State.CHASING:
			eye.material_override = _eye_materials[eye]
		else:
			eye.material_override = null

func _capture_player(player: PlayerController) -> void:
	if not Fusion.is_connected_to_photon() or player._replicator.has_authority():
		player.capture()
	else:
		Fusion.rpc_to_player(player._replicator.get_owner_id(), player.receive_capture)
	
	_chase_timer.stop()
	_lost_target = false
	
	state = State.DRAGGING
	set_destination(_delivery_point.global_position)

func _handle_dragging() -> void:
	if _navigation_agent.is_navigation_finished():
		if _navigation_agent.is_target_reached():
			_imprison_player()
		_handle_idle()
		return
	
	_handle_movement()

func _imprison_player() -> void:
	var player_id = _target_player._replicator.get_owner_id()
	
	if not Fusion.is_connected_to_photon() or _target_player._replicator.has_authority():
		_target_player.imprison(_prisoner_spawn.global_position)
	else:
		Fusion.rpc_to_player(
			player_id,
			_target_player.receive_imprison,
			_prisoner_spawn.global_position
		)
	
	GlobalEvents.notify_player_imprisoned(player_id)	
	
	_target_player = null
	_end_chase()

func _on_ragdoll_spawned(node: Node3D) -> void:
	_ragdoll = node as RigidBody3D
	_ragdoll.face.visible = true
	_switch_visible_body()
	
func _switch_visible_body() -> void:
	if not is_instance_valid(_ragdoll):
		return

	var stunned := state == State.STUNNED

	_body.visible = not stunned
	_collider.set_deferred("disabled", stunned)

	if stunned and _replicator.has_authority():
		_ragdoll.global_transform = global_transform
		_ragdoll.linear_velocity = Vector3.ZERO
		_ragdoll.angular_velocity = Vector3.ZERO

	_ragdoll.freeze = not stunned or not _replicator.has_authority()
	_ragdoll.set_deferred("collision_layer", 1 if stunned else 0)
	_ragdoll.set_deferred("collision_mask", 1 if stunned else 0)
	_ragdoll.visible = stunned

func stun(impulse: Vector3, duration: float, attacker_id: int) -> void:
	if not _replicator.has_authority():
		return

	if not is_instance_valid(_ragdoll):
		return

	if state == State.STUNNED:
		return

	if state == State.DRAGGING and is_instance_valid(_target_player):
		if _target_player._replicator.has_authority():
			_target_player.rescue()
		else:
			Fusion.rpc_to_player(
				_target_player._replicator.get_owner_id(),
				_target_player.receive_rescue
			)
	
	AudioManager.play_3d(AudioManager.SFX.ON_STUNNED, global_position)
	
	_pause_timer.stop()
	_chase_timer.stop()

	_target_player = null
	
	if attacker_id != -1:
			for player in get_tree().get_nodes_in_group("players"):
				if player is PlayerController and player._replicator.get_owner_id() == attacker_id:
					_target_player = player
					break
	
	_lost_target = false
	velocity = Vector3.ZERO

	state = State.STUNNED

	_ragdoll.apply_central_impulse(impulse)
	_knocked_timer.start(duration)
	
func _recover() -> void:
	if not _replicator.has_authority():
		return
	
	if state != State.STUNNED:
		return
	
	var stand := create_tween()
	stand.tween_property(_ragdoll, "rotation", Vector3.ZERO, 1.0)
	await stand.finished
	
	global_position = _ragdoll.global_position
	
	_ragdoll.linear_velocity = Vector3.ZERO
	_ragdoll.angular_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	
	state = State.IDLE
	
	if is_instance_valid(_target_player):
		_start_chase(_target_player)
	else:
		resume_patrol()

func request_stun(impulse: Vector3, duration: float, attacker_id: int) -> void:
	if _replicator.has_authority():
		stun.call_deferred(impulse, duration, attacker_id)
	else:
		Fusion.rpc_to_player(
			_replicator.get_owner_id(),
			receive_stun,
			impulse,
			duration,
			attacker_id
		)

@rpc("any_peer", "call_remote", "reliable")
func receive_stun(impulse: Vector3, duration: float, attacker_id: int) -> void:
	stun(impulse, duration, attacker_id)
