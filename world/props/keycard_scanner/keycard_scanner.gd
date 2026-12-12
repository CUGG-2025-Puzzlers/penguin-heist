class_name KeycardScanner
extends Area3D
## walk up to it to open the gate

## off for the exit sensor on the inside
@export var needs_keycard: bool = true

func _ready() -> void:
	body_entered.connect(_on_body_entered)

# only your own player, so each walk-up sends this once
func _on_body_entered(body: Node3D) -> void:
	if not body is PlayerController:
		return
	if Fusion.is_connected_to_photon() and not body._replicator.has_authority():
		return
	if needs_keycard and not body.held_item is Keycard:
		return

	GlobalEvents.request_gate_open()
