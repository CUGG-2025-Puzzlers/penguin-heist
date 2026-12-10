extends StaticBody3D




@onready var pickup_area: Area3D = %PickupArea


func _physics_process(_delta: float) -> void:
	for body in pickup_area.get_overlapping_bodies():
		var current_node: Node = body
		while current_node != null:
			if current_node.has_method("refill_snowballs"):
				current_node.refill_snowballs()
				break
			current_node = current_node.get_parent()
