class_name Fish
extends Item
@export var value : int = 5

var slapping : bool

func slap(raycast: RayCast3D) -> void:
	if slapping:
		return
	
	slapping = true
	
	var start_rotation := rotation_degrees.y
	var swing := create_tween()
	swing.tween_property(self, "rotation_degrees:y", start_rotation + 360.0, 0.20)
	raycast.force_raycast_update()
	var target = raycast.get_collider()
	
	if raycast.is_colliding():
		var distance := raycast.global_position.distance_to(raycast.get_collision_point())
		if distance < 2.5:
			var impulse := -raycast.global_basis.z * 8.0
			if target is NPC or target is PlayerController:
				target.request_stun(impulse, 4.0, _replicator.get_owner_id())
				AudioManager.play_3d(AudioManager.SFX.FISH_SLAP, raycast.get_collision_point())
			elif target is RigidBody3D:
				target.apply_central_impulse(impulse)
				AudioManager.play_3d(AudioManager.SFX.FISH_SLAP, raycast.get_collision_point())
	
	await swing.finished
	slapping = false
