extends Node3D
class_name Interactable

@onready var prompt: Label3D = %Label3D
@onready var _replicator: FusionSharedReplicator = %Replicator

func _ready() -> void:
	_replicator.authority_requested.connect(_on_authority_requested)

func _on_authority_requested(_id: int) -> bool:
	return true

func show_prompt():
	prompt.visible = true
	
func hide_prompt():
	prompt.visible = false
