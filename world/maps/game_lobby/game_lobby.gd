extends Map

const HEADWEAR_IDS: Array[Entity.ID] = [
	Entity.ID.CONE,
	Entity.ID.COWBOY_HAT,
	Entity.ID.PIRATE_HAT,
	Entity.ID.PIXEL_SUNGLASSES,
	Entity.ID.PROPELLER_HAT,
	Entity.ID.SANTA_HAT,
	Entity.ID.SECURITY_HAT,
	Entity.ID.TOP_HAT,
	Entity.ID.WIZARD_HAT,
]
const HEADWEAR_SPAWN_INTERVAL: float = 1.0

@onready var _headwear_spawn: Marker3D = %HeadwearSpawn


func _ready() -> void:
	super._ready()
	if Fusion.is_master_client():
		Fusion.get_room().set_open(true)
		_spawn_headwear()


func _spawn_headwear() -> void:
	var shuffled_ids := HEADWEAR_IDS.duplicate()
	shuffled_ids.shuffle()
	var spawn_count := mini(4, shuffled_ids.size())

	for index in range(spawn_count):
		if not is_inside_tree() or is_queued_for_deletion() or not Fusion.is_master_client():
			return

		GlobalEvents.request_entity_spawn(shuffled_ids[index], _headwear_spawn)

		if index < spawn_count - 1:
			await get_tree().create_timer(HEADWEAR_SPAWN_INTERVAL).timeout
