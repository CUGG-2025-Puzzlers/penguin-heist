class_name Entity
extends RigidBody3D

enum ID {
	MONEY_PILE,
	MONEY_STACK,
	SNOWBALL,
	FISH,
	JELLY,
	SQUID,
	CONE,
	COWBOY_HAT,
	PIRATE_HAT,
	PIXEL_SUNGLASSES,
	PROPELLER_HAT,
	SANTA_HAT,
	SECURITY_HAT,
	TOP_HAT,
	WIZARD_HAT,
	RAM,
	GRAPHICS_CARD,
	PEARL_NECKLACE,
	GOLD_BAR,
	GEM,
	CROWN,
	KEYCARD,
}

@onready var _replicator: FusionSharedReplicator = %Replicator

const AUTO_DESPAWN_Y_LEVEL: float = -5.0

func _ready() -> void:
	_replicator.authority_changed.connect(_on_authority_changed)
	_replicator.authority_requested.connect(_on_authority_requested)

func _process(_delta: float) -> void:
	if global_position.y < AUTO_DESPAWN_Y_LEVEL:
		despawn()

#region Authority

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

#endregion

#region Spawning

func on_spawn(_marker: Marker3D, _target: Node3D = null) -> void:
	pass

func despawn():
	# Simple queue_free when not connected to photon
	if not Fusion.is_connected_to_photon():
		print("Not connected to Photon. Simply queueing free to despawn")
		queue_free()
		return
	
	# Only the owner can request to despawn this snowball
	if not _replicator.has_authority():
		return
	
	GlobalEvents.request_entity_despawn(self)

#endregion
