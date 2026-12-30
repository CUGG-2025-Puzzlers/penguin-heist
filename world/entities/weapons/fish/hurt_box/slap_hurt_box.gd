class_name SlapHurtBox
extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Ignore self collisions
	if body == owner:
		return
	
	# Smack around rigid body objects
	var rigid_body = body as RigidBody3D
	if rigid_body:
		print("Slapped rigid body: %s" % body.name)
		# TODO: Apply impulse
		return
	
	# TODO: Merge into one once NPC and Player derive from the same controller
	# Stun players
	var player_body = body as PlayerController
	if player_body:
		print("Slapped player: %s" % player_body.display_name)
		# TODO: Apply stun
		return
	
	# Stun NPCs
	var npc_body = body as NPC
	if npc_body:
		print("Slapped NPC: %s" % npc_body.name)
		# TODO: Apply stun
		return
