class_name InteractionArea3D
extends Area3D

@export var prompt: String

signal interacted_with()

const INTERACTION_LAYER = 1 << 1

## Emits a signal that this area has been interacted with
func interact_with() -> void:
	interacted_with.emit()

## Enables interaction with this area
func enable() -> void:
	collision_layer = INTERACTION_LAYER

## Disables interaction with this area
func disable() -> void:
	collision_layer = 0
