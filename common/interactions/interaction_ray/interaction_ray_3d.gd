class_name InteractionRay3D
extends RayCast3D

signal interaction_area_entered(area: InteractionArea3D)
signal interaction_area_exited()

var area: InteractionArea3D = null

func _physics_process(_delta: float) -> void:
	var colliding_area = _get_colliding_area()
	
	# Entered a new interaction area
	if colliding_area and colliding_area != area:
		_enter_interaction_area(colliding_area)
		return
	
	# Exited the current interaction area
	if not colliding_area and area:
		_exit_interaction_area()

func _get_colliding_area() -> InteractionArea3D:
	if not is_colliding():
		return null
	
	return get_collider() as InteractionArea3D

func _enter_interaction_area(colliding_area: InteractionArea3D) -> void:
	area = colliding_area
	interaction_area_entered.emit(area)

func _exit_interaction_area() -> void:
	area = null
	interaction_area_exited.emit()

## Interacts with the colliding interaction area. Does nothing if this raycast 
## is not colliding with an interaction area. 
func interact() -> void:
	if not area:
		return
	
	area.interact_with(owner)
