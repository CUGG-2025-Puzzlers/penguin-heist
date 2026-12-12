extends Map

@export var round_time : int
@export var quota : int = 800

@onready var _round_timer : Timer = %RoundTimer
@onready var _replicator : FusionSharedReplicator = %MapReplicator
@onready var _vault_door: VaultDoor = $Safe/VaultDoor4Hinge
@onready var _vault_key_spawn: Marker3D = $Office/VaultKeySpawn
@onready var _vault_key_spawner: FusionSpawner = %VaultKeySpawner

var _vault_key: VaultKey

const VAULT_UNLOCK_RANGE: float = 5.0

var vault_unlocked: bool = false:
	set(value):
		vault_unlocked = value
		if not is_node_ready():
			return

		if value:
			_vault_door.open()
		else:
			_vault_door.close()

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
	
	_vault_door.unlock_requested.connect(_on_vault_unlock_requested)
	_vault_key_spawner.spawned.connect(_on_vault_key_spawned)
	if vault_unlocked:
		_vault_door.open(false)
	
	_vault_key = _vault_key_spawner.spawn() as VaultKey
	if _vault_key:
		_vault_key.global_position = _vault_key_spawn.global_position
	
	GlobalEvents.add_cash_requested.connect(_on_add_cash_requested)
	cur_cash = 0
	
	if Fusion.is_master_client():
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

func _on_vault_unlock_requested(key: VaultKey) -> void:
	if not key.replicator.has_authority():
		return

	if _replicator.has_authority():
		_toggle_vault()
	else:
		Fusion.rpc_to_player(_replicator.get_owner_id(), _toggle_vault)

@rpc("any_peer", "call_remote", "reliable")
func _toggle_vault() -> void:
	if not _replicator.has_authority():
		return

	if not is_instance_valid(_vault_key) or not _vault_key.is_held:
		return

	if _vault_key.global_position.distance_to(_vault_door.global_position) > VAULT_UNLOCK_RANGE:
		return

	vault_unlocked = not vault_unlocked
