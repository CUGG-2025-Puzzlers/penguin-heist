class_name NPC
extends CharacterBody3D

@export var movement_speed: float = 3.0

@onready var _replicator: FusionSharedReplicator = %NPCReplicator
@onready var _navigation_agent: NavigationAgent3D = %NavigationAgent3D

enum State {
	IDLE,
	PATROL,
	INVESTIGATING,
	CHASING,
	STUNNED
}

var state: State = State.IDLE

func _ready() -> void:
	_navigation_agent.velocity_computed.connect(_on_velocity_computed)


func _physics_process(delta: float) -> void:
	if Fusion.is_connected_to_photon() and not _replicator.has_authority():
		return
	_navigation_agent.velocity = direction * movement_speed
