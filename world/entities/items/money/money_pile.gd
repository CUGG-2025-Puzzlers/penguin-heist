class_name MoneyPile
extends InteractableEntity

@export var count : int = 5

func interact(hand: Marker3D, player: CharacterBody3D) -> void:
	GlobalEvents.request_bound_entity_spawn(Entity.ID.MONEY_STACK, hand, player)
	
	if _replicator.has_authority():
		take_cash()
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), take_cash)

@rpc("any_peer", "call_remote", "reliable")
func take_cash():
	count -= 1
	if count <= 0:
		despawn()
