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

const INTERACTION_LAYER: int = 1 << 1

var _is_held: bool

func _ready() -> void:
	_interaction_area.interacted_with.connect(_on_interacted_with)
	_replicator.authority_requested.connect(_on_authority_requested)
	_replicator.authority_response.connect(_on_authority_response)
	
	_is_held = false

## Signal handler for when this loot has been interacted with
func _on_interacted_with() -> void:
	if _replicator.has_authority():
		_pick_up()
		return
	
	# Requests authority over this loot before picking it up
	_request_authority()

## Signal handler for when authority has been requested over this loot
func _on_authority_requested(_requester_id: int) -> bool:
	# Grants authority only if this loot is not already held
	return not _is_held

## Signal handler for when an authority response has been received
func _on_authority_response(accepted: bool) -> void:
	if not accepted:
		return
	
	# Initiates pickup only if the authority request was granted
	if _replicator.has_authority():
		_pick_up()

## Requests authority over this loot
func _request_authority() -> void:
	_replicator.want_authority(true)

## Releases authority over this loot
func _release_authority() -> void:
	_replicator.want_authority(false)

## Sets the held state of this loot to true and requests that it be picked up
func _pick_up() -> void:
	_is_held = true
	collision_layer = 0
	
	GlobalEvents.request_loot_pickup(self)

## Sets the held state of this loot to false and requests that it be released
func release() -> void:
	_is_held = false
	collision_layer = INTERACTION_LAYER
	
	_release_authority()
	GlobalEvents.request_loot_release(self)
