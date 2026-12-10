
class_name Snowball
extends Entity

@export var launch_speed: float = 1

#region Node Overrides

func _ready() -> void:
	body_entered.connect(_on_body_entered)

#endregion

#region Entity Overrides

func on_spawn(marker: Marker3D, _target: Node3D = null) -> void:
	# Launch this snowball in the forward direction of its marker
	add_collision_exception_with(SceneContext.local_player)
	global_position = marker.global_position
	var launch_direction: Vector3 = -marker.global_basis.z
	_launch(launch_direction)

#endregion

#region Event Handlers

func _on_body_entered(_body: Node) -> void:
	if _body is PlayerController:
		if not Fusion.is_connected_to_photon() or _body._replicator.has_authority():
			_body.snowball_hit(self.linear_velocity)
		else:
			Fusion.rpc_to_player(_body._replicator.get_owner_id(), _body.receive_snowball_hit, self.linear_velocity)
	
	if _body is NPC:
		if _body._replicator.has_authority():
			_body.snowball_hit.call_deferred(linear_velocity)
		else:
			Fusion.rpc_to_player(
				_body._replicator.get_owner_id(),
				_body.receive_snowball_hit,
				linear_velocity
			)
	if not Fusion.is_connected_to_photon() or not _spawner:
		queue_free()
		return
	
	despawn()

#endregion

## Launch this snowball in the given direction using the physics engine
## to allow for proper replication through Fusion
func _launch(direction: Vector3) -> void:
	apply_central_impulse(direction * launch_speed)
