class_name PlayerAnimator
extends AnimationPlayer

@onready var _replicator: FusionSharedReplicator = %CharacterReplicator

const SLAP_ANIMATION: String = "slap"

func _ready() -> void:
	if _replicator.has_authority():
		GlobalEvents.slap_animation_requested.connect(_on_slap_animation_requested)

func _on_slap_animation_requested() -> void:
	play(SLAP_ANIMATION)
