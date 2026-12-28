class_name WeaponMarker3D
extends ItemMarker3D

@export var weapon_id: Weapon.ID

func spawn_item() -> void:
	GlobalEvents.request_weapon_spawn(weapon_id, self)
