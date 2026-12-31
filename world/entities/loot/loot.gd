class_name Loot
extends HoldableEntity

enum Category {
	KEY_ITEM,
	WEAPON,
	CURRENCY,
	TECHNOLOGY,
	TREASURE,
}

enum ID {
	CURRENCY_PILE,
	CURRENCY_SINGLE,
	RAM_STICK,
	GRAPHICS_CARD,
	NECKLACE,
	GOLD_BAR,
	GEM,
	CROWN,
}

@export var id: ID

var _value: int = -1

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
