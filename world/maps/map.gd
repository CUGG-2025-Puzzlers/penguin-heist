@abstract
class_name Map
extends Node3D

@export var _player_spawn_markers: Array[Marker3D]
@export var _fish_spawn_markers: Array[Marker3D]
@export var _money_spawn_markers: Array[Marker3D]

enum ID {
	NONE,
	TEST,
	GAME_LOBBY,
	BANK,
}

func _ready() -> void:
	# Requests that the player be spawned once the map is added to the tree
	var player_spawn_pos = _get_random_spawn_position(_player_spawn_markers)
	GlobalEvents.request_player_spawn(player_spawn_pos)
	if Fusion.is_master_client():
		_spawn_entity(Entity.ID.FISH, _fish_spawn_markers)
		_spawn_entity(Entity.ID.MONEY_PILE, _money_spawn_markers)

## Returns the position of a random Marker3D from the given list
## Returns Vector3.Zero if there are no markers to choose from
func _get_random_spawn_position(markers: Array[Marker3D]) -> Vector3:
	if markers.size() == 0:
		return Vector3.ZERO
	
	var index = randi() % markers.size()
	return markers[index].global_position

func _spawn_entity(entity_id: Entity.ID, markers: Array[Marker3D]) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	var count: int = markers.size()
	
	print("Spawning %d of %s" % [count, entity_name])
	for i: int in range(count):
		print("%s #%d" % [entity_name, i + 1])
		GlobalEvents.request_entity_spawn(Entity.ID.FISH, markers[i])
