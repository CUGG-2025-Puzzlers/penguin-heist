class_name InteractionRay3D
extends RayCast3D

signal interaction_area_entered(area: InteractionArea3D)
signal interaction_area_exited()

var within_interaction_area: bool

func _physics_process(_delta: float) -> void:
	var interaction_collision: bool = _is_colliding_with_interaction_area()
	
	# Entered a new interaction area
	if interaction_collision and not within_interaction_area:
		var area: InteractionArea3D = get_collider() as InteractionArea3D
		_enter_interaction_area(area)
	
	# Exited the current interaction area
	if not interaction_collision and within_interaction_area:
		_exit_interaction_area()

func _is_colliding_with_interaction_area() -> bool:
	return is_colliding() and get_collider() is InteractionArea3D

func _enter_interaction_area(area: InteractionArea3D) -> void:
	within_interaction_area = true
	interaction_area_entered.emit(area)

func _exit_interaction_area() -> void:
	within_interaction_area = false
	interaction_area_exited.emit()

## Interacts with the colliding interaction area. Does nothing if this raycast 
## is not colliding with an interaction area. 
func interact() -> void:
	if not _is_colliding_with_interaction_area():
		return
	
	var area: InteractionArea3D = get_collider() as InteractionArea3D
	area.interact_with()
