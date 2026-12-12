extends Node

# World Roots
@onready var _map_root    : Node3D = %MapRoot
@onready var _entity_root : Node3D = %EntityRoot
@onready var _players_root: Node3D = %PlayersRoot

# UI Roots
@onready var _hud_root       : Control = %HUDRoot
@onready var _transition_root: Control = %TransitionRoot
@onready var _menu_root      : Control = %MenuRoot
@onready var _debug_root     : Control = %DebugRoot

# Network Spawners
@onready var _player_spawner  : FusionSpawner = %PlayerSpawner
@onready var _entity_spawner  : FusionSpawner = %EntitySpawner
@onready var _map_spawner     : FusionSpawner = %MapSpawner
@onready var _npc_spawner     : FusionSpawner = %NPCSpawner

var _player      : PlayerController
var _current_map : Map
var _current_menu: Menu
var _active_huds : Dictionary[HUD.ID, HUD]

#region Node Overrides

func _ready() -> void:
	GlobalEvents.map_change_requested.connect(_on_map_change_requested)
	
	GlobalEvents.menu_open_requested.connect(_on_menu_open_requested)
	GlobalEvents.menu_close_requested.connect(_on_menu_close_requested)
	GlobalEvents.menu_change_requested.connect(_on_menu_change_requested)
	
	GlobalEvents.add_hud_requested.connect(_on_add_hud_requested)
	GlobalEvents.remove_hud_requested.connect(_on_remove_hud_requested)
	GlobalEvents.remove_all_hud_requested.connect(_on_remove_all_hud_requested)
	
	GlobalEvents.player_spawn_requested.connect(_on_player_spawn_requested)
	GlobalEvents.snowball_throw_requested.connect(_on_snowball_throw_requested)
	GlobalEvents.player_names_requested.connect(_on_player_names_requested)
	
	GlobalEvents.entity_spawn_requested.connect(_on_entity_spawn_requested)
	GlobalEvents.bound_entity_spawn_requested.connect(_on_bound_entity_spawn_requested)
	GlobalEvents.entity_despawn_requested.connect(_on_entity_despawn_requested)
	GlobalEvents.npc_spawn_requested.connect(_on_npc_spawn_requested)

	GlobalEvents.end_round_requested.connect(_on_end_round_requested)

	# TODO: Load main menu when not debugging
	_load_menu(Menu.ID.CONNECTION)

#endregion

#region Event Handlers

## Event Handler for when a map change is requested.[br]
## Attempts to load the map given by [param map_id]
func _on_map_change_requested(map_id: Map.ID) -> void:
	if Fusion.is_connected_to_photon() and not Fusion.is_master_client():
		return
	
	var map_name: String = Map.ID.find_key(map_id).capitalize()
	print("Map change request accepted. Attempting to load map `%s`" % map_name)
	_load_map(map_id)

## Event Handler for when a menu is requested to be opened.[br]
## Attempts to open the menu given by [param menu_id]
func _on_menu_open_requested(menu_id: Menu.ID) -> void:
	var menu_name: String = Menu.ID.find_key(menu_id).capitalize()
	print("Menu open request accepted. Attempting to open menu `%s`" % menu_name)
	_load_menu(menu_id)

## Event Handler for when a menu is requested to be closed.[br]
## Attempts to close the current menu
func _on_menu_close_requested() -> void:
	print("Menu close request accepted. Attempting to close current menu")
	_close_menu()

## Event Handler for when a menu is requested to be changed.[br]
## Attempts to open the menu given by [param menu_id]
func _on_menu_change_requested(menu_id: Menu.ID) -> void:
	var menu_name: String = Menu.ID.find_key(menu_id).capitalize()
	print("Menu change request accepted. Attempting to change menu `%s`" % menu_name)
	_change_menu(menu_id)

## Event Handler for when a HUD is requested to be added.[br]
## Attempts to add the HUD given by [param hud_id]
func _on_add_hud_requested(hud_id: HUD.ID) -> void:
	var hud_name: String = HUD.ID.find_key(hud_id).capitalize()
	print("Add HUD request accepted. Attempting to add HUD `%s`" % hud_name)
	_add_hud(hud_id)

## Event Handler for when a HUD is requested to be removed.[br]
## Attempts to remove the HUD given by [param hud_id]
func _on_remove_hud_requested(hud_id: HUD.ID) -> void:
	var hud_name: String = HUD.ID.find_key(hud_id).capitalize()
	print("Remove HUD request accepted. Attempting to remove HUD `%s`" % hud_name)
	_remove_hud(hud_id)

## Event Handler for when all HUDs are requested to be removed.[br]
## Attempts to remove all HUDs
func _on_remove_all_hud_requested() -> void:
	print("Remove all HUD request accepted. Attempting to remove all HUDs")
	_remove_all_hud()

## Event Handler for when the local player is requested to be spawned.[br]
## Attempts to spawn the player at the position given [param pos]
func _on_player_spawn_requested(pos: Vector3) -> void:
	print("Player spawn request accepted. Spawning player")
	_spawn_player(pos)

func _on_entity_spawn_requested(entity_id: Entity.ID, spawn_marker: Marker3D) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	print("Entity spawn request accepted. Spawning %s at %s" % 
			[entity_name, spawn_marker.global_position])
	_spawn_entity(entity_id, spawn_marker)

func _on_bound_entity_spawn_requested(
		entity_id: Entity.ID, spawn_marker: Marker3D, target: Node3D
) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	print("Bound entity spawn request accepted. Spawning %s at %s, bound to %s" % 
			[entity_name, spawn_marker.global_position, target.name])
	_spawn_bound_entity(entity_id, spawn_marker, target)

func _on_entity_despawn_requested(entity: Entity) -> void:
	print("Entity despawn request accepted. Despawning entity `%s`" % entity.name)
	_despawn_entity(entity)

func _on_npc_spawn_requested(pos: Vector3, route: Array[Marker3D]) -> void:
	print("NPC spawn request accepted. Spawning NPC")
	_spawn_npc(pos, route)

#endregion

#region Map Functions

## Loads a new map in the world
func _load_map(map_id: Map.ID) -> void:
	_deferred_load_map.call_deferred(map_id)

## Does the actual map loading during idle time
func _deferred_load_map(map_id: Map.ID) -> void:
	# Remove the current map
	if _current_map != null:
		_map_spawner.despawn(_current_map)
		_current_map = null
		await get_tree().process_frame
	
	if map_id == Map.ID.NONE:
		return
	
	# Load the next map
	var map_name: String = Map.ID.find_key(map_id).capitalize()
	var map_uid: String = UIDs.Maps[map_id]
	var new_map: PackedScene = ResourceLoader.load(map_uid) as PackedScene
	if new_map == null:
		var error: String = "Could not load map `%s` as PackedScene" % map_name
		push_error(error)
		print(error)
		return
	
	# Instantiate the new scene
	_current_map = _map_spawner.spawn(new_map) as Map
	if _current_map == null:
		var error: String =\
			"Loaded map `%s` is not of type Map or does not exist" % map_name
		push_error(error)
		print(error)
		return
	
	await get_tree().process_frame
	
	# TODO: Start map music
	
	GlobalEvents.complete_map_change()

func _load_entity(entity_id: Entity.ID) -> Entity:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	var entity_uid: String = UIDs.Entities[entity_id]

	var entity_scene := _resolve_entity_scene(entity_uid)
	if entity_scene == null:
		var error: String = "Could not load entity `%s` as PackedScene" % entity_name
		push_error(error)
		print(error)
		return null
	
	# Instantiate the new entity
	var entity: Entity = _entity_spawner.spawn(entity_scene) as Entity
	if entity == null:
		var error: String =\
			"Loaded entity `%s` is not of type Entity or does not exist" % entity_name
		push_error(error)
		print(error)
		return null
	
	return entity

func _resolve_entity_scene(entity_uid: String) -> PackedScene:
	var uid := ResourceUID.text_to_id(entity_uid)
	if uid == ResourceUID.INVALID_ID:
		return null
	if ResourceUID.has_id(uid):
		return ResourceLoader.load(entity_uid) as PackedScene

	# The spawner already has the scenes even when the editor UID cache is stale.
	var uid_attribute := 'uid="%s"' % entity_uid
	for scene in _entity_spawner.spawnable_scenes:
		if scene == null or scene.resource_path.get_extension() != "tscn":
			continue
		var scene_file := FileAccess.open(scene.resource_path, FileAccess.READ)
		if scene_file != null and scene_file.get_line().contains(uid_attribute):
			return scene
	return null

func _spawn_entity(entity_id: Entity.ID, spawn_marker: Marker3D) -> void:
	var entity = _load_entity(entity_id)
	if entity == null:
		return
	
	# Perform any immediate spawn actions
	entity.global_position = spawn_marker.global_position
	entity.on_spawn(spawn_marker)

func _spawn_bound_entity(
		entity_id: Entity.ID, spawn_marker: Marker3D, target: Node3D
) -> void:
	var entity = _load_entity(entity_id)
	if entity == null:
		return
	
	# Perform any immediate spawn actions
	entity.global_position = spawn_marker.global_position
	entity.on_spawn(spawn_marker, target)

func _despawn_entity(entity: Entity) -> void:
	_entity_spawner.despawn(entity)

#endregion

#region Menu Functions

## Loads a menu on top of the current scene (if there is one).[br]
## Restricted to only one menu loaded at any one time (i.e. no stacked menus)
func _load_menu(menu_id: Menu.ID) -> void:
	var menu_name = Menu.ID.find_key(menu_id).capitalize()
	
	if _current_menu != null:
		var error: String =\
			"Could not load menu `%s`: Another menu is already open" % menu_name
		push_error(error)
		print(error)
		return
	
	var menu_uid: String = UIDs.Menus[menu_id]
	var menu_scene: PackedScene = ResourceLoader.load(menu_uid) as PackedScene
	if menu_scene == null:
		var error: String = "Could not load menu `%s` as a packed scene" % menu_name
		push_error(error)
		print(error)
		return
	
	_current_menu = menu_scene.instantiate() as Menu
	if _current_menu == null:
		var error: String =\
			"Loaded menu `%s` does not extend Menu or does not exist" % menu_name
		push_error(error)
		print(error)
		return
	
	_menu_root.add_child(_current_menu)
	
	# TODO: Pause or lower level music
	
	GlobalEvents.complete_menu_open()

## Closes the current menu and returns to control to the current scene
func _close_menu() -> void:
	if _current_menu == null:
		var error: String = "Could not close menu: No menu is currently open"
		push_error(error)
		print(error)
		return
	
	_current_menu.queue_free()
	await _current_menu.tree_exited
	_current_menu = null
	# TODO: Resume or raise level music
	
	GlobalEvents.complete_menu_close()

#endregion

#region HUD Functions

## Loads the HUD given by [param hud_id] on top of the current scene.[br]
## Internally keeps track of open HUDs so that they can be closed later
func _add_hud(hud_id: HUD.ID) -> void:
	var hud_name: String = Menu.ID.find_key(hud_id).capitalize()
	if _active_huds.has(hud_id):
		print("HUD `%s` is already open" % hud_name)
		return
	
	var hud_uid: String = UIDs.HUDs[hud_id]
	var hud_scene: PackedScene = ResourceLoader.load(hud_uid) as PackedScene
	if hud_scene == null:
		var error: String = "Could not load HUD `%s` as a packed scene" % hud_name
		push_error(error)
		print(error)
		return
	
	var hud_instance = hud_scene.instantiate() as HUD
	if hud_instance == null:
		var error: String =\
			"Loaded HUD `%s` does not extend HUD or does not exist" % hud_name
		push_error(error)
		print(error)
		return
	
	_active_huds[hud_id] = hud_instance
	_hud_root.add_child(hud_instance)

## Removes the HUD given by [param hud_id] from the scene
func _remove_hud(hud_id: HUD.ID) -> void:
	if not _active_huds.has(hud_id):
		return
	
	var hud_instance = _active_huds[hud_id]
	hud_instance.queue_free()
	_active_huds.erase(hud_id)

## Removes all HUDs from the scene
func _remove_all_hud() -> void:
	for id: HUD.ID in _active_huds.keys():
		_remove_hud(id)

#endregion

#region Player Functions

## Spawns the player using the FusionSpawner to allow for networking
## Sets the player's position to the position given by [param pos]
func _spawn_player(pos: Vector3) -> void:
	if _player != null:
		_player.global_position = pos
		return
		
	_player = _player_spawner.spawn() as PlayerController
	if _player == null:
		print("Error spawning player")
		return
	
	SceneContext.local_player = _player
	_player.global_position = pos

func _on_player_names_requested() -> void:
	GlobalEvents.provide_player_names(get_player_names())

## Spawns a snowball using the FusionSpawner to allow for networking
## Sets the position to the [param spawn_marker]'s position and launches
## it in the forward direction of the marker
func _throw_snowball(spawn_marker: Marker3D, thrower: Node3D) -> void:
	var snowball: Snowball = _snowball_spawner.spawn() as Snowball
		
	# TODO: Print some error if spawner did not spawn a snowball scene
	if not snowball:
		return
	snowball.set_spawner(_snowball_spawner)
	snowball.add_collision_exception_with(thrower)
	snowball.global_position = spawn_marker.global_position
	var launch_direction: Vector3 = -spawn_marker.global_basis.z
	snowball.launch(launch_direction)

func _on_player_names_requested() -> void:
	GlobalEvents.provide_player_names(get_player_names())

#endregion

#region Map Functions

func _on_money_spawn_requested(pos: Vector3) -> void:
	var money_pile = _money_spawner.spawn() as Node3D
	money_pile.set_spawner(_money_spawner)
	
	if money_pile == null:
		print("Error spawning money pile")
		return
	
	money_pile.global_position = pos

func _on_fish_spawn_requested(pos: Vector3) -> void:
	var fish = _map_item_spawner.spawn(_map_item_spawner.get_spawnable_scene(Item.ID.FISH)) as Fish
	
	if fish == null:
		print("Error spawning fish")
		return
	
	fish.global_position = pos
	
func _on_cash_spawn_requested(hand: Marker3D, player: CharacterBody3D) -> void:
	var cash = _map_item_spawner.spawn(_map_item_spawner.get_spawnable_scene(Item.ID.CASH)) as Cash
	
	if cash == null:
		print("Error spawning cash")
		return
	
	cash.interact(hand, player)
	
	cash.global_position = hand.position

#endregion

#region NPC Functions

func _spawn_npc(pos: Vector3, route: Array[Marker3D]) -> void:
	var npc = _npc_spawner.spawn() as NPC
	if npc == null:
		print("Error spawning NPC")
		return
	
	npc.global_position = pos
	npc.start_patrol(route)

#endregion

#region Round Functions

func _on_end_round_requested(results: Dictionary) -> void:
	#TODO: pause movement of all players/npcs, while showing a round end popup and sfx (like mario party i think?) 
	await _change_menu(Menu.ID.RESULT)
	
	if _current_menu is ResultMenu:
		_current_menu.display_results(results)

#endregion

#Helper function like one in connection_manager.gd, but with validation
func _change_menu(menu_id: Menu.ID) -> void:
	if _current_menu != null:
		await _close_menu()
	
	_load_menu(menu_id)

func get_player_names() -> Dictionary:
	var players := {}
	
	for player in _players_root.get_children():
		if player is PlayerController:
			players[player._replicator.get_owner_id()] = player.display_name
	
	return players
