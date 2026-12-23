class_name LootMarker
extends Marker3D

func spawn_loot() -> void:
	GlobalEvents.request_loot_spawn(Loot.ID.JELLY, self)

# TODO: Loot markers should have a weighting system for what kind of loot
#		they can spawn
