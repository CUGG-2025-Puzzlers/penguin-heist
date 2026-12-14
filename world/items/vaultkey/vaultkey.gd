class_name VaultKey
extends Item

signal vault_key_id_changed

var vault_key_id: int = -1:
	set(value):
		if vault_key_id == value:
			return
		vault_key_id = value
		vault_key_id_changed.emit()

func consume(spawner: FusionSpawner) -> void:
	spawner.despawn(self)
	
