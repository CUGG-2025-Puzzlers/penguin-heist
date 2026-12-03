extends Node3D
class_name Interactable

@onready var prompt: Label3D = %Label3D
@onready var _replicator: FusionSharedReplicator = %Replicator

func _ready() -> void:
	_replicator.authority_changed.connect(_on_authority_changed)
	_replicator.authority_requested.connect(_on_authority_requested)

func _on_authority_changed(_has_authority: bool) -> void:
	# Do nothing if authority has changed to some owner
	if _replicator.get_owner_id() != -1:
		return
	
	# Only the master client should claim authority of orphaned objects
	if not Fusion.is_master_client():
		return
	
	_replicator.want_authority(true)

func _on_authority_requested(_id: int) -> bool:
	return true

func show_prompt():
	prompt.visible = true
	
func hide_prompt():
	prompt.visible = false
