class_name EntitySpawner
extends FusionSpawner

func _ready() -> void:
	GlobalEvents.loot_spawn_requested.connect(_on_loot_spawn_requested)
	GlobalEvents.weapon_spawn_requested.connect(_on_weapon_spawn_requested)

func _on_loot_spawn_requested(id: Loot.ID, marker: LootMarker, value: int) -> void:
	_spawn_loot(id, marker, value)

func _on_weapon_spawn_requested(id: Weapon.ID, marker: WeaponMarker3D) -> void:
	_spawn_weapon(id, marker)

## Loads andspawns the packed scene given by [param entity_uid].[br][br]
## Returns the node spawned by the spawner or null if spawning failed.
func _load_entity(entity_uid: String, entity_name: String) -> Node:
	# Load the new entity
	var entity_scene: PackedScene = ResourceLoader.load(entity_uid) as PackedScene
	if entity_scene == null:
		var error: String = "Could not load entity `%s` as PackedScene" % entity_name
		push_error(error)
		print(error)
		return null
	
	# Instantiate the new entity
	var entity: Node = spawn(entity_scene)
	if entity == null:
		var error: String =\
			"Failed to spawn entity `%s`. Check spawner settings." % entity_name
		push_error(error)
		print(error)
		return null
	
	return entity

## Spawns a loot item given by [param id] at the position of the given
## [param marker] and sets its value to [param value]
func _spawn_loot(id: Loot.ID, marker: LootMarker, value: int) -> void:
	var loot_name: String = Loot.ID.find_key(id).capitalize()
	var loot_uid: String = UIDs.LootItems[id]
	
	# Load loot node
	var loot_node: Node = _load_entity(loot_uid, loot_name)
	if loot_node == null:
		return
	
	# Convert to Loot type
	var loot: Loot = loot_node as Loot
	if loot == null:
		despawn(loot_node)
		var error: String =\
			"Loaded entity `%s` is not of type Loot. Despawning it." % loot_name
		push_error(error)
		print(error)
		return
	
	# Set loot properties
	loot.set_value(value)
	loot.global_position = marker.global_position

## Spawns a weapon item given by [param id] at the position of the given
## [param marker]
func _spawn_weapon(id: Weapon.ID, marker: WeaponMarker3D) -> void:
	var weapon_name: String = Weapon.ID.find_key(id).capitalize()
	var weapon_uid: String = UIDs.Weapons[id]
	
	# Load weapon node
	var weapon_node: Node = _load_entity(weapon_uid, weapon_name)
	if weapon_node == null:
		return
	
	# Convert to Weapon type
	var weapon: Weapon = weapon_node as Weapon
	if weapon == null:
		despawn(weapon_node)
		var error: String =\
			"Loaded entity `%s` is not of type Weapon. Despawning it." % weapon_name
		push_error(error)
		print(error)
		return
	
	# Set weapon properties
	weapon.global_position = marker.global_position
