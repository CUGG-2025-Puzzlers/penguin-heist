class_name Alarm
extends OmniLight3D

var _is_active: bool = false

func _ready() -> void:
	# DONT COUNT hidden lights in the renderre light limits
	visible = false
	GlobalEvents.alarm_triggered.connect(_on_alarm_triggered)

func _on_alarm_triggered() -> void:
	if _is_active:
		return
	_is_active = true
	visible = true

	var tween: Tween = create_tween().set_loops()
	tween.tween_property(self, "light_energy", 6.0, 0.4)
	tween.tween_property(self, "light_energy", 0.0, 0.4)
