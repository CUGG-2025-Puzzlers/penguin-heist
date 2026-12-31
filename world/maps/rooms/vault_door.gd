class_name VaultDoor
extends Node3D

@export var id: int

@onready var _replicator: FusionSharedReplicator = %Replicator
@onready var _interaction_area: InteractionArea3D = %InteractionArea
@onready var _animation_player: AnimationPlayer = %AnimationPlayer
@onready var _vault_label: Label3D = %VaultLabel

const ANIM_SPIN_HANDLE: String = "spin_handle"
const ANIM_SWING_OPEN: String = "swing_open"

var _awaiting_authority: bool = false
var _waiting_character: PlayerController = null

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)
	_vault_label.text = "Vault %d" % id

## Signal handler for when the replicator's authority has changed
func _on_authority_changed(has_authority: bool) -> void:
	# Transfer authority to master client if orphaned
	if _replicator.get_owner_id() == -1 and Fusion.is_master_client():
		_replicator.want_authority(true)
	
	# Try to open if we were waiting for authority first
	if _awaiting_authority and has_authority:
		_try_open(_waiting_character)
		_awaiting_authority = false
		_waiting_character = null

func _on_interacted_with(character: PlayerController) -> void:
	if _replicator.has_authority():
		_try_open(character)
	
	# Requests authority over this item before picking it up
	if not _replicator.has_authority():
		_replicator.want_authority(true)
		_awaiting_authority = true
		_waiting_character = character
		return

func _try_open(character: PlayerController) -> void:
	# Check if the interacting character is hold a vault key
	var vault_key: VaultKey = character.get_held_item() as VaultKey
	if vault_key == null:
		return
	
	# Check if this key opens this door
	if vault_key.door_id != id:
		return
	
	# TODO: Consume Key
	#		Character needs to know they're no longer holding the key
	#		Key needs to be despawned
	
	# Disable further interaction (unless we want to be able to close)
	_interaction_area.disable()
	
	# Play opening animation
	_animation_player.play(ANIM_SPIN_HANDLE)
	await _animation_player.animation_finished
	_animation_player.play(ANIM_SWING_OPEN)
