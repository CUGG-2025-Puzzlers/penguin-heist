extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if not (body is Cash or body is Fish):
		return
	
	if body.is_held or not body.replicator.has_authority():
		return
	
	GlobalEvents.request_add_cash(body.value)

func _on_body_exited(body: Node3D) -> void:
	if not (body is Cash or body is Fish):
		return
	
	if not body.replicator.has_authority():
		return
	
	GlobalEvents.request_add_cash(-body.value)
