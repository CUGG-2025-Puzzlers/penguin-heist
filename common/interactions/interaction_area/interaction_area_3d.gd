class_name InteractionArea3D
extends Area3D

@export var prompt: String

signal interacted_with()

func interact_with() -> void:
	interacted_with.emit()
