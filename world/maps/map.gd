@abstract
class_name Map
extends Node3D

const VALUABLE_SPAWN_COUNT: int = 10
const VALUABLE_IDS: Array[Entity.ID] = [
	Entity.ID.RAM,
	Entity.ID.PEARL_NECKLACE,
]
## only stuff over $200 spawns in guarded place
const GUARDED_VALUABLE_IDS: Array[Entity.ID] = [
	Entity.ID.RAM,
	Entity.ID.PEARL_NECKLACE,
	Entity.ID.GRAPHICS_CARD,
	Entity.ID.GOLD_BAR,
	Entity.ID.GEM,
	Entity.ID.CROWN,
]

@export var _loot_spawn_markers: Array[LootMarker]
@export var _player_spawn_markers: Array[Marker3D]
@export var _fish_spawn_markers: Array[Marker3D]
@export var _money_spawn_markers: Array[Marker3D]
@export var _valuable_spawn_markers: Array[Marker3D]
## rooms with cameras or lasers
@export var _guarded_valuable_spawn_markers: Array[Marker3D]
@export var _npc_spawn_markers: Array[Marker3D]

@export var _route_1: Array[Marker3D]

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
		_spawn_valuables()
		_spawn_loot()
		_spawn_npc()

## Returns the position of a random Marker3D from the given list
## Returns Vector3.Zero if there are no markers to choose from
func _get_random_spawn_position(markers: Array[Marker3D]) -> Vector3:
	if markers.size() == 0:
		return Vector3.ZERO
	
	var index = randi() % markers.size()
	return markers[index].global_position

func _spawn_loot() -> void:
	for marker: LootMarker in _loot_spawn_markers:
		marker.spawn_loot()

func _spawn_entity(entity_id: Entity.ID, markers: Array[Marker3D]) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	var count: int = markers.size()
	
	print("Spawning %d of %s" % [count, entity_name])
	for i: int in range(count):
		print("%s #%d" % [entity_name, i + 1])
		GlobalEvents.request_entity_spawn(entity_id, markers[i])

func _spawn_valuables() -> void:
	var markers := _valuable_spawn_markers + _guarded_valuable_spawn_markers
	markers.shuffle()
	for index in range(mini(VALUABLE_SPAWN_COUNT, markers.size())):
		var ids := VALUABLE_IDS
		if markers[index] in _guarded_valuable_spawn_markers:
			ids = GUARDED_VALUABLE_IDS
		_spawn_entity(ids.pick_random(), [markers[index]])

func _spawn_npc() -> void:
	var i = 1
	for npc_spawn_marker in _npc_spawn_markers:
		print("Spawning npc #" + str(i))
		GlobalEvents.request_npc_spawn(npc_spawn_marker.global_position, _route_1)
		i += 1
