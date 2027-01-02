class_name VaultKey
extends KeyItem

@export var door_id: int

func _ready() -> void:
	super._ready()
	
	_holdable_item.change_prompt("pick up vault key #%d" % door_id)

func consume() -> void:
	queue_free()
