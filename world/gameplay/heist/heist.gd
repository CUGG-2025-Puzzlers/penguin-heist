class_name Heist
extends Node

# TODO: A heist's settings should be chosen from the game lobby and loaded
#		onto here

@export var settings: HeistSettings

@onready var _heist_timer: Timer = %HeistTimer

var _participants: Array[String]
var _stolen_loot_value: int

var _attention_meter: int

func reset() -> void:
	_participants.clear()
	_stolen_loot_value = 0
	_heist_timer.wait_time = settings.time_limit_sec

func start() -> void:
	# TODO: Get all participants
	_heist_timer.start()
	pass
