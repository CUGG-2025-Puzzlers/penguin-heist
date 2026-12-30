class_name SlapHurtBox
extends Area3D

@export var impulse_magnitude: float = 8.0
@export var stun_time: float = 4.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Ignore self collisions
	if body == owner:
		return
	
	var impulse: Vector3 = global_basis.x * impulse_magnitude
	
	# Smack around rigid body objects
	var rigid_body = body as RigidBody3D
	if rigid_body:
		rigid_body.apply_central_impulse(impulse)
		AudioManager.play_3d(AudioManager.SFX.FISH_SLAP, body.global_position)
		return
	
	# TODO: Merge into one once NPC and Player derive from the same controller
	# Stun players
	var player_body = body as PlayerController
	if player_body:
		player_body.request_stun(impulse, stun_time, Fusion.get_local_player_id())
		AudioManager.play_3d(AudioManager.SFX.FISH_SLAP, body.global_position)
		return
	
	# Stun NPCs
	var npc_body = body as NPC
	if npc_body:
		npc_body.request_stun(impulse, stun_time, Fusion.get_local_player_id())
		AudioManager.play_3d(AudioManager.SFX.FISH_SLAP, body.global_position)
		return
