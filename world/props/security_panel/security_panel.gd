class_name SecurityPanel
extends InteractableObject
## cameras off, turn them back on before the timer runs out or it's lockdown

@export var reboot_time: float = 5.0

enum State { ONLINE, OFFLINE, REBOOTING }

const STATE_COLOR: Dictionary[State, Color] = {
	State.ONLINE: Color(0.2, 1, 0.3),
	State.OFFLINE: Color(1, 0.15, 0.1),
	State.REBOOTING: Color(1, 0.7, 0.1),
}

@onready var _screen: MeshInstance3D = $Screen

var _state: State = State.ONLINE
var _screen_material: StandardMaterial3D
## cameras off countdown, then reboot
var _timer: Timer

func _ready() -> void:
	_screen_material = (_screen.mesh as BoxMesh).material

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)

	GlobalEvents.security_disabled.connect(_on_security_disabled)
	GlobalEvents.security_restored.connect(_on_security_restored)

## only whoever's looking at the panel sees this
func _process(_delta: float) -> void:
	if _state == State.OFFLINE:
		prompt.text = "Cameras off: %d\nE to turn back on" % ceili(_timer.time_left)

func interact(_hand: Marker3D, _player: CharacterBody3D) -> void:
	if _state == State.REBOOTING:
		return

	GlobalEvents.request_security_toggle()

func _on_security_disabled(duration: float) -> void:
	_set_state(State.OFFLINE)
	_timer.start(duration)

func _on_security_restored() -> void:
	_set_state(State.REBOOTING)
	prompt.text = "Rebooting..."
	_timer.start(reboot_time)

func _on_timer_timeout() -> void:
	# running out while offline is the host's job
	if _state == State.REBOOTING:
		_set_state(State.ONLINE)
		prompt.text = "E to disable cameras"

func _set_state(state: State) -> void:
	_state = state
	_screen_material.albedo_color = STATE_COLOR[state]
	_screen_material.emission = STATE_COLOR[state]
