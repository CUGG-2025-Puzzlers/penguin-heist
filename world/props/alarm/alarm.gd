class_name Alarm
extends OmniLight3D

var _is_active: bool = false
var _flash_tween: Tween

func _ready() -> void:
	GlobalEvents.alarm_triggered.connect(_start_flashing)
	GlobalEvents.threat_updated.connect(_on_threat_updated)

## host threat level decides whether the alarm should be going
## every player alarm matches and stop together
func _on_threat_updated(_threat: float, lockdown: Lockdown.State, _seconds_to_lockdown: float) -> void:
	if lockdown == Lockdown.State.CALM:
		_stop_flashing()
	else:
		_start_flashing()

func _start_flashing() -> void:
	if _is_active:
		return
	_is_active = true
	visible = true

	_flash_tween = create_tween().set_loops()
	_flash_tween.tween_property(self, "light_energy", 6.0, 0.4)
	_flash_tween.tween_property(self, "light_energy", 0.0, 0.4)

func _stop_flashing() -> void:
	if not _is_active:
		return
	_is_active = false
	visible = false

	_flash_tween.kill()
	light_energy = 0.0
