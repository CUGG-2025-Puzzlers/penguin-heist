class_name HeistMap
extends Map

@onready var _heist: Heist = %Heist
# TODO: add heist map id


func _ready() -> void:
	_heist.reset()
	_heist.start()
