class_name ExtractionPoint
extends Area3D

var occupants: Dictionary[int, bool] = {}

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		occupants[body._replicator.get_owner_id()] = true
	
	if not (body is Valuable or body is FishWeapon):
		return
	
	if body.is_held or not body._replicator.has_authority():
		return
	
	GlobalEvents.request_add_cash(body.value)

func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		occupants.erase(body._replicator.get_owner_id())

	if not (body is Valuable or body is FishWeapon):
		return
	
	if not body._replicator.has_authority():
		return
	
	GlobalEvents.request_add_cash(-body.value)
