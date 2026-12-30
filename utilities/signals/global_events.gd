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
signal entity_despawn_all_requested()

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
	print("Requesting to despawn entity `%s`" % entity.name)
	entity_despawn_requested.emit(entity)

func request_entity_despawn_all() -> void:
	print("Requesting to despawn all entities")
	entity_despawn_all_requested.emit()

#endregion

#region Entity Spawn Events

signal loot_spawn_requested(id: Loot.ID, marker: LootMarker, value: int)
signal weapon_spawn_requested(id: Weapon.ID, marker: WeaponMarker3D)

func request_loot_spawn(id: Loot.ID, marker: LootMarker, value: int) -> void:
	var loot_name: String = Loot.ID.find_key(id).capitalize()
	print("Requesting to spawn loot item `%s` with value $%d at %s" %\
			[loot_name, value, marker.global_position])
	loot_spawn_requested.emit(id, marker, value)

func request_weapon_spawn(id: Weapon.ID, marker: WeaponMarker3D) -> void:
	var weapon_name: String = Weapon.ID.find_key(id).capitalize()
	print("Requesting to spawn weapon item `%s` at %s" % [weapon_name, marker.global_position])
	weapon_spawn_requested.emit(id, marker)

#endregion

#region Security

signal alarm_triggered(pos: Vector3)

## Emits a signal that the security alarm was triggered.
func trigger_alarm(pos: Vector3) -> void:
	alarm_triggered.emit(pos)

signal security_toggle_requested()
signal security_disabled(duration: float)
signal security_restored()

## E pressed on the security panel
func request_security_toggle() -> void:
	print("Requesting to toggle security")
	security_toggle_requested.emit()

## cameras off for some seconds
func disable_security(duration: float) -> void:
	print("Security disabled for %s seconds" % duration)
	security_disabled.emit(duration)

## cameras back on
func restore_security() -> void:
	print("Security restored")
	security_restored.emit()

signal threat_updated(threat: float, lockdown: Lockdown.State, seconds_to_lockdown: float)

## threat (0 to 100) and lockdown state
## sent like once a second
func update_threat(threat: float, lockdown: Lockdown.State, seconds_to_lockdown: float) -> void:
	threat_updated.emit(threat, lockdown, seconds_to_lockdown)

signal gate_open_requested()
signal gate_opened(duration: float)

## keycard scanned
func request_gate_open() -> void:
	print("Requesting to open the gate")
	gate_open_requested.emit()

## gate off for some seconds
func open_gate(duration: float) -> void:
	print("Gate open for %s seconds" % duration)
	gate_opened.emit(duration)

#endregion

#region Menu Events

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
signal player_names_requested()
signal player_names_received(players: Dictionary)
signal entity_pickup_requested(entity: HoldableEntity)
signal entity_release_requested(entity: HoldableEntity)
signal slap_animation_requested()

func request_player_spawn(pos: Vector3) -> void:
	print("Requesting to spawn player")
	player_spawn_requested.emit(pos)

func request_player_names() -> void:
	player_names_requested.emit()

func provide_player_names(players: Dictionary) -> void:
	player_names_received.emit(players)

func request_entity_pickup(entity: HoldableEntity) -> void:
	entity_pickup_requested.emit(entity)

func request_entity_release(entity: HoldableEntity) -> void:
	entity_release_requested.emit(entity)

func request_slap_animation() -> void:
	slap_animation_requested.emit()

#endregion

#region NPC Events

signal npc_spawn_requested(pos: Vector3, route: Array[Marker3D])

func request_npc_spawn(pos: Vector3, route: Array[Marker3D]) -> void:
	print("Requesting to spawn npc")
	npc_spawn_requested.emit(pos, route)

#endregion

#region HUD Events

signal add_hud_requested(hud_id: HUD.ID)
signal remove_hud_requested(hud_id: HUD.ID)
signal remove_all_hud_requested()
signal update_countdown_requested(seconds_left: int)
signal add_cash_requested(amount: int)
signal update_quota_requested(cur_cash: int, quota: int)
signal update_snowball_count_requested(count: int, capacity: int)
signal show_interaction_prompt_requested(prompt: String)
signal hide_interaction_prompt_requested()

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

func request_show_interaction_prompt(prompt: String) -> void:
	show_interaction_prompt_requested.emit(prompt)

func request_hide_interaction_prompt() -> void:
	hide_interaction_prompt_requested.emit()

#endregion

#region Round Events

signal round_started()

func complete_round_start() -> void:
	round_started.emit()

signal end_round_requested(results: Dictionary)

func request_end_round(results: Dictionary) -> void:
	print("Requesting to end round")
	end_round_requested.emit(results)

signal escape_requested(player: PlayerController)

func request_escape(player: PlayerController) -> void:
	escape_requested.emit(player)

signal player_imprisoned(player_id: int)

func notify_player_imprisoned(player_id: int) -> void:
	player_imprisoned.emit(player_id)

#endregion
