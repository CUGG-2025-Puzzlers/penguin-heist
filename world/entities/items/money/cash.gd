class_name Cash
extends Item

@export var value : int = 200

func on_spawn(marker: Marker3D, target: Node3D = null) -> void:
	if target == null:
		print("Could not attach Cash to null target")
		return
	
	interact(marker, target)
