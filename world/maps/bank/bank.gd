extends Map

@export var quota : int = 800
@export var _ram_spawn_markers: Array[Marker3D]
@export var _graphics_card_spawn_markers: Array[Marker3D]
@export var _pearl_necklace_spawn_markers: Array[Marker3D]
@export var _gold_bar_spawn_markers: Array[Marker3D]
@export var _gem_spawn_markers: Array[Marker3D]
@export var _crown_spawn_markers: Array[Marker3D]

@onready var _round_timer : Timer = %RoundTimer
@onready var _replicator : FusionSharedReplicator = %MapReplicator

@onready var _van: Van = %Van

var round_time : int
var player_names: Dictionary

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
	
	if Fusion.is_master_client():
		_spawn_valuables()
		GlobalEvents.player_names_received.connect(_on_player_names_received)
	
	GlobalEvents.request_player_names()
	
	GlobalEvents.escape_requested.connect(_on_escape_requested)
	GlobalEvents.add_cash_requested.connect(_on_add_cash_requested)
	GlobalEvents.player_imprisoned.connect(_on_player_imprisoned)
	
	cur_cash = 0
	
	if Fusion.is_master_client():
		_round_timer.timeout.connect(_on_round_end)
		seconds_left = round_time
		_round_timer.start(round_time)

func _spawn_valuables() -> void:
	_spawn_entity(Entity.ID.RAM, _ram_spawn_markers)
	_spawn_entity(Entity.ID.GRAPHICS_CARD, _graphics_card_spawn_markers)
	_spawn_entity(Entity.ID.PEARL_NECKLACE, _pearl_necklace_spawn_markers)
	_spawn_entity(Entity.ID.GOLD_BAR, _gold_bar_spawn_markers)
	_spawn_entity(Entity.ID.GEM, _gem_spawn_markers)
	_spawn_entity(Entity.ID.CROWN, _crown_spawn_markers)

func _process(_delta: float) -> void:
	if Fusion.is_master_client():
		seconds_left = ceili(_round_timer.time_left)

func _on_round_end(player_id: int = -1) -> void:
	if not _replicator.has_authority():
		return
	
	var escaped_players = _van.get_escaped_players(player_id)
	var results: Dictionary = _build_results(escaped_players)
	
	print("results: ", results)

	Fusion.rpc(_receive_round_results, results)

@rpc("authority", "call_local", "reliable")
func _receive_round_results(results: Dictionary) -> void:
	_round_timer.stop()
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
