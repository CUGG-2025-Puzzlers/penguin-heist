class_name Loot
extends RigidBody3D

enum Category {
	KEY_ITEM,
	WEAPON,
	CURRENCY,
	TECHNOLOGY,
	TREASURE,
}

enum ID {
	KEY_CARD,
	VAULT_KEY,
	CURRENCY_PILE,
	CURRENCY_SINGLE,
	RAM_STICK,
	GRAPHICS_CARD,
	NECKLACE,
	GOLD_BAR,
	GEM,
	CROWN,
}

@onready var _holdable_item: HoldableItem = %HoldableItem

var _value: int = -1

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

## Sets this loot's value. Can only be set once
func set_value(new_value: int) -> void:
	if _value >= 0:
		push_warning("Loot value already set.")
		return
	
	if new_value < 0:
		push_error("Loot value must be non-negative")
	
	_value = new_value

## Gets this loot's value
func get_value() -> int:
	return _value
