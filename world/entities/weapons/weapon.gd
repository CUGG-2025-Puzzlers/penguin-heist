class_name Weapon
extends HoldableEntity

enum ID {
	FISH,
	SQUID,
	JELLY,
}

@export var id: ID

func use() -> void:
	pass
