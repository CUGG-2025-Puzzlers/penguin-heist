class_name NPC
extends CharacterBody3D

@export var movement_speed: float = 3.0
@export var can_move      : bool = true
@export var has_gravity   : bool = true

@onready var _replicator: FusionSharedReplicator = %NPCReplicator
@onready var _navigation_agent: NavigationAgent3D = %NavigationAgent3D

enum State {
	IDLE,
	PATROL,
	INVESTIGATING,
	CHASING,
	STUNNED
}

var state: State = State.IDLE

func _physics_process(delta: float) -> void:
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	
	# Apply gravity to velocity
	if has_gravity:
		_handle_gravity(delta)
	
	_handle_movement()
	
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

func set_destination(destination: Vector3) -> void:
	_navigation_agent.target_position = destination
