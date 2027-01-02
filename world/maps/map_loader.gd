## Main scene loader for all Maps
##
## Loads maps across all clients in a room through Fusion. At most one map is 
## loaded at any given time.
class_name MapLoader
extends Node3D

## How many network ticks to wait inbetween unloading the previous map and 
## loading the next one. If this is too low, Fusion will process both at the 
## same time, messing with its internal tracking and causing duplicate loads
## and unloads. 4 seems to be the minimum, so 5 is a good saftey.
const LOADING_TICK_GAP: int = 5

var _loaded_maps: Dictionary[int, Node] = {}
var _current_index: int = -1
var _ticks_to_wait: int = 0

func _ready() -> void:
	GlobalEvents.map_change_requested.connect(_on_map_change_requested)
	Fusion.scene_load_requested.connect(_on_fusion_load_requested)
	Fusion.scene_unloaded.connect(_on_fusion_scene_unloaded)

func _physics_process(_delta: float) -> void:
	# Network ticks are synced to physics process
	if _ticks_to_wait > 0:
		_ticks_to_wait -= 1

## Signal handler for when a map change is requested. Does nothing if this client
## is not the master client. Otherwise, unloads the current map and loads the 
## requested one.
func _on_map_change_requested(id: Map.ID) -> void:
	if id == Map.ID.NONE:
		_current_index = -1
		return
	
	# Only the master client can respond to map change requests
	if not Fusion.is_master_client():
		return
	
	await _unload_current_map()
	_load_new_map(id)

## Signal handler for when Fusion notifies that a new map was requested to be
## loaded. Instantiates and loads the map locally.
func _on_fusion_load_requested(index: int, scene: PackedScene) -> void:
	# Duplicate load guard
	if _loaded_maps.has(index):
		if not is_instance_valid(_loaded_maps[index]):
			_loaded_maps.erase(index)
			return
		
		Fusion.notify_scene_ready(_loaded_maps[index], index)
		return
	
	# Add the new map to the scene tree
	var map_instance: Node = scene.instantiate()
	_current_index = index
	add_child(map_instance)
	_loaded_maps[index] = map_instance
	Fusion.notify_scene_ready(map_instance, index)

## Signal handler for when Fusion notifies that the current map should be 
## unloaded. Frees the map locally.
func _on_fusion_scene_unloaded(index: int, _path: String) -> void:
	var map_root: Node = _loaded_maps.get(index)
	if map_root == null:
		return
	
	_loaded_maps.erase(index)
	map_root.queue_free()

## Notifies all peers that the current map was requested to be unloaded.
## Does nothing if there is no currently loaded map.
func _unload_current_map() -> void:
	# There is no current map
	if _current_index == -1:
		return
	
	# Tell Fusion to notify peers of map unload
	Fusion.unload_scene(_current_index)
	
	# Critical: Wait a few network ticks to ensure unloading has finished properly
	_ticks_to_wait = LOADING_TICK_GAP
	while _ticks_to_wait > 0:
		await get_tree().process_frame

## Notifies all peers that a new map was requested to be loaded. Fails and
## prints an error instead if the packed scene could not be loaded.
func _load_new_map(id: Map.ID) -> void:
	var map_uid: String = UIDs.Maps[id]
	var map_name: String = Map.ID.find_key(id).capitalize()
	var map_scene: PackedScene = ResourceLoader.load(map_uid) as PackedScene
	if map_scene == null:
		var error: String = "Could not load map `%s` as PackedScene" % map_name
		push_error(error)
		print(error)
		return
	
	Fusion.load_scene(map_scene)
