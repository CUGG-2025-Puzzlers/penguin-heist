class_name InteractionArea
extends Area3D

signal interacted_with()

func interact() -> void:
	interacted_with.emit()
