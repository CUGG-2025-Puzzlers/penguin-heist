class_name HoldableEntity
extends RigidBody3D

@onready var _replicator: FusionSharedReplicator = %Replicator
@onready var _holdable_item: HoldableItem = %HoldableItem

var _default_layer: int
var _default_mask: int

var _awaiting_authority: bool = false

func _ready() -> void:
	_holdable_item.pickup_attempted.connect(_on_pickup_attempted)
	_replicator.authority_changed.connect(_on_authority_changed)
	
	_default_layer = collision_layer
	_default_mask = collision_mask
	_update_physics_authority()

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
		_awaiting_authority = false

	Fusion.load_scene

## Updates physics to only be handled by the authoritative client
func _update_physics_authority() -> void:
	# No collisions if we have no authority over the object
	if not _replicator.has_authority():
		_disable_collisions()
		return
	
	# Re-enable collisions if the item is not being held
	if not _holdable_item.is_held:
		_enable_collisions()

#endregion

#region Interaction

## Signal handler for when this loot has been interacted with
func _on_pickup_attempted(_character: PlayerController) -> void:
	# No interaction if this item is already being held
	if _holdable_item.is_held:
		return
	
	# Requests authority over this item before picking it up
	if not _replicator.has_authority():
		_replicator.want_authority(true)
		_awaiting_authority = true
		return
	
	_pick_up()

## Sets the held state of this item to true
func _pick_up() -> void:
	freeze = true
	_disable_collisions()
	_holdable_item.pick_up()
	
	GlobalEvents.request_entity_pickup(self)

## Sets the held state of this item to false
func release() -> void:
	freeze = false
	_enable_collisions()
	_holdable_item.release()
	
	GlobalEvents.request_entity_release(self)

#endregion

## Removes all layers from RigidBody collision layer and mask
func _disable_collisions() -> void:
	collision_layer = 0
	collision_mask = 0

## Resets RigidBody collision layer(s) and mask(s) to defaults
func _enable_collisions() -> void:
	collision_layer = _default_layer
	collision_mask = _default_mask
