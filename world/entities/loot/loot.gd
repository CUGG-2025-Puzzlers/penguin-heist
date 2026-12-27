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
	FISH,
	JELLY,
	SQUID,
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
