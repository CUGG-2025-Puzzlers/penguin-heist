class_name HoldableItem
extends Node3D

signal picked_up()
signal released()

@export var _body: RigidBody3D
@export var _replicator: FusionSharedReplicator
@onready var _interaction_area: InteractionArea3D = %InteractionArea

const ENVIRONMENT_LAYER: int = 1 << 0

var _is_held: bool = false
var _awaiting_authority: bool = false

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)
	
	if _replicator:
		_replicator.authority_changed.connect(_on_authority_changed)
		_update_physics_authority()
	else:
		push_warning("No Fusion Replicator set for this item. Ignoring authority.")
	
	if not _body:
		push_warning("No RigidBody set for this item. Ignoring physics.")

#region Authority

## Signal handler for when the replicator's authority has changed
func _on_authority_changed(has_authority: bool) -> void:
	# Transfer authority to master client if orphaned
	if _replicator.get_owner_id() == -1 and Fusion.is_master_client():
		_replicator.want_authority(true)
	
	_update_physics_authority()
	
	# Pick up if we were waiting for authority first
	if _awaiting_authority and has_authority:
		_pick_up()

## Updates physics to only be handled by the authoritative client
func _update_physics_authority() -> void:
	# No collisions if we have no authority over the object
	if not _replicator.has_authority():
		_disable_collisions()
		return
	
	# Re-enable collisions if the item is not being held
	if not _is_held:
		_enable_collisions()

#endregion

#region Interaction

## Signal handler for when this item has been interacted with
func _on_interacted_with() -> void:
	# Attempt to pick up this item when interacting with it
	_attempt_pickup()

## Signal handler for when this loot has been interacted with
func _attempt_pickup() -> void:
	# No interaction if this item is already being held
	if _is_held:
		return
	
	# Requests authority over this item before picking it up
	if _replicator and not _replicator.has_authority():
		_replicator.want_authority(true)
		_awaiting_authority = true
		return
	
	_pick_up()

## Sets the held state of this item to true
func _pick_up() -> void:
	_is_held = true
	_interaction_area.disable()
	
	if _body:
		_body.freeze = true
		_disable_collisions()
	
	picked_up.emit()

## Sets the held state of this item to false
func release() -> void:
	_is_held = false
	_interaction_area.enable()
	
	if _body:
		_body.freeze = false
		_enable_collisions()
	
	released.emit()

#endregion

## Removes all layers from RigidBody collision layer and mask
func _disable_collisions() -> void:
	if not _body:
		return
	
	_body.collision_layer = 0
	_body.collision_mask = 0

## Adds base RigidBody collision layer(s) and mask(s)
func _enable_collisions() -> void:
	if not _body:
		return
	
	_body.collision_layer = ENVIRONMENT_LAYER
	_body.collision_mask = ENVIRONMENT_LAYER
