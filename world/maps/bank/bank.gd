extends Map

@export var quota : int = 1800
## Seconds before cameras automatically turn back on.
@export var security_off_time : float = 15.0
## seconds the gate stays off after a keycard scan
@export var gate_open_time : float = 5.0
@export var _keycard_spawn_markers : Array[Marker3D]

@export_group("Lockdown")
@export var debug_threat := true
## out of 100
@export var threat_per_alarm : float = 50.0
@export var threat_decay_per_second : float = 2.0
## seconds for the shutter to come down
@export var lockdown_delay : float = 15.0
## shutter opens once threat drops to this
@export var reopen_threat : float = 50.0
@export_group("")

@onready var _round_timer : Timer = %RoundTimer
@onready var _replicator : FusionSharedReplicator = %MapReplicator
@onready var _vault_key_spawns: Array[Marker3D] = [
	$NavigationRegion3D/Office/VaultKeySpawn,
	$NavigationRegion3D/Entrance/VaultKeySpawn,
	$NavigationRegion3D/Cubicles/VaultKeySpawn,
	$NavigationRegion3D/Security/VaultKeySpawn,
]
@onready var _vault_key_spawner: FusionSpawner = get_tree().get_first_node_in_group("vault_key_spawner")

var _vault_keys: Dictionary[int, VaultKey] = {}

const VAULT_UNLOCK_RANGE: float = 5.0

var _vault_doors: Dictionary[int, VaultDoor] = {}

var vault_open_doors: int = 0:
	set(value):
		vault_open_doors = value
		if is_node_ready():
			_apply_vault_door_states()

var vault_spent_keys: int = 0:
	set(value):
		vault_spent_keys = value
		if is_node_ready():
			_consume_spent_vault_keys.call_deferred()

@onready var _van: Van = %Van

var _round_ended := false
var player_names: Dictionary

var _security_timer : Timer
var _security_disabled_by := -1

# host only, everyone else gets these from _receive_threat
var _threat : float = 0.0
var _lockdown : Lockdown.State = Lockdown.State.CALM
var _lockdown_countdown : float = 0.0

var cur_cash : int = -1:
	set(value):
		if value == cur_cash:
			return
		cur_cash = value
		GlobalEvents.request_update_quota(cur_cash, quota)

var seconds_left : int:
	set(value):
		if value == seconds_left:
			return
		seconds_left = value
		GlobalEvents.request_update_countdown(value)

var imprisoned_players: Dictionary = {}

func _ready() -> void:
	super._ready()

	for child in %NavigationRegion3D.get_children(true):
		if child is CSGCombiner3D:
			child.queue_free()
	
	if Fusion.is_master_client():
		GlobalEvents.player_names_received.connect(_on_player_names_received)
	
	GlobalEvents.request_player_names()
	
	GlobalEvents.escape_requested.connect(_on_escape_requested)
	_register_vault_doors()
	_apply_vault_door_states(false)
	_vault_key_spawner.spawned.connect(_on_vault_key_spawned)

	GlobalEvents.add_cash_requested.connect(_on_add_cash_requested)
	GlobalEvents.player_imprisoned.connect(_on_player_imprisoned)
	
	cur_cash = 0

	GlobalEvents.security_toggle_requested.connect(_on_security_toggle_requested)
	_security_timer = Timer.new()
	_security_timer.one_shot = true
	_security_timer.timeout.connect(_on_security_timer_timeout)
	add_child(_security_timer)

	GlobalEvents.alarm_triggered.connect(_on_alarm_triggered)
	GlobalEvents.gate_open_requested.connect(_on_gate_open_requested)
	
	if Fusion.is_master_client():

		_spawn_vault_loot()
		_spawn_entity(Entity.ID.KEYCARD, _keycard_spawn_markers)

		for key_id in range(_vault_key_spawns.size()):
			var key := _vault_key_spawner.spawn() as VaultKey
			if key == null:
				continue
			
			key.global_position = _vault_key_spawns[key_id].global_position
			key.vault_key_id = key_id

		_round_timer.timeout.connect(_on_round_end)
		# Lock in the duration at round start, even if someone disconnects.
		var extra_players := maxi(0, Fusion.get_room().get_player_count() - 1)
		seconds_left = maxi(60, int(_round_timer.wait_time) - 60 * extra_players)
		_round_timer.start(seconds_left)
		if debug_threat:
			get_tree().create_timer(110.0).timeout.connect(_log_threat_snapshot)

func _spawn_vault_loot() -> void:
	var primary_loot: Array[Entity.ID] = [
		Entity.ID.MONEY_PILE, Entity.ID.MONEY_PILE,
		Entity.ID.GOLD_BAR, Entity.ID.GEM, Entity.ID.CROWN, Entity.ID.GRAPHICS_CARD,
	]
	primary_loot.shuffle()
	var bonus_loot: Array[Entity.ID] = [Entity.ID.GOLD_BAR, Entity.ID.CROWN]
	for marker: Marker3D in $NavigationRegion3D/Safe/VaultLoot.get_children():
		GlobalEvents.request_entity_spawn(primary_loot[marker.get_index()], marker)
		GlobalEvents.request_entity_spawn(bonus_loot.pick_random(), marker.get_node("Bonus"))

func _process(delta: float) -> void:
	if _round_ended:
		return
	if Fusion.is_master_client():
		seconds_left = ceili(_round_timer.time_left)

	if _replicator.has_authority():
		_update_lockdown(delta)

func _on_round_end(player_id: int = -1) -> void:
	if _round_ended or not _replicator.has_authority():
		return
	
	var escaped_players = _van.get_escaped_players(player_id)
	var results: Dictionary = _build_results(escaped_players)
	
	print("results: ", results)

	Fusion.rpc(_receive_round_results, results)

@rpc("authority", "call_local", "reliable")
func _receive_round_results(results: Dictionary) -> void:
	if _round_ended:
		return
	_round_ended = true
	_round_timer.stop()
	for key in _vault_keys.values():
		if is_instance_valid(key) and key._replicator.has_authority():
			key.consume(_vault_key_spawner)
	GlobalEvents.request_end_round(results)

func _on_add_cash_requested(amount: int) -> void:
	if _replicator.has_authority():
		_add_cash(amount)
	else:
		Fusion.rpc_to_player(
			_replicator.get_owner_id(), 
			_add_cash, amount # amount is arg for _add_cash func
		)

func _on_escape_requested(player: PlayerController) -> void:
	var player_id = player._replicator.get_owner_id()
	
	if _replicator.has_authority():
		_escape(player_id)
	else:
		Fusion.rpc_to_player(
			_replicator.get_owner_id(),
			_escape,
			player_id
		)

#region Security Panel

## send to host
func _on_security_toggle_requested() -> void:
	if _replicator.has_authority():
		_toggle_security(Fusion.get_local_player_id())
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), _request_security_toggle)

@rpc("any_peer", "call_remote", "reliable")
func _request_security_toggle() -> void:
	if not _replicator.has_authority():
		return

	_toggle_security(Fusion.get_rpc_sender())

## host only
func _toggle_security(player_id: int) -> void:
	if _security_timer.is_stopped():
		_security_disabled_by = player_id
		_security_timer.start(security_off_time)
		_log_threat("security disabled", _threat, player_id)
		Fusion.rpc(_receive_security_off, security_off_time)
	else:
		_security_timer.stop()
		_log_threat("security restored manually", _threat, player_id)
		Fusion.rpc(_receive_security_on)

func _on_security_timer_timeout() -> void:
	var previous := _threat
	Fusion.rpc(_receive_security_on)
	_log_threat("security timeout", previous, _security_disabled_by)

## runs on everyone
@rpc("authority", "call_local", "reliable")
func _receive_security_off(duration: float) -> void:
	GlobalEvents.disable_security(duration)

@rpc("authority", "call_local", "reliable")
func _receive_security_on() -> void:
	GlobalEvents.restore_security()

#endregion

#region Keycard Gate

## send to host
func _on_gate_open_requested() -> void:
	if _replicator.has_authority():
		_request_gate_open()
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), _request_gate_open)

@rpc("any_peer", "call_remote", "reliable")
func _request_gate_open() -> void:
	if not _replicator.has_authority():
		return

	Fusion.rpc(_receive_gate_open, gate_open_time)

## runs on everyone
@rpc("authority", "call_local", "reliable")
func _receive_gate_open(duration: float) -> void:
	GlobalEvents.open_gate(duration)

#endregion

#region Threat & Lockdown

## send to host, it owns the threat
func _on_alarm_triggered(pos: Vector3, source: Node3D) -> void:
	var sensor := str(get_path_to(source))
	if _replicator.has_authority():
		_handle_alarm(pos, sensor, Fusion.get_local_player_id())
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), _report_alarm, pos, sensor)

@rpc("any_peer", "call_remote", "reliable")
func _report_alarm(pos: Vector3, sensor: String) -> void:
	if _replicator.has_authority():
		_handle_alarm(pos, sensor, Fusion.get_rpc_sender())

func _handle_alarm(pos: Vector3, sensor: String, player_id: int) -> void:
	var previous := _threat
	_add_alarm_threat()
	_log_threat("alarm source=%s pos=%s" % [sensor, pos], previous, player_id)
	_send_nearest_guard(pos)

func _log_threat_snapshot() -> void:
	if not _round_ended:
		_log_threat("snapshot", _threat)

func _log_threat(event: String, previous: float, player_id: int = -1) -> void:
	if not debug_threat:
		return
	var actor := ""
	if player_id >= 0:
		actor = " player=%s (#%d)" % [player_names.get(player_id, "unknown"), player_id]
	var elapsed := _round_timer.wait_time - _round_timer.time_left
	print("[Threat] t=%.2fs remaining=%.2fs %s%s threat=%.2f->%.2f state=%s security_off_left=%.2fs" % [
		elapsed, _round_timer.time_left, event, actor, previous, _threat,
		Lockdown.State.find_key(_lockdown), _security_timer.time_left,
	])

## host only. busy guards (chasing, dragging, knocked out) don't come
func _send_nearest_guard(pos: Vector3) -> void:
	var nearest: NPC = null
	for npc: NPC in get_tree().get_nodes_in_group("npcs"):
		if npc.state != NPC.State.IDLE and npc.state != NPC.State.PATROL:
			continue
		if nearest == null or npc.global_position.distance_to(pos) < nearest.global_position.distance_to(pos):
			nearest = npc

	if nearest:
		nearest.investigate(pos)

func _add_alarm_threat() -> void:
	_threat = minf(_threat + threat_per_alarm, 100.0)
	
	if _threat >= 100.0:
		_start_lockdown()
		return
	
	if _lockdown == Lockdown.State.CALM:
		_lockdown = Lockdown.State.ALERT
	_broadcast_threat()

## host only. already locked just tops the threat back up
func _start_lockdown() -> void:
	_threat = 100.0
	if _lockdown == Lockdown.State.CALM or _lockdown == Lockdown.State.ALERT:
		_lockdown = Lockdown.State.COUNTDOWN
		_lockdown_countdown = lockdown_delay
	_broadcast_threat()

## host only
func _update_lockdown(delta: float) -> void:
	match _lockdown:
		Lockdown.State.ALERT, Lockdown.State.LOCKED:
			var shown_before: int = ceili(_threat)
			_threat = maxf(_threat - threat_decay_per_second * delta, 0.0)
			if _threat <= 0.0:
				_lockdown = Lockdown.State.CALM
				_broadcast_threat()
			elif _lockdown == Lockdown.State.LOCKED and _threat <= reopen_threat:
				_lockdown = Lockdown.State.ALERT
				_broadcast_threat()
			elif ceili(_threat) != shown_before:
				_broadcast_threat()
		
		Lockdown.State.COUNTDOWN:
			var shown_before: int = ceili(_lockdown_countdown)
			_lockdown_countdown -= delta
			if _lockdown_countdown <= 0.0:
				_lockdown_countdown = 0.0
				_lockdown = Lockdown.State.LOCKED
				_broadcast_threat()
			elif ceili(_lockdown_countdown) != shown_before:
				_broadcast_threat()

func _broadcast_threat() -> void:
	Fusion.rpc(_receive_threat, _threat, _lockdown, _lockdown_countdown)

## runs on everyone
@rpc("authority", "call_local", "reliable")
func _receive_threat(threat: float, lockdown: int, seconds_to_lockdown: float) -> void:
	GlobalEvents.update_threat(threat, lockdown as Lockdown.State, seconds_to_lockdown)

#endregion

func _build_results(escaped_players: Dictionary) -> Dictionary:
	var players := {}
	
	for player_id in player_names:
		players[player_id] = {
			"username": player_names[player_id],
			"escaped": escaped_players.has(player_id)
		}
	
	return {
		"cash": cur_cash,
		"quota": quota,
		"players": players,
		"total_players": players.size(),
		"success": cur_cash >= quota and not escaped_players.is_empty()
	}

func _on_player_names_received(players: Dictionary) -> void:
	player_names = players
	print("Players: ", player_names)

func _on_player_imprisoned(player_id: int) -> void:
	imprisoned_players[player_id] = true

	if imprisoned_players.size() == player_names.size():
		_on_round_end()

@rpc("any_peer", "call_remote", "reliable")
func _add_cash(amount: int) -> void:
	if not _replicator.has_authority():
		return

	cur_cash += amount
	
	if amount > 0:
		AudioManager.play_3d(
			AudioManager.SFX.CASH_DEPOSIT,
			_van._extraction_point.global_position
		)

@rpc("any_peer", "call_remote", "reliable")
func _escape(player_id: int) -> void:
	if not _replicator.has_authority():
		return
	
	if cur_cash < quota:
		print("Steal more money!! (you need at least $"+str(quota)+" to leave)")
		# Maybe replace this print with a HUD popup?
		return
	
	_on_round_end(player_id)

func _on_vault_key_spawned(node: Node3D) -> void:
	var key := node as VaultKey
	if key == null:
		return

	key.vault_key_id_changed.connect(_register_vault_key.bind(key))
	_register_vault_key(key)

func _register_vault_key(key: VaultKey) -> void:
	if key.vault_key_id < 0:
		return

	_vault_keys[key.vault_key_id] = key

	_consume_spent_vault_keys.call_deferred()

func _on_vault_unlock_requested(key: VaultKey, door_number: int) -> void:
	if not key._replicator.has_authority():
		return

	if _replicator.has_authority():
		_toggle_vault(door_number, key.vault_key_id)
	else:
		Fusion.rpc_to_player(
			_replicator.get_owner_id(),
			_toggle_vault,
			door_number,
			key.vault_key_id
		)

@rpc("any_peer", "call_remote", "reliable")
func _toggle_vault(door_number: int, key_id: int) -> void:
	if not _replicator.has_authority():
		return

	var door: VaultDoor = _vault_doors.get(door_number)
	var key: VaultKey = _vault_keys.get(key_id)
	if door == null or not is_instance_valid(key) or not key.is_held:
		return

	var door_bit: int = 1 << (door_number - 4)
	var key_bit: int = 1 << key_id
	if (vault_open_doors & door_bit) != 0 or (vault_spent_keys & key_bit) != 0:
		return

	if key.global_position.distance_to(door.global_position) > VAULT_UNLOCK_RANGE:
		return

	vault_open_doors |= door_bit
	vault_spent_keys |= key_bit

func _register_vault_doors() -> void:
	for door_number in range(4, 10):
		var path := "NavigationRegion3D/Safe/VaultDoor%dHinge" % door_number
		var door := get_node_or_null(path) as VaultDoor
		if door == null:
			continue

		_vault_doors[door_number] = door
		door.unlock_requested.connect(_on_vault_unlock_requested.bind(door_number))

func _apply_vault_door_states(animate: bool = true) -> void:
	for door_number in _vault_doors:
		var door := _vault_doors[door_number]
		var door_bit := 1 << (door_number - 4)
		if (vault_open_doors & door_bit) != 0:
			door.open(animate)
		else:
			door.close(animate)

func _consume_spent_vault_keys() -> void:
	for key_id in _vault_keys.keys():
		if (vault_spent_keys & (1 << key_id)) == 0:
			continue

		var key: VaultKey = _vault_keys[key_id]
		if not is_instance_valid(key) or not key._replicator.has_authority():
			continue

		_vault_keys.erase(key_id)
		key.consume(_vault_key_spawner)
