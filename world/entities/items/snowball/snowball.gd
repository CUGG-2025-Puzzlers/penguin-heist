
class_name Snowball
extends Entity

@export var launch_speed: float = 1

var thrower_id: int = -1

#region Node Overrides

func _ready() -> void:
	body_entered.connect(_on_body_entered)

#endregion

#region Entity Overrides

func on_spawn(marker: Marker3D, _target: Node3D = null) -> void:
	# Launch this snowball in the forward direction of its marker
	add_collision_exception_with(SceneContext.local_player)
	thrower_id = SceneContext.local_player._replicator.get_owner_id()
	global_position = marker.global_position
	var launch_direction: Vector3 = -marker.global_basis.z
	_launch(launch_direction)

#endregion

#region Event Handlers

func _on_body_entered(_body: Node) -> void:
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	
	#NOTE: Different impulse, not sure why but it makes it feel more similar
	if _body is PlayerController:
		_body.request_stun(linear_velocity * 0.7, 2.3, thrower_id)
	
	if _body is NPC:
		_body.request_stun(linear_velocity * 0.4, 2.3, thrower_id)
	
	if _body is PlayerController or _body is NPC:
		AudioManager.play_3d(AudioManager.SFX.SNOWBALL_HIT, global_position)
	
	despawn()

#endregion

## Launch this snowball in the given direction using the physics engine
## to allow for proper replication through Fusion
func _launch(direction: Vector3) -> void:
	apply_central_impulse(direction * launch_speed)
