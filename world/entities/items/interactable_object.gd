class_name InteractableObject
extends Node3D

@onready var prompt: Label3D = get_node("LockPrompt" if has_node("LockPrompt") else "%Label3D")

func show_prompt():
	prompt.visible = true
	
func hide_prompt():
	prompt.visible = false
