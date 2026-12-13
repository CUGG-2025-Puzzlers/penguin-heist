extends Map

@export var round_time : int
@export var quota : int = 800

@onready var _round_timer : Timer = %RoundTimer
@onready var _replicator : FusionSharedReplicator = %MapReplicator
@onready var _vault_key_spawn: Marker3D = $Office/VaultKeySpawn
@onready var _vault_key_spawner: FusionSpawner = %VaultKeySpawner

var _vault_key: VaultKey

const VAULT_UNLOCK_RANGE: float = 5.0

var _vault_doors: Dictionary[int, VaultDoor] = {}

var vault_open_doors: int = 0:
	set(value):
		vault_open_doors = value
		if is_node_ready():
			_apply_vault_door_states()
			_consume_vault_key()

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

func _ready() -> void:
	super._ready()

	_register_vault_doors()
	_apply_vault_door_states(false)
	_vault_key_spawner.spawned.connect(_on_vault_key_spawned)

	GlobalEvents.add_cash_requested.connect(_on_add_cash_requested)
	cur_cash = 0

	if Fusion.is_master_client():
		_vault_key = _vault_key_spawner.spawn() as VaultKey
		if _vault_key:
			_vault_key.global_position = _vault_key_spawn.global_position

		_round_timer.timeout.connect(_on_round_end)
		seconds_left = round_time
		_round_timer.start(round_time)

func _process(_delta: float) -> void:
	if Fusion.is_master_client():
		seconds_left = ceili(_round_timer.time_left)

func _on_round_end() -> void:
	GlobalEvents.request_end_round()

func _on_add_cash_requested(amount: int) -> void:
	if _replicator.has_authority():
		_add_cash(amount)
	else:
		Fusion.rpc_to_player(
			_replicator.get_owner_id(), 
			_add_cash, amount # amount is arg for _add_cash func
		)

@rpc("any_peer", "call_remote", "reliable")
func _add_cash(amount: int) -> void:
	if not _replicator.has_authority():
		return

	cur_cash += amount

func _on_vault_key_spawned(node: Node3D) -> void:
	_vault_key = node as VaultKey
	_consume_vault_key.call_deferred()

func _on_vault_unlock_requested(key: VaultKey, door_number: int) -> void:
	if not key.replicator.has_authority():
		return

	if _replicator.has_authority():
		_toggle_vault(door_number)
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), _toggle_vault, door_number)

@rpc("any_peer", "call_remote", "reliable")
func _toggle_vault(door_number: int) -> void:
	if not _replicator.has_authority():
		return
	
	if vault_open_doors != 0:
		return

	var door: VaultDoor = _vault_doors.get(door_number)
	if door == null:
		return

	if not is_instance_valid(_vault_key) or not _vault_key.is_held:
		return

	if _vault_key.global_position.distance_to(door.global_position) > VAULT_UNLOCK_RANGE:
		return

	var door_bit := 1 << (door_number - 4)
	vault_open_doors = door_bit

func _register_vault_doors() -> void:
	for door_number in range(4, 10):
		var path := "Safe/VaultDoor%dHinge" % door_number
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

func _consume_vault_key() -> void:
	if vault_open_doors == 0 or not is_instance_valid(_vault_key):
		return

	if not _vault_key.replicator.has_authority():
		return

	var key := _vault_key
	_vault_key = null
	key.consume(_vault_key_spawner)
