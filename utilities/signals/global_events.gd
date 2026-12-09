# Autoload
extends Node

#region Custom Connection Events

signal became_master_client()

func become_master_client() -> void:
	print("[%s] I am the Master Client now!" % GameSettings.display_name)
	became_master_client.emit()

#endregion

#region Map Events

signal map_change_requested(map_id: Map.ID)
signal map_changed()

## Emits a signal that a map change was requested.
func request_map_change(map_id: Map.ID) -> void:
	var map_name: String = Map.ID.find_key(map_id).capitalize()
	print("Requesting map change to `%s`" % map_name)
	map_change_requested.emit(map_id)

## Emits a signal that a map change request was completed.
func complete_map_change() -> void:
	print("Map change completed")
	map_changed.emit()

signal entity_spawn_requested(entity_id: Entity.ID, marker: Marker3D)
signal bound_entity_spawn_requested(entity_id: Entity.ID, marker: Marker3D, target_node: Node3D)
signal entity_despawn_requested(entity: Entity)

func request_entity_spawn(entity_id: Entity.ID, marker: Marker3D) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	print("Requesting to spawn entity `%s` at %s" % [entity_name, marker.global_position])
	entity_spawn_requested.emit(entity_id, marker)

func request_bound_entity_spawn(
		entity_id: Entity.ID,
		marker: Marker3D,
		target_node: Node3D
) -> void:
	var entity_name: String = Entity.ID.find_key(entity_id).capitalize()
	print("Requesting to spawn entity `%s` at %s, bound to `%s`" % (
			[entity_name, marker.global_position, target_node.name])
	)
	bound_entity_spawn_requested.emit(entity_id, marker, target_node)

func request_entity_despawn(entity: Entity) -> void:
	print("Requesting to despawn entity `%s` at %s" % entity.name)
	entity_despawn_requested.emit(entity)

# TODO: Remove after adding bound entity spawn
signal cash_spawn_requested(pos: Vector3)

func request_cash_spawn(hand: Marker3D, player: CharacterBody3D) -> void:
	print("Requesting to spawn cash")
	cash_spawn_requested.emit(hand, player)

#endregion

#region Menu Open/Close

signal menu_open_requested(menu_id: Menu.ID)
signal menu_opened()

## Emits a signal that a menu was requested to be opened.
func request_menu_open(menu_id: Menu.ID) -> void:
	var menu_name: String = Menu.ID.find_key(menu_id).capitalize()
	print("Requesting to open menu `%s`" % menu_name)
	menu_open_requested.emit(menu_id)

## Emits a signal that a menu open request was completed.
func complete_menu_open() -> void:
	print("Menu opened successfully")
	menu_opened.emit()
	
signal menu_close_requested()
signal menu_closed()

## Emits a signal that a menu was requested to be closed.
func request_menu_close() -> void:
	print("Requesting to close current menu")
	menu_close_requested.emit()

## Emits a signal that a menu close request was completed.
func complete_menu_close() -> void:
	print("Menu closed successfully")
	menu_closed.emit()

signal menu_change_requested(menu_id: Menu.ID)

## Emits a signal that a menu was requested to be changed.
func request_menu_change(menu_id: Menu.ID) -> void:
	var menu_name: String = Menu.ID.find_key(menu_id).capitalize()
	print("Requesting to change menu `%s`" % menu_name)
	menu_change_requested.emit(menu_id)

#endregion

#region Player Events

signal player_spawn_requested(pos: Vector3)

func request_player_spawn(pos: Vector3) -> void:
	print("Requesting to spawn player")
	player_spawn_requested.emit(pos)

signal snowball_throw_requested(spawn_marker: Marker3D, thrower: Node3D)

func request_snowball_throw(spawn_marker: Marker3D, thrower: Node3D) -> void:
	print("Requesting to throw a snowball")
	snowball_throw_requested.emit(spawn_marker, thrower)

signal player_names_requested()
signal player_names_received(players: Dictionary)

func request_player_names() -> void:
	player_names_requested.emit()

func provide_player_names(players: Dictionary) -> void:
	player_names_received.emit(players)

#endregion

#region HUD Show/Hide

signal add_hud_requested(hud_id: HUD.ID)
signal remove_hud_requested(hud_id: HUD.ID)
signal remove_all_hud_requested()
signal update_countdown_requested(seconds_left: int)
signal add_cash_requested(amount: int)
signal update_quota_requested(cur_cash: int, quota: int)
signal update_snowball_count_requested(count: int, capacity: int)

func request_add_hud(hud_id: HUD.ID) -> void:
	var hud_name: String = HUD.ID.find_key(hud_id).capitalize()
	print("Requesting to add HUD `%s`" % hud_name)
	add_hud_requested.emit(hud_id)

func request_remove_hud(hud_id: HUD.ID) -> void:
	var hud_name: String = HUD.ID.find_key(hud_id).capitalize()
	print("Requesting to remove HUD `%s`" % hud_name)
	remove_hud_requested.emit(hud_id)

func request_remove_all_hud() -> void:
	print("Requesting to remove all HUD")
	remove_all_hud_requested.emit()

func request_update_countdown(seconds_left: int) -> void:
	# print("Requesting to update countdown")
	update_countdown_requested.emit(seconds_left)

func request_add_cash(amount: int) -> void:
	add_cash_requested.emit(amount)

func request_update_quota(cur_cash: int, quota: int) -> void:
	update_quota_requested.emit(cur_cash, quota)

func request_update_snowball_count(count: int, capacity: int) -> void:
	update_snowball_count_requested.emit(count, capacity)

#endregion

#region Map Events

signal money_spawn_requested(pos: Vector3)

func request_money_spawn(pos: Vector3):
	print("Requesting to spawn money pile")
	money_spawn_requested.emit(pos)

signal fish_spawn_requested(pos: Vector3)

func request_fish_spawn(pos: Vector3) -> void:
	print("Requesting to spawn fish")
	fish_spawn_requested.emit(pos)

signal cash_spawn_requested(hand: Marker3D, player: CharacterBody3D)

func request_cash_spawn(hand: Marker3D, player: CharacterBody3D) -> void:
	print("Requesting to spawn cash")
	cash_spawn_requested.emit(hand, player)

#endregion

#region Round Events

signal end_round_requested(results: Dictionary)

func request_end_round(results: Dictionary) -> void:
	print("Requesting to end round")
	end_round_requested.emit(results)

signal escape_requested(player: PlayerController)

func request_escape(player: PlayerController) -> void:
	escape_requested.emit(player)

#endregion
