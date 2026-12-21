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

@onready var _interaction_area: InteractionArea = %InteractionArea

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)

func _on_interacted_with() -> void:
	_pick_up()

func _pick_up() -> void:
	pass
