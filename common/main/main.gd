extends Node

# World Roots
@onready var _players_root: Node3D = %PlayersRoot

# UI Roots
@onready var _hud_root       : Control = %HUDRoot
@onready var _transition_root: Control = %TransitionRoot
@onready var _menu_root      : Control = %MenuRoot
@onready var _debug_root     : Control = %DebugRoot

# Network Spawners
@onready var _player_spawner: FusionSpawner = %PlayerSpawner
@onready var _npc_spawner   : FusionSpawner = %NPCSpawner

var _player      : PlayerController
var _current_map : Map
var _current_menu: Menu
var _active_huds : Dictionary[HUD.ID, HUD]

#region Node Overrides

func _ready() -> void:	
	GlobalEvents.menu_open_requested.connect(_on_menu_open_requested)
	GlobalEvents.menu_close_requested.connect(_on_menu_close_requested)
	GlobalEvents.menu_change_requested.connect(_on_menu_change_requested)
	
	GlobalEvents.add_hud_requested.connect(_on_add_hud_requested)
	GlobalEvents.remove_hud_requested.connect(_on_remove_hud_requested)
	GlobalEvents.remove_all_hud_requested.connect(_on_remove_all_hud_requested)
	
	GlobalEvents.player_spawn_requested.connect(_on_player_spawn_requested)
	GlobalEvents.player_names_requested.connect(_on_player_names_requested)
	GlobalEvents.npc_spawn_requested.connect(_on_npc_spawn_requested)

	GlobalEvents.end_round_requested.connect(_on_end_round_requested)

	# TODO: Load main menu when not debugging
	_load_menu(Menu.ID.CONNECTION)

#endregion

#region Event Handlers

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
	# The replicated lobby map has arrived on this peer.
	if _current_menu is ResultMenu:
		_change_menu(Menu.ID.GAME_LOBBY)

func _on_npc_spawn_requested(pos: Vector3, route: Array[Marker3D]) -> void:
	print("NPC spawn request accepted. Spawning NPC")
	_spawn_npc(pos, route)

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
	_add_hud(HUD.ID.PLAYER)
	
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
	if is_instance_valid(_player):
		_player.held_item = null
		_player.equipped_headwear = null
		_player.hide_current_prompt()
		# TODO: Despawn entities
	await _change_menu(Menu.ID.RESULT)
	_remove_all_hud()
	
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
