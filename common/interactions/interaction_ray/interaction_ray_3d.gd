class_name InteractionRay3D
extends RayCast3D

signal interaction_area_entered()
signal interaction_area_exited()

var within_interaction_area: bool

func _physics_process(_delta: float) -> void:
	if _is_colliding_with_interaction_area():
		_enter_interaction_area()
	else:
		_exit_interaction_area()

func _is_colliding_with_interaction_area() -> bool:
	return is_colliding() and get_collider() is InteractionArea3D

func _enter_interaction_area() -> void:
	within_interaction_area = true
	interaction_area_entered.emit()

func _exit_interaction_area() -> void:
	within_interaction_area = false
	interaction_area_exited.emit()

func interact() -> void:
	if not _is_colliding_with_interaction_area():
		return
	
	var interaction_area: InteractionArea3D = get_collider() as InteractionArea3D
	interaction_area.interact_with()
