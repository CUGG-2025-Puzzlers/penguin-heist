## Main scene loader for all Maps
##
## Loads maps across all clients in a room through Fusion. At most one map is 
## loaded at any given time.
class_name MapLoader
extends Node3D

var _loaded_maps: Dictionary[int, Node] = {}
var _current_index: int = -1

func _ready() -> void:
	GlobalEvents.map_change_requested.connect(_on_map_change_requested)
	Fusion.scene_load_requested.connect(_on_fusion_load_requested)
	Fusion.scene_unloaded.connect(_on_fusion_scene_unloaded)

func _on_map_change_requested(id: Map.ID) -> void:
	# Only the master client can respond to map change requests
	if not Fusion.is_master_client():
		return
	
	var map_name: String = Map.ID.find_key(id).capitalize()
	print("[%s] Map change request to `%s` accepted" % [GameSettings.display_name, map_name])
	
	# Unload the previous map if there was one
	if _current_index != -1:
		Fusion.unload_scene(_current_index)
		await Fusion.scene_unloaded
		_current_index = -1
	
	# Request to have no map
	if id == Map.ID.NONE:
		return
	
	# Load the next map
	var map_uid: String = UIDs.Maps[id]
	var map_scene: PackedScene = ResourceLoader.load(map_uid) as PackedScene
	if map_scene == null:
		var error: String = "Could not load map `%s` as PackedScene" % map_name
		push_error(error)
		print(error)
		return
	
	Fusion.load_scene(map_scene)

func _on_fusion_load_requested(index: int, scene: PackedScene) -> void:
	print("[%s] Fusion load scene `%d` request accepted" % [GameSettings.display_name, index])
	
	# Duplicate load guard
	if _loaded_maps.has(index):
		if not is_instance_valid(_loaded_maps[index]):
			_loaded_maps.erase(index)
			return
		
		Fusion.notify_scene_ready(_loaded_maps[index], index)
		return
	
	# Add the new map to the scene tree
	print("[%s] Instantiating Map" % GameSettings.display_name)
	var map_instance: Node = scene.instantiate()
	_current_index = index
	print("[%s] Adding map to MapRoot" % GameSettings.display_name)
	add_child(map_instance)
	_loaded_maps[index] = map_instance
	Fusion.notify_scene_ready(map_instance, index)

func _on_fusion_scene_unloaded(index: int, _path: String) -> void:
	print("[%s] Fusion unload scene `%d` request accepted" % [GameSettings.display_name, index])
	var map_root: Node = _loaded_maps.get(index)
	if map_root == null:
		return
	
	print("[%s] Freeing old scene" % GameSettings.display_name)
	_loaded_maps.erase(index)
	map_root.queue_free()
