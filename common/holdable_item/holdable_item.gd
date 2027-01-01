class_name HoldableItem
extends Node3D

signal pickup_attempted(character: PlayerController)

@onready var _interaction_area: InteractionArea3D = %InteractionArea

var is_held: bool = false

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)

#region Interaction

## Signal handler for when this item has been interacted with
func _on_interacted_with(character: PlayerController) -> void:
	# Signal that this item has been attempted to be picked up
	pickup_attempted.emit(character)

## Sets the held state of this item to true
func pick_up() -> void:
	is_held = true
	_interaction_area.disable()

## Sets the held state of this item to false
func release() -> void:
	is_held = false
	_interaction_area.enable()

## Changes the default interaction prompt of this item
func change_prompt(new_prompt: String) -> void:
	_interaction_area.prompt = new_prompt

#endregion
