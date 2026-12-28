class_name LootMarker
extends ItemMarker3D

@export var loot_id: Loot.ID

func spawn_item() -> void:
	GlobalEvents.request_loot_spawn(loot_id, self,  0)

# TODO: Loot markers should have a weighting system for what kind of loot
#		they can spawn
