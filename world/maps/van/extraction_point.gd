extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body is not Cash or not body.replicator.has_authority():
		return
		
	print("Cash entered extraction point")
	#TODO: emit function to add quota, maybe replicated?
