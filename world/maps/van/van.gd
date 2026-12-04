class_name Van
extends StaticBody3D

@onready var _extraction_point: ExtractionPoint = %ExtractionPoint

func get_escaped_players(player_id: int = -1) -> Dictionary[int, bool]:
	var escaped_players = _extraction_point.occupants.duplicate()
	
	if player_id != -1:
		escaped_players[player_id] = true
	
	return escaped_players
