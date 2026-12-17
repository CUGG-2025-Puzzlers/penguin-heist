class_name VaultDoor
extends InteractableObject

signal unlock_requested(key: VaultKey)

const OPEN_ANGLE: float = -PI / 2.0

var _is_open: bool = false
var _swing: Tween

func _ready() -> void:
	prompt.text = "E to open with vault key"

func show_prompt() -> void:
	if not _is_open:
		super.show_prompt()

func interact(_hand: Marker3D, player) -> void:
	if not _is_open and player.held_item is VaultKey:
		unlock_requested.emit(player.held_item)

func open(animate: bool = true) -> void:
	_set_open(true, animate)

func close(animate: bool = true) -> void:
	_set_open(false, animate)

func _set_open(value: bool, animate: bool) -> void:
	if _is_open == value:
		return

	_is_open = value
	if _is_open:
		hide_prompt()

	if _swing and _swing.is_running():
		_swing.kill()

	var target_angle: float = OPEN_ANGLE if _is_open else 0.0
	if animate:
		_swing = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_swing.tween_property(self, "rotation:y", target_angle, 0.65)
	else:
		rotation.y = target_angle
