class_name InteractionArea3D
extends Area3D

@export var prompt: String

# TODO: Change the type to generic character controller once NPCs and players
#		inherit from the same class to allow NPCs to interact with things too
signal interacted_with(character: PlayerController)

const INTERACTION_LAYER = 1 << 1

## Emits a signal that this area has been interacted with
func interact_with(character: PlayerController) -> void:
	interacted_with.emit(character)

## Enables interaction with this area
func enable() -> void:
	collision_layer = INTERACTION_LAYER

## Disables interaction with this area
func disable() -> void:
	collision_layer = 0
