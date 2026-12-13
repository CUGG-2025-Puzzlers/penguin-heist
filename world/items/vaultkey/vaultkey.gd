class_name VaultKey
extends Item

var vault_key_id: int = -1

func consume(spawner: FusionSpawner) -> void:
	spawner.despawn(self)
	
