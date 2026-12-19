class_name HeistSettings
extends Resource

## The target total value 
@export var quota: int = 1000

## The maximum amount of time (in seconds) allowed for the heist
@export var time_limit_sec: int = 600

## The rate at which the attention meter decays (per second)
@export var attention_meter_decay: int = 5

# TODO: Add map id selection
# Settings should be tied to a map, though maps can have multiple settings
