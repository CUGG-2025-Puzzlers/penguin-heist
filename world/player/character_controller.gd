
class_name PlayerController
extends CharacterBody3D
## Based on the ProtoController

@export var can_move    : bool = true
@export var has_gravity : bool = true
@export var can_jump    : bool = true
@export var can_sprint  : bool = false
@export var can_freefly : bool = false

@export_group("Speeds")
@export var look_speed    : float = 0.002
@export var base_speed    : float = 7.0
@export var jump_velocity : float = 4.5
@export var sprint_speed  : float = 10.0
@export var freefly_speed : float = 25.0

@export_group("Input Actions")
@export var input_left    : String = "input_left"
@export var input_right   : String = "input_right"
@export var input_forward : String = "input_forward"
@export var input_back    : String = "input_back"
@export var input_jump    : String = "input_jump"
@export var input_sprint  : String = "input_sprint"
@export var input_freefly : String = "input_freefly"

var mouse_captured : bool = false
var look_rotation : Vector2
var move_speed : float = 0.0
var freeflying : bool = false

@onready var _head           : Node3D    = %CharacterHead
@onready var _face           : Node3D    = %Face
@onready var _player_camera  : Camera3D  = %PlayerCamera
@onready var _hand           : Marker3D  = %Hand
@onready var _raycast        : RayCast3D = %InteractRay
@onready var _snowball_pos   : Marker3D  = %SnowballPos
@onready var _item_use_timer : Timer     = %ItemUseTimer
@onready var _knocked_timer  : Timer     = %KnockedTimer
@onready var _collider   : CollisionShape3D       = %CharacterCollider
@onready var _replicator : FusionSharedReplicator = %CharacterReplicator
@onready var _ragdoll_spawner : FusionSpawner = %RagdollSpawner

@export var waddle_step_distance: float = 1.8
var _waddle_distance: float = 0.0

var _pin_joint : PinJoint3D
var _drag_marker : Marker3D

var _ragdoll : RigidBody3D
@export var ragdoll_visible : bool = false:
	set(is_visible):
		ragdoll_visible = is_visible
		if is_node_ready():
			_switch_visible_body()

@onready var _headwear_socket: Marker3D = %HeadwearSocket
var equipped_headwear: Headwear

var current_interactable = null

@export var holding_valuable: bool = false

var held_item = null:
	set(value):
		held_item = value
		holding_valuable = value is Valuable

var can_throw : bool = true
var in_restricted_area  : bool = false

var state : int = State.STANDING

const maxSnowball = 3
var snowballCount = 0


var cursor_locked = true

var held_fish = null
var slapping = false



enum State {
	STANDING,
	KNOCKED,
	RECOVERING,
	CAPTURED
}

var display_name : String
var is_imprisoned: bool = false

#region Node Overrides

func _ready() -> void:
	if _replicator.has_authority():
		display_name = GameSettings.display_name
	
	_ragdoll_spawner.spawned.connect(_on_ragdoll_spawned)
	
	if Fusion.is_connected_to_photon() and _replicator.has_authority():
		_player_camera.make_current()
		_ragdoll = _ragdoll_spawner.spawn()
	
	_item_use_timer.timeout.connect(_on_item_use_timer_timeout)
	_knocked_timer.timeout.connect(recover)
	
	_check_input_mappings()
	look_rotation.y = rotation.y
	look_rotation.x = _head.rotation.x
	_face.visible = Fusion.is_connected_to_photon() and not _replicator.has_authority()
	
	if not Fusion.is_connected_to_photon() or _replicator.has_authority():
		update_snowball_counter()

func _physics_process(delta: float) -> void:
	# Prevent other players from controlling this character
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	
	if state != State.STANDING:
		return
	
	# If freeflying, handle freefly and nothing else
	if can_freefly and freeflying:
		_handle_freeflight(delta)
		return
	
	# Apply gravity to velocity
	if has_gravity:
		_handle_gravity(delta)

	# Apply jumping
	if can_jump:
		_handle_jump()

	# Modify speed based on sprinting
	_set_movement_speed()

	# Apply desired movement to velocity
	_handle_movement()
	
	# Use velocity to actually move
	move_and_slide()
	
	_update_waddle()
	
	_check_hover_collision()
	
	if Input.is_action_just_pressed("input_throw") and state == State.STANDING:
		_use_held_item()

func _unhandled_input(event: InputEvent) -> void:
	if state != State.STANDING:
		return
	
	# Prevent other players from controlling this character
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	
	# Look around
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_look(event.relative)
	
	# Toggle freefly mode
	if can_freefly and Input.is_action_just_pressed(input_freefly):
		if not freeflying:
			_enable_freefly()
		else:
			_disable_freefly()
	
	# Interact
	if event.is_action_pressed("interact"):
		activate()

#endregion

#region Movement

## Handles freeflight movement over a time delta
func _handle_freeflight(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector(input_left, input_right, input_forward, input_back)
	var motion: Vector3 = (_head.global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	motion *= freefly_speed * delta
	move_and_collide(motion)

## Handles gravity by modifying y velocity
## while the character is in the air
func _handle_gravity(delta: float) -> void:
	if is_on_floor():
		return
	
	velocity += get_gravity() * delta

## Handles jumping by setting y velocity
## when receiving jump input while on the floor
func _handle_jump() -> void:
	if not Input.is_action_just_pressed(input_jump) or not is_on_floor():
		return
	
	velocity.y = jump_velocity

## Sets movement speed based on sprint input
func _set_movement_speed() -> void:
	if can_sprint and Input.is_action_pressed(input_sprint):
		move_speed = sprint_speed
	else:
		move_speed = base_speed

## Handles movement by modifying x and z velocities
func _handle_movement() -> void:
	if not can_move:
		velocity.x = 0
		velocity.z = 0
		return
	
	var input_dir: Vector2 = Input.get_vector(input_left, input_right, input_forward, input_back)
	var move_dir: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if move_dir:
		velocity.x = move_dir.x * move_speed
		velocity.z = move_dir.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

@rpc("any_peer", "call_local", "reliable")
func _attach_to_guard() -> void:
	_drag_marker = get_tree().get_first_node_in_group("drag_marker") as Marker3D
	var guard := _drag_marker.get_parent() as NPC
	_pin_joint = _drag_marker.get_node("PinJoint")
	
	_ragdoll.global_basis = guard.global_basis * Basis(Vector3.RIGHT, deg_to_rad(-60))
	
	var head := _ragdoll.get_node("%CharacterHead") as Node3D
	var offset := _drag_marker.global_position - head.global_position
	
	_ragdoll.global_position += offset
	
	_pin_joint.node_a = _pin_joint.get_path_to(guard)
	_pin_joint.node_b = _pin_joint.get_path_to(_ragdoll)
	
## Rotate us to look around.
## Base of controller rotates around y (left/right). Head rotates around x (up/down).
## Modifies look_rotation based on rot_input, then resets basis and rotates by look_rotation.
func _rotate_look(rot_input: Vector2) -> void:
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	transform.basis = Basis()
	rotate_y(look_rotation.y)
	_head.transform.basis = Basis()
	_head.rotate_x(look_rotation.x)

## Enables the ability to fly around freely
## No gravity or collisions
func _enable_freefly() -> void:
	_collider.disabled = true
	freeflying = true
	velocity = Vector3.ZERO

## Disables the ability to fly around freely
## Re-enables collisions and possible gravity
func _disable_freefly() -> void:
	_collider.disabled = false
	freeflying = false

#endregion Movement

#region Input

## Checks if some Input Actions haven't been created.
## Disables functionality accordingly.
func _check_input_mappings() -> void:
	if can_move and not InputMap.has_action(input_left):
		push_error("Movement disabled. No InputAction found for input_left: " + input_left)
		can_move = false
	if can_move and not InputMap.has_action(input_right):
		push_error("Movement disabled. No InputAction found for input_right: " + input_right)
		can_move = false
	if can_move and not InputMap.has_action(input_forward):
		push_error("Movement disabled. No InputAction found for input_forward: " + input_forward)
		can_move = false
	if can_move and not InputMap.has_action(input_back):
		push_error("Movement disabled. No InputAction found for input_back: " + input_back)
		can_move = false
	if can_jump and not InputMap.has_action(input_jump):
		push_error("Jumping disabled. No InputAction found for input_jump: " + input_jump)
		can_jump = false
	if can_sprint and not InputMap.has_action(input_sprint):
		push_error("Sprinting disabled. No InputAction found for input_sprint: " + input_sprint)
		can_sprint = false
	if can_freefly and not InputMap.has_action(input_freefly):
		push_error("Freefly disabled. No InputAction found for input_freefly: " + input_freefly)
		can_freefly = false

#endregion

#region Items / Interactions

func _check_hover_collision() -> void:
	if not _raycast.is_colliding():
		_hide_current_prompt()
		return
	
	var collider: Object = _raycast.get_collider()
	if not collider:
		return
	
	if not (collider is InteractableEntity or collider is InteractableObject):
		collider = null

	if collider == current_interactable:
		return
	
	# TODO: Move prompt to player HUD
	_hide_current_prompt()

	if collider:
		current_interactable = collider
		current_interactable.show_prompt()

func _hide_current_prompt() -> void:
	if not current_interactable:
		return
		
	current_interactable.hide_prompt()
	current_interactable = null

func _use_held_item() -> void:
	# TODO: Refactor item use logic to individual item scripts and just call
	# held_item.use() or equivalent
	if held_item is Fish:
		held_item.slap(_raycast)
		return

	if held_item is Valuable:
		return #Maybe add throw function here?

	if not can_throw or snowballCount <= 0:
		return

	snowballCount -= 1
	update_snowball_counter()
	can_throw = false
	_item_use_timer.start()
	
	GlobalEvents.request_entity_spawn(Entity.ID.SNOWBALL, _snowball_pos)

func _on_item_use_timer_timeout() -> void:
	can_throw = true

func activate() -> void:
	var hit := _raycast.get_collider()

	if hit is Headwear:
		_hide_current_prompt()
		hit.interact(_headwear_socket, self)
		return

	if held_item:
		held_item.drop()
		held_item = null
		return

	if hit is InteractableEntity or hit is InteractableObject:
		_hide_current_prompt()
		hit.interact(_hand, self)

func pick_up(item: RigidBody3D) -> void:
	if item is Headwear:
		if is_instance_valid(equipped_headwear) and equipped_headwear != item:
			equipped_headwear.drop()
		equipped_headwear = item
		AudioManager.play_3d(AudioManager.SFX.WEAR_HAT, global_position)
		return

	if held_item:
		held_item.drop()
	
	held_item = item
	
	if item is Fish:
		AudioManager.play_3d(AudioManager.SFX.FISH_PICKUP, item.global_position)

#endregion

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
	
func _switch_visible_body():
	if not is_instance_valid(_ragdoll):
		return
	
	if (!ragdoll_visible):
		self.global_transform = _ragdoll.global_transform
	self.collision_layer = !ragdoll_visible
	self.collision_mask = !ragdoll_visible
	_collider.disabled = ragdoll_visible
	%Body.visible = !ragdoll_visible
	
	if (ragdoll_visible):
		_ragdoll.global_transform = global_transform
		_ragdoll.camera.rotation = Vector3(self.look_rotation.x, self.look_rotation.y, 0)
		print("Ragdoll camera rotation: " + str(_ragdoll.camera.rotation))
		print("Look rotation: " + str(self.look_rotation))
	_ragdoll.freeze = !ragdoll_visible
	_ragdoll.collision_layer = ragdoll_visible
	_ragdoll.collision_mask = ragdoll_visible
	_ragdoll.visible = ragdoll_visible

	if is_instance_valid(equipped_headwear):
		equipped_headwear.hand = get_headwear_socket()
	
	if Fusion.is_connected_to_photon() and _replicator.has_authority():
		if !ragdoll_visible:
			_player_camera.make_current()
		if ragdoll_visible:
			_ragdoll.camera.make_current()

func get_headwear_socket() -> Marker3D:
	if ragdoll_visible and is_instance_valid(_ragdoll):
		return _ragdoll.get_node_or_null("%HeadwearSocket") as Marker3D
	return _headwear_socket

func recover():
	state = State.RECOVERING
	var stand = create_tween()
	stand.tween_property(_ragdoll, "rotation", Vector3(0,0,0), 1.0)
	await stand.finished
	ragdoll_visible = false
	state = State.STANDING

func _on_ragdoll_spawned(node : Node3D) -> void:
	_ragdoll = node
	_ragdoll.face.visible = Fusion.is_connected_to_photon() and not _replicator.has_authority()
	_switch_visible_body()

func capture() -> void:
	if state != State.STANDING:
		return
	_drag_marker = get_tree().get_first_node_in_group("drag_marker") as Marker3D
	
	state = State.CAPTURED
	
	AudioManager.play_3d(AudioManager.SFX.CAPTURE, global_position)
	
	if held_item:
		held_item.drop()
		held_item = null
	
	velocity = Vector3.ZERO
	_hide_current_prompt()
	
	ragdoll_visible = true
	
	Fusion.rpc(_attach_to_guard)
	
	print("Player captured")

@rpc("any_peer", "call_local", "reliable")
func _release_player() -> void:
	_pin_joint.node_a = NodePath()
	_pin_joint.node_b = NodePath()

func imprison(pos: Vector3) -> void:
	Fusion.rpc(_release_player)
	_drag_marker = null
	
	ragdoll_visible = false
	global_position = pos
	global_rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	
	state = State.STANDING
	
	AudioManager.play_3d(AudioManager.SFX.IMPRISON, pos)

func rescue() -> void:
	if not _replicator.has_authority() or state != State.CAPTURED:
		return
	
	Fusion.rpc(_release_player)
	_drag_marker = null
	recover() 	

@rpc("any_peer", "call_remote", "reliable")
func receive_rescue() -> void:
	rescue()

func hide_current_prompt():
	if current_interactable:
		current_interactable.hide_prompt()
		current_interactable = null

func refill_snowballs() -> void:
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return

	if snowballCount < maxSnowball:
		AudioManager.play_3d(AudioManager.SFX.REFILL_SNOW, global_position)
		snowballCount = maxSnowball
		update_snowball_counter()

func update_snowball_counter() -> void:
	GlobalEvents.request_update_snowball_count(snowballCount, maxSnowball)

@rpc("any_peer", "call_remote", "reliable")
func receive_capture() -> void:
	if _replicator.has_authority():
		capture()

@rpc("any_peer", "call_remote", "reliable")
func receive_imprison(pos: Vector3) -> void:
	if _replicator.has_authority():
		imprison(pos)

func stun(impulse: Vector3, duration: float, _attacker_id: int) -> void:
	if not _replicator.has_authority():
		return

	if state == State.CAPTURED or not is_instance_valid(_ragdoll):
		return

	state = State.KNOCKED
	
	AudioManager.play_3d(AudioManager.SFX.ON_STUNNED, _ragdoll.global_position)
	
	ragdoll_visible = true
	_ragdoll.apply_central_impulse(impulse)
	_knocked_timer.start(duration)

func _update_waddle() -> void:
	var motion := get_position_delta()
	var distance := Vector2(motion.x, motion.z).length()

	if not is_on_floor() or distance < 0.001:
		_waddle_distance = 0.0
		return

	_waddle_distance += distance
	if _waddle_distance >= waddle_step_distance:
		_waddle_distance -= waddle_step_distance
		AudioManager.play_3d(AudioManager.SFX.WADDLE_STEP, global_position)

		if item:
			current_interactable = item
			current_interactable.show_prompt()

func hide_current_prompt():
	if current_interactable:
		current_interactable.hide_prompt()
		current_interactable = null

func _ready() -> void:
	update_snowball_counter()


func snowballThrow():
	if Input.is_action_just_released("input_throw") && can_throw:
		var snowballins = snowball.instantiate()
		
		if snowballCount <= 0:
			return
		
		snowballCount -= 1
		update_snowball_counter()
		snowballins.position = $ProtoController/Head/snowballpos.global_position
		get_tree().current_scene.add_child(snowballins)
		
		can_throw = false
		$ProtoController/item_use_timer.start()
		
		var force = -0.5
		var upDirection = 0.05
		
		var playerRotation = $ProtoController/Head.global_transform.basis.z.normalized()
		
		snowballins.apply_central_impulse(playerRotation * force + Vector3(0, upDirection, 0))
		

func _on_item_use_timer_timeout():

	can_throw = true

func activate():
	if held_fish:
		held_fish.drop()
		held_fish = null
		return

	if not raycast.is_colliding():
		return

	var hit = raycast.get_collider()
	if hit == null:
		return

	var item = hit.get_parent()
	if item and item.has_method("pick_up"):
		hide_current_prompt()
		held_fish = item
		item.pick_up($ProtoController/Head/Camera3D)

func _unhandled_input(event):
	if event.is_action_pressed("interact"):
		activate()


func slap():
	if slapping:
		return

	slapping = true
	var swing = create_tween()
	swing.tween_property(held_fish, "rotation_degrees:y", 180.0 + 65.0, 0.10)
	swing.tween_property(held_fish, "rotation_degrees:y", 180.0, 0.18)

	raycast.force_raycast_update()
	var target = raycast.get_collider()

	if target is RigidBody3D and raycast.global_position.distance_to(raycast.get_collision_point()) < 2.5:
		target.apply_central_impulse(-raycast.global_basis.z * 8.0)

	await swing.finished
	slapping = false


