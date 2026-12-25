class_name Loot
extends RigidBody3D

enum Category {
	KEY_ITEM,
	WEAPON,
	CURRENCY,
	TECHNOLOGY,
	TREASURE,
}

enum ID {
	KEY_CARD,
	VAULT_KEY,
	FISH,
	JELLY,
	SQUID,
	CURRENCY_PILE,
	CURRENCY_SINGLE,
	RAM_STICK,
	GRAPHICS_CARD,
	NECKLACE,
	GOLD_BAR,
	GEM,
	CROWN,
}

@onready var _replicator: FusionSharedReplicator = %Replicator
@onready var _interaction_area: InteractionArea3D = %InteractionArea

const ENVIRONMENT_LAYER: int = 1 << 0
const INTERACTION_LAYER: int = 1 << 1

var _is_held: bool:
	set(value):
		_is_held = value
		if value:
			_replicator.root_interpolation_mode = FusionReplicator.FORECAST
		else:
			_replicator.root_interpolation_mode = FusionReplicator.NONE

var _awaiting_authority: bool

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)
	_replicator.authority_changed.connect(_on_authority_changed)
	
	_is_held = false
	_awaiting_authority = false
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

## Updates physics to only be handled by the authoritative client
func _update_physics_authority() -> void:
	if not _replicator.has_authority():
		gravity_scale = 0
		_disable_collisions()
		return
	
	gravity_scale = 1
	if not _is_held:
		_enable_collisions()

#endregion

#region Interaction

## Signal handler for when this loot has been interacted with
func _on_interacted_with() -> void:
	# No interaction if this item is already being held
	if _is_held:
		return
	
	# Requests authority over this loot before picking it up
	if not _replicator.has_authority():
		_replicator.want_authority(true)
		_awaiting_authority = true
		return
	
	_pick_up()

## Sets the held state of this loot to true and requests that it be picked up
func _pick_up() -> void:
	_is_held = true
	freeze = true
	_disable_collisions()
	_interaction_area.collision_layer = 0
	
	GlobalEvents.request_loot_pickup(self)

## Sets the held state of this loot to false and requests that it be released
func release() -> void:
	_is_held = false
	freeze = false
	_enable_collisions()
	_interaction_area.collision_layer = INTERACTION_LAYER
	
	GlobalEvents.request_loot_release(self)

#endregion

## Removes all layers from collision layer and mask
func _disable_collisions() -> void:
	collision_layer = 0
	collision_mask = 0

## Adds base collision layer(s) and mask(s)
func _enable_collisions() -> void:
	collision_layer = ENVIRONMENT_LAYER
	collision_mask = ENVIRONMENT_LAYER
