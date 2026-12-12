class_name Cash
extends Valuable

func on_spawn(marker: Marker3D, target: Node3D = null) -> void:
	if target == null:
		print("Could not attach Cash to null target")
		return
	
	interact(marker, target)
