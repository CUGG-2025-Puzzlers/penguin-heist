class_name PlayerAnimator
extends AnimationPlayer

const SLAP_ANIMATION: String = "slap"

func _ready() -> void:
	GlobalEvents.slap_animation_requested.connect(_on_slap_animation_requested)

func _on_slap_animation_requested() -> void:
	play(SLAP_ANIMATION)
