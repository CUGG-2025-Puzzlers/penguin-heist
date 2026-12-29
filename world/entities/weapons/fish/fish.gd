class_name FishWeapon
extends Weapon

func use() -> void:
	# Can't be used if not being held
	if not _holdable_item.is_held:
		return
	
	_slap()

## Performs a melee slap motion
func _slap() -> void:
	# Animation and hitbox are controlled by the player's animation player
	GlobalEvents.request_slap_animation()
