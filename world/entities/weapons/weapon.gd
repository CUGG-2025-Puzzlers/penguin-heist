class_name Weapon
extends RigidBody3D

enum ID {
	FISH,
	SQUID,
	JELLY,
}

@onready var _holdable_item: HoldableItem = %HoldableItem

func _ready() -> void:
	_holdable_item.picked_up.connect(_on_picked_up)
	_holdable_item.released.connect(_on_released)

#region Interaction

## Signal handler for when this holdable item has been successfully picked up
func _on_picked_up() -> void:
	GlobalEvents.request_item_pickup(_holdable_item)

## Signal handler for when this holdable item has been successfully released
func _on_released() -> void:
	GlobalEvents.request_item_release(_holdable_item)

#endregion

func use() -> void:
	pass
