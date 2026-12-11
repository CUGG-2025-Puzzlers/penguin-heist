extends InteractableObject

func interact(hand: Marker3D, player: CharacterBody3D) -> void:
	GlobalEvents.request_escape(player)
